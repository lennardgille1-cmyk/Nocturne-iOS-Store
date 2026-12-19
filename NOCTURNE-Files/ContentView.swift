import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var workspace = FileWorkspace()
    @State private var query = ""
    @State private var showingNewFile = false
    @State private var showingImporter = false
    @State private var newName = ""
    @State private var selectedItem: WorkspaceItem?
    @State private var previewText = ""
    @State private var showingPreview = false
    @State private var showingError = false

    private var filtered: [WorkspaceItem] {
        guard !query.isEmpty else { return workspace.items }
        return workspace.items.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.035, green: 0.04, blue: 0.055).ignoresSafeArea()
                VStack(alignment: .leading, spacing: 20) {
                    titleBlock
                    searchField
                    HStack {
                        Text("YOUR WORKSPACE").font(.caption.weight(.bold)).tracking(2).foregroundStyle(.white.opacity(0.45))
                        Spacer()
                        Text("\(workspace.items.count) ITEMS").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(.orange)
                    }
                    if filtered.isEmpty {
                        emptyState
                    } else {
                        List {
                            ForEach(filtered) { item in
                                Button { open(item) } label: { fileRow(item) }
                                    .listRowBackground(Color.white.opacity(0.045))
                                    .swipeActions {
                                        Button(role: .destructive) {
                                            do { try workspace.delete(item) } catch { report(error) }
                                        } label: { Label("Delete", systemImage: "trash") }
                                    }
                                    .contextMenu {
                                        Button("Rename", systemImage: "pencil") { selectedItem = item }
                                        Button("Share", systemImage: "square.and.arrow.up") { selectedItem = item; showingPreview = false }
                                        Button("Delete", systemImage: "trash", role: .destructive) {
                                            do { try workspace.delete(item) } catch { report(error) }
                                        }
                                    }
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                    }
                }
                .padding(.horizontal, 20)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("New text file", systemImage: "doc.badge.plus") { showingNewFile = true }
                        Button("Import from Files", systemImage: "square.and.arrow.down") { showingImporter = true }
                    } label: {
                        Image(systemName: "plus").font(.headline).foregroundStyle(.orange)
                    }
                }
            }
            .sheet(isPresented: $showingNewFile) { newFileSheet }
            .sheet(isPresented: $showingPreview) { previewSheet }
            .sheet(item: $selectedItem) { item in renameOrShareSheet(item) }
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls):
                    for url in urls { do { try workspace.importFile(from: url) } catch { report(error) } }
                case .failure(let error): report(error)
                }
            }
            .alert("NOCTURNE Files", isPresented: $showingError) {
                Button("OK", role: .cancel) { }
            } message: { Text(workspace.errorMessage ?? "Something went wrong.") }
            .onAppear { workspace.refresh() }
        }
        .tint(.orange)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "square.stack.3d.up.fill").foregroundStyle(.orange)
                Text("NOCTURNE / ORIGINALS").font(.caption.weight(.bold)).tracking(2).foregroundStyle(.orange)
            }
            Text("Files.").font(.system(size: 42, weight: .bold, design: .rounded)).tracking(-2).foregroundStyle(.white)
            Text("A private workspace on your device.").font(.subheadline).foregroundStyle(.white.opacity(0.55))
        }
        .padding(.top, 12)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.white.opacity(0.4))
            TextField("Search your files", text: $query).foregroundStyle(.white)
        }
        .padding(14).background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 13))
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "folder").font(.system(size: 36)).foregroundStyle(.orange)
            Text(query.isEmpty ? "Your workspace is empty" : "No matching files")
                .font(.headline).foregroundStyle(.white)
            Text("Create a text file or import something from Files.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.5)).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func fileRow(_ item: WorkspaceItem) -> some View {
        HStack(spacing: 13) {
            Image(systemName: item.isDirectory ? "folder.fill" : "doc.text.fill")
                .font(.title3).foregroundStyle(.orange).frame(width: 38, height: 42)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(item.isDirectory ? "Folder" : "File · Tap to preview")
                    .font(.caption).foregroundStyle(.white.opacity(0.45))
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.25))
        }
        .padding(.vertical, 5)
    }

    private var newFileSheet: some View {
        NavigationStack {
            Form {
                TextField("Example: Ideas", text: $newName)
                Section { Text("A plain-text .txt file will be created in your NOCTURNE workspace.") }
            }
            .navigationTitle("New text file")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showingNewFile = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        do { try workspace.createTextFile(named: newName); newName = ""; showingNewFile = false }
                        catch { report(error) }
                    }.disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var previewSheet: some View {
        NavigationStack {
            ScrollView {
                Text(previewText).frame(maxWidth: .infinity, alignment: .leading).padding()
                    .foregroundStyle(.primary).textSelection(.enabled)
            }
            .navigationTitle(selectedItem?.name ?? "Preview")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showingPreview = false } } }
        }
    }

    private func renameOrShareSheet(_ item: WorkspaceItem) -> some View {
        NavigationStack {
            VStack(spacing: 18) {
                Image(systemName: "doc.text").font(.largeTitle).foregroundStyle(.orange)
                Text(item.name).font(.headline)
                if let text = workspace.text(for: item) {
                    ShareLink(item: text) { Label("Share text contents", systemImage: "square.and.arrow.up") }
                }
                Button("Rename", systemImage: "pencil") {
                    newName = item.name
                    showingNewFile = true
                    selectedItem = nil
                }
                Button("Close", role: .cancel) { selectedItem = nil }
            }.padding()
            .presentationDetents([.medium])
        }
    }

    private func open(_ item: WorkspaceItem) {
        guard !item.isDirectory else { return }
        if let text = workspace.text(for: item) {
            selectedItem = item
            previewText = text
            showingPreview = true
        } else {
            selectedItem = item
        }
    }

    private func report(_ error: Error) {
        workspace.errorMessage = error.localizedDescription
        showingError = true
    }
}
