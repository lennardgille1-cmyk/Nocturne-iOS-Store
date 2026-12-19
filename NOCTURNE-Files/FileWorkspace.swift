import Foundation
import Combine

struct WorkspaceItem: Identifiable, Hashable {
    let url: URL
    var id: String { url.path }
    var name: String { url.lastPathComponent }
    var isDirectory: Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
    }
}

@MainActor
final class FileWorkspace: ObservableObject {
    @Published private(set) var items: [WorkspaceItem] = []
    @Published var errorMessage: String?

    let root: URL
    private let manager = FileManager.default

    init() {
        let documents = manager.urls(for: .documentDirectory, in: .userDomainMask).first!
        root = documents.appendingPathComponent("NOCTURNE", isDirectory: true)
        do {
            try manager.createDirectory(at: root, withIntermediateDirectories: true)
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refresh() {
        do {
            let urls = try manager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
                options: [.skipsHiddenFiles]
            )
            items = urls.map(WorkspaceItem.init).sorted {
                if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func createTextFile(named name: String, contents: String = "") throws {
        let safe = sanitized(name)
        guard !safe.isEmpty else { return }
        let filename = safe.lowercased().hasSuffix(".txt") ? safe : safe + ".txt"
        let target = root.appendingPathComponent(filename)
        guard !manager.fileExists(atPath: target.path) else {
            throw CocoaError(.fileWriteFileExists)
        }
        try contents.write(to: target, atomically: true, encoding: .utf8)
        refresh()
    }

    func rename(_ item: WorkspaceItem, to newName: String) throws {
        let safe = sanitized(newName)
        guard !safe.isEmpty else { return }
        let target = item.url.deletingLastPathComponent().appendingPathComponent(safe)
        try manager.moveItem(at: item.url, to: target)
        refresh()
    }

    func delete(_ item: WorkspaceItem) throws {
        try manager.removeItem(at: item.url)
        refresh()
    }

    func importFile(from source: URL) throws {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let destination = uniqueURL(for: source.lastPathComponent)
        try manager.copyItem(at: source, to: destination)
        refresh()
    }

    func text(for item: WorkspaceItem) -> String? {
        guard !item.isDirectory else { return nil }
        return try? String(contentsOf: item.url, encoding: .utf8)
    }

    private func uniqueURL(for filename: String) -> URL {
        let ext = (filename as NSString).pathExtension
        let base = (filename as NSString).deletingPathExtension
        var candidate = root.appendingPathComponent(filename)
        var index = 2
        while manager.fileExists(atPath: candidate.path) {
            let next = ext.isEmpty ? "\(base) \(index)" : "\(base) \(index).\(ext)"
            candidate = root.appendingPathComponent(next)
            index += 1
        }
        return candidate
    }

    private func sanitized(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
    }
}
