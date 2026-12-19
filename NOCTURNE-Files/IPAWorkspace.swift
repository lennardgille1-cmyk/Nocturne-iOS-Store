import Foundation
import Combine
import ZIPFoundation

struct ImportedIPA: Identifiable, Codable, Hashable {
    var id: String { bundleIdentifier }
    let fileName: String
    let bundleIdentifier: String
    let displayName: String
    let version: String
    let build: String
    let iconFileName: String?
    let importedAt: Date
    var installManifestURL: String?
}

@MainActor
final class IPAWorkspace: ObservableObject {
    @Published private(set) var apps: [ImportedIPA] = []
    @Published var errorMessage: String?
    private let fm = FileManager.default
    private let decoder = PropertyListSerialization.self
    private var root: URL {
        let url = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("NOCTURNE/ImportedIPAs", isDirectory: true)
        try? fm.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    private var indexURL: URL { root.appendingPathComponent("apps.json") }

    init() { loadIndex() }

    func importIPA(from source: URL) throws {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let destination = root.appendingPathComponent(UUID().uuidString + ".ipa")
        try fm.copyItem(at: source, to: destination)
        do {
            let archive = try Archive(url: destination, accessMode: .read)
            guard let infoEntry = archive.first(where: { $0.path.hasPrefix("Payload/") && $0.path.hasSuffix(".app/Info.plist") }) else {
                throw IPAError.missingInfo
            }
            var plistData = Data()
            _ = try archive.extract(infoEntry) { plistData.append($0) }
            guard let plist = try PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any],
                  let bundle = plist["CFBundleIdentifier"] as? String else { throw IPAError.invalidInfo }
            let name = (plist["CFBundleDisplayName"] as? String) ?? (plist["CFBundleName"] as? String) ?? bundle
            let version = plist["CFBundleShortVersionString"] as? String ?? "Unknown"
            let build = plist["CFBundleVersion"] as? String ?? "Unknown"
            let iconCandidates = (plist["CFBundleIcons"] as? [String: Any])?["CFBundlePrimaryIcon"] as? [String: Any]
            let iconNames = iconCandidates?["CFBundleIconFiles"] as? [String] ?? []
            var savedIcon: String?
            for iconName in iconNames.reversed() {
                if let entry = archive.first(where: { $0.path.hasSuffix("/\(iconName).png") || $0.path.hasSuffix("/\(iconName)@2x.png") || $0.path.hasSuffix("/\(iconName)@3x.png") }) {
                    var data = Data()
                    _ = try archive.extract(entry) { data.append($0) }
                    let iconFile = bundle.replacingOccurrences(of: ".", with: "_") + ".png"
                    try data.write(to: root.appendingPathComponent(iconFile), options: .atomic)
                    savedIcon = iconFile
                    break
                }
            }
            let record = ImportedIPA(fileName: source.lastPathComponent, bundleIdentifier: bundle, displayName: name, version: version, build: build, iconFileName: savedIcon, importedAt: Date(), installManifestURL: nil)
            apps.removeAll { $0.bundleIdentifier == bundle }
            apps.append(record)
            saveIndex()
        } catch {
            try? fm.removeItem(at: destination)
            throw error
        }
    }

    func iconURL(for app: ImportedIPA) -> URL? {
        guard let name = app.iconFileName else { return nil }
        return root.appendingPathComponent(name)
    }

    func setManifest(_ value: String, for app: ImportedIPA) throws {
        guard let index = apps.firstIndex(where: { $0.id == app.id }) else { return }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            guard let url = URL(string: trimmed), url.scheme == "https", url.pathExtension.lowercased() == "plist" else {
                throw IPAError.invalidManifest
            }
        }
        apps[index].installManifestURL = trimmed.isEmpty ? nil : trimmed
        saveIndex()
    }

    func delete(_ app: ImportedIPA) {
        apps.removeAll { $0.id == app.id }
        if let icon = app.iconFileName { try? fm.removeItem(at: root.appendingPathComponent(icon)) }
        saveIndex()
    }

    private func loadIndex() {
        guard let data = try? Data(contentsOf: indexURL),
              let stored = try? JSONDecoder().decode([ImportedIPA].self, from: data) else { return }
        apps = stored
    }
    private func saveIndex() {
        guard let data = try? JSONEncoder().encode(apps) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }
}

enum IPAError: LocalizedError {
    case missingInfo, invalidInfo, invalidManifest
    var errorDescription: String? {
        switch self {
        case .missingInfo: return "This file does not contain a readable Payload app Info.plist."
        case .invalidInfo: return "The app metadata is invalid or incomplete."
        case .invalidManifest: return "Enter a valid HTTPS URL ending in .plist."
        }
    }
}
