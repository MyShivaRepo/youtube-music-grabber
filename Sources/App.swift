import SwiftUI

@MainActor
final class Model: ObservableObject {
    @Published var link = ""
    @Published var progress = 0.0
    @Published var busy = false
    @Published var status = "Collez le lien d'une vidéo YouTube."
    @Published var file: URL?

    private let engine = Engine(resources: Bundle.main.resourceURL!)
    private let music = FileManager.default.urls(for: .musicDirectory, in: .userDomainMask)[0]

    func start() {
        guard !busy else { return }
        guard let url = Engine.youTubeURL(link) else {
            status = "Ce n'est pas un lien YouTube valide."
            return
        }
        busy = true
        progress = 0
        file = nil
        status = "Téléchargement en cours…"
        Task {
            do {
                let result = try await engine.download(url, to: music) { value in
                    Task { @MainActor in self.progress = value }
                }
                file = result
                progress = 1
                status = "Enregistré dans Musique : \(result.lastPathComponent)"
            } catch is CancellationError {
                progress = 0
                status = "Téléchargement annulé."
            } catch {
                progress = 0
                status = error.localizedDescription
            }
            busy = false
        }
    }

    func cancel() { engine.cancel() }
}

struct ContentView: View {
    @StateObject private var model = Model()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                TextField("https://www.youtube.com/watch?v=…", text: $model.link)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(model.start)
                    .disabled(model.busy)
                if model.busy {
                    Button("Annuler", action: model.cancel)
                } else {
                    Button("Télécharger", action: model.start)
                        .keyboardShortcut(.defaultAction)
                        .disabled(model.link.isEmpty)
                }
            }
            ProgressView(value: model.progress)
            HStack(alignment: .top) {
                Text(model.status)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .textSelection(.enabled)
                Spacer()
                if let file = model.file {
                    Button("Afficher dans le Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([file])
                    }
                }
            }
        }
        .padding(20)
        .frame(width: 520)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct YouTubeMusicGrabberApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        Window("YouTube Music Grabber", id: "main") { ContentView() }
            .windowResizability(.contentSize)
    }
}
