import AVFoundation
import Foundation

struct EngineError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// Pilote yt-dlp puis réemballe l'audio reçu dans un fichier .m4a standard.
final class Engine: @unchecked Sendable {
    private let resources: URL
    private let lock = NSLock()
    private var process: Process?
    private var cancelled = false

    init(resources: URL) { self.resources = resources }

    static func youTubeURL(_ text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
              let host = url.host?.lowercased(),
              host == "youtu.be" || host == "youtube.com" || host.hasSuffix(".youtube.com")
        else { return nil }
        return url
    }

    func cancel() {
        lock.withLock {
            cancelled = true
            process?.terminate()
        }
    }

    func download(_ url: URL, to folder: URL,
                  progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let fm = FileManager.default
        let work = fm.temporaryDirectory.appendingPathComponent("ytmg-\(UUID().uuidString)")
        try fm.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: work) }

        let task = Process()
        task.executableURL = resources.appendingPathComponent("yt-dlp/yt-dlp_macos")
        task.arguments = [
            "--ignore-config", "--no-playlist", "--no-colors", "--newline",
            "--js-runtimes", "deno:" + resources.appendingPathComponent("deno/deno").path,
            "-f", "bestaudio[ext=m4a][audio_channels<=2]/bestaudio[ext=m4a]",
            "--no-simulate", "--progress",
            "--progress-template", "download:PCT %(progress._percent_str)s",
            "--print", "before_dl:TITLE %(title)s",
            "--print", "before_dl:ARTIST %(artist,uploader|)s",
            "-P", work.path, "-o", "audio.%(ext)s",
            "--", url.absoluteString,
        ]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe

        try lock.withLock {
            cancelled = false
            try task.run()
            process = task
        }

        var title = "audio", artist = "", lastError = ""
        for try await line in pipe.fileHandleForReading.bytes.lines {
            if line.hasPrefix("PCT ") {
                let text = line.dropFirst(4).trimmingCharacters(in: CharacterSet(charactersIn: " %"))
                if let value = Double(text) { progress(value / 100) }
            } else if line.hasPrefix("TITLE ") {
                title = String(line.dropFirst(6))
            } else if line.hasPrefix("ARTIST ") {
                artist = String(line.dropFirst(7))
            } else if line.hasPrefix("ERROR:") {
                lastError = line
            }
        }
        task.waitUntilExit()

        if lock.withLock({ cancelled }) { throw CancellationError() }
        let source = work.appendingPathComponent("audio.m4a")
        guard task.terminationStatus == 0, fm.fileExists(atPath: source.path) else {
            throw EngineError(message: lastError.isEmpty ? "Le téléchargement a échoué." : lastError)
        }

        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let destination = Self.freeName(for: title, in: folder)
        try await Self.remux(source, to: destination, title: title, artist: artist)
        return destination
    }

    /// Nom de fichier sûr, sans écraser un fichier existant.
    static func freeName(for title: String, in folder: URL) -> URL {
        var base = title.components(separatedBy: CharacterSet(charactersIn: "/:\0")).joined(separator: "-")
        while base.hasPrefix(".") { base.removeFirst() }
        while base.utf8.count > 200 { base.removeLast() }
        if base.isEmpty { base = "audio" }
        var candidate = folder.appendingPathComponent("\(base).m4a")
        var n = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = folder.appendingPathComponent("\(base) (\(n)).m4a")
            n += 1
        }
        return candidate
    }

    /// Copie la piste audio sans la ré-encoder, et ajoute titre et artiste.
    static func remux(_ source: URL, to destination: URL, title: String, artist: String) async throws {
        guard let export = AVAssetExportSession(asset: AVURLAsset(url: source),
                                                presetName: AVAssetExportPresetPassthrough)
        else { throw EngineError(message: "Conversion du fichier audio impossible.") }
        export.metadata = [(AVMetadataIdentifier.commonIdentifierTitle, title),
                           (AVMetadataIdentifier.commonIdentifierArtist, artist)]
            .filter { !$0.1.isEmpty }
            .map { identifier, value in
                let item = AVMutableMetadataItem()
                item.identifier = identifier
                item.value = value as NSString
                return item
            }
        try await export.export(to: destination, as: .m4a)
    }
}
