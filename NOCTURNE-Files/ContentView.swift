import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var ipaStore = IPAWorkspace()
    @State private var showingIPAImporter = false
    @State private var selectedApp: ImportedIPA?
    @State private var manifestDraft = ""
    @State private var alertMessage: String?
    @State private var showingAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.035, green: 0.04, blue: 0.055).ignoresSafeArea()
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("NOCTURNE / ORIGINALS", systemImage: "square.stack.3d.up.fill")
                            .font(.caption.weight(.bold)).tracking(2).foregroundStyle(.orange)
                        Text("Your apps.").font(.system(size: 40, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        Text("Import and organize your own IPA files.").font(.subheadline).foregroundStyle(.white.opacity(0.55))
                    }.padding(.top, 14)

                    Button { showingIPAImporter = true } label: {
                        Label("Import IPA from Files", systemImage: "square.and.arrow.down")
                            .font(.headline).frame(maxWidth: .infinity).padding(16)
                            .background(.orange, in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(.black)
                    }

                    HStack {
                        Text("YOUR LIBRARY").font(.caption.weight(.bold)).tracking(2).foregroundStyle(.white.opacity(0.5))
                        Spacer()
                        Text("\(ipaStore.apps.count) APPS").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(.orange)
                    }

                    if ipaStore.apps.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "square.stack.3d.up").font(.system(size: 38)).foregroundStyle(.orange)
                            Text("No imported apps yet").font(.headline).foregroundStyle(.white)
                            Text("Choose an IPA file from the Files app to read its metadata and add it to your library.")
                                .font(.subheadline).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.5))
                        }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List {
                            ForEach(ipaStore.apps) { app in
                                Button { selectedApp = app; manifestDraft = app.installManifestURL ?? "" } label: {
                                    appRow(app)
                                }.listRowBackground(Color.white.opacity(0.045))
                                .swipeActions {
                                    Button(role: .destructive) { ipaStore.delete(app) } label: { Label("Remove", systemImage: "trash") }
                                }
                            }
                        }.listStyle(.plain).scrollContentBackground(.hidden)
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Label("INSTALLATION & PROFILE STATUS", systemImage: "checkmark.shield")
                            .font(.caption.weight(.bold)).tracking(1).foregroundStyle(.orange)
                        Text("An imported IPA is not automatically installable. iOS requires a valid signature and a supported distribution method. A configuration profile alone cannot sign or install an IPA.")
                            .font(.caption).foregroundStyle(.white.opacity(0.55))
                    }.padding(13).background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
                }.padding(.horizontal, 18)
            }
            .toolbar { ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Import IPA", systemImage: "square.and.arrow.down") { showingIPAImporter = true }
                    Button("Profile & installation help", systemImage: "person.crop.rectangle") { showProfileHelp() }
                } label: { Image(systemName: "ellipsis.circle").foregroundStyle(.orange) }
            }}
            .fileImporter(isPresented: $showingIPAImporter, allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data], allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls):
                    for url in urls { do { try ipaStore.importIPA(from: url) } catch { present(error.localizedDescription) } }
                case .failure(let error): present(error.localizedDescription)
                }
            }
            .sheet(item: $selectedApp) { app in appDetail(app) }
            .alert("NOCTURNE", isPresented: $showingAlert) { Button("OK", role: .cancel) {} } message: { Text(alertMessage ?? "") }
        }.tint(.orange)
    }

    private func appRow(_ app: ImportedIPA) -> some View {
        HStack(spacing: 13) {
            if let url = ipaStore.iconURL(for: app), let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image).resizable().scaledToFit().frame(width: 48, height: 48).clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                Image(systemName: "app.fill").font(.title).foregroundStyle(.orange).frame(width: 48, height: 48)
                    .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(app.displayName).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text("v\(app.version) (\(app.build))").font(.caption).foregroundStyle(.white.opacity(0.5))
                Text(app.bundleIdentifier).font(.system(size: 9, design: .monospaced)).foregroundStyle(.white.opacity(0.35))
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.white.opacity(0.3))
        }.padding(.vertical, 5)
    }

    private func appDetail(_ app: ImportedIPA) -> some View {
        NavigationStack {
            Form {
                Section("APP INFORMATION") {
                    LabeledContent("Name", value: app.displayName)
                    LabeledContent("Bundle ID", value: app.bundleIdentifier)
                    LabeledContent("Version", value: app.version)
                    LabeledContent("Build", value: app.build)
                    LabeledContent("IPA file", value: app.fileName)
                }
                Section("INSTALLATION LINK") {
                    TextField("HTTPS manifest.plist URL", text: $manifestDraft)
                        .textInputAutocapitalization(.never).keyboardType(.URL).autocorrectionDisabled()
                    Button("Save manifest URL") {
                        do { try ipaStore.setManifest(manifestDraft, for: app); present("Manifest URL saved.") }
                        catch { present(error.localizedDescription) }
                    }
                    if let manifest = app.installManifestURL, let url = URL(string: manifest) {
                        Link(destination: URL(string: "itms-services://?action=download-manifest&url=" + manifest.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!)!) {
                            Label("Install signed hosted app", systemImage: "arrow.down.app.fill")
                        }
                        Text("This only works when the manifest points to an IPA signed for a distribution method supported by this device. Importing a local IPA does not sign it or host it.")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("No signed installation manifest configured. You can still inspect and manage this imported IPA.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section("PROFILE STATUS") {
                    Label("No profile can be inferred from an IPA import", systemImage: "info.circle")
                    Text("Install only provisioning/configuration profiles supplied by a developer or organization you trust. Profiles do not replace code signing.")
                        .font(.caption).foregroundStyle(.secondary)
                    Link("Apple: install or remove configuration profiles", destination: URL(string: "https://support.apple.com/guide/iphone/install-or-remove-configuration-profiles-iph6c493b19/ios")!)
                }
            }.navigationTitle(app.displayName).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { selectedApp = nil } } }
        }.presentationDetents([.large])
    }

    private func showProfileHelp() {
        present("Profile status is informational. iOS requires valid app signing and a supported distribution channel. NOCTURNE cannot install a profile or sign an IPA by itself.")
    }
    private func present(_ message: String) {
        alertMessage = message
        showingAlert = true
    }
}
