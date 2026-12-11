import Foundation

struct EngineError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum Format: String, CaseIterable, Identifiable, Sendable {
    case m4a, mp3, mp4

    var id: String { rawValue }
    var label: String { self == .mp4 ? "MP4 (vidéo)" : rawValue.uppercased() }

    /// Options yt-dlp propres à chaque format.
    var arguments: [String] {
        switch self {
        case .m4a:
            return ["-f", "bestaudio[ext=m4a][audio_channels<=2]/bestaudio[ext=m4a]"]
        case .mp3:
            return ["-f", "bestaudio[audio_channels<=2]/bestaudio",
                    "-x", "--audio-format", "mp3", "--audio-quality", "0"]
        case .mp4:
            return ["-f", "bestvideo[vcodec^=avc1][height<=1080]+bestaudio[ext=m4a][audio_channels<=2]"
                        + "/best[ext=mp4][height<=1080]",
                    "--merge-output-format", "mp4"]
        }
    }
}

/// Pilote yt-dlp, puis range le fichier obtenu dans le dossier demandé.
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
            guard let process, process.isRunning else { return }
            // FFmpeg est lancé par yt-dlp : l'arrêter aussi.
            let children = Process()
            children.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
            children.arguments = ["-TERM", "-P", String(process.processIdentifier)]
            try? children.run()
            children.waitUntilExit()
            process.terminate()
        }
    }

    func download(_ url: URL, as format: Format, to folder: URL,
                  progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let fm = FileManager.default
        let work = fm.temporaryDirectory.appendingPathComponent("ytmg-\(UUID().uuidString)")
        try fm.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: work) }

        let task = Process()
        task.executableURL = resources.appendingPathComponent("yt-dlp/yt-dlp_macos")
        task.arguments = format.arguments + [
            "--ignore-config", "--no-playlist", "--no-colors", "--newline",
            "--js-runtimes", "deno:" + resources.appendingPathComponent("deno/deno").path,
            "--ffmpeg-location", resources.appendingPathComponent("ffmpeg").path,
            "--embed-metadata",
            "--no-simulate", "--progress",
            "--progress-template", "download:PCT %(progress._percent_str)s",
            "--print", "before_dl:TITLE %(title)s",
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

        var title = "audio", lastError = ""
        // En MP4, l'image puis le son sont téléchargés : une seule barre pour les deux.
        var stream = 0, previous = 0.0
        for try await line in pipe.fileHandleForReading.bytes.lines {
            if line.hasPrefix("PCT ") {
                let text = line.dropFirst(4).trimmingCharacters(in: CharacterSet(charactersIn: " %"))
                guard let percent = Double(text) else { continue }
                let value = percent / 100
                if format == .mp4 {
                    if value < previous - 0.5 { stream = 1 }
                    previous = value
                    progress(stream == 0 ? value * 0.9 : 0.9 + value * 0.1)
                } else {
                    progress(value)
                }
            } else if line.hasPrefix("TITLE ") {
                title = String(line.dropFirst(6))
            } else if line.hasPrefix("ERROR:") {
                lastError = line
            }
        }
        task.waitUntilExit()

        if lock.withLock({ cancelled }) { throw CancellationError() }
        let source = work.appendingPathComponent("audio.\(format.rawValue)")
        guard task.terminationStatus == 0, fm.fileExists(atPath: source.path) else {
            throw EngineError(message: lastError.isEmpty ? "Le téléchargement a échoué." : lastError)
        }

        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let destination = Self.freeName(for: title, extension: format.rawValue, in: folder)
        try fm.moveItem(at: source, to: destination)
        return destination
    }

    /// Nom de fichier sûr, sans écraser un fichier existant.
    static func freeName(for title: String, extension ext: String, in folder: URL) -> URL {
        var base = title.components(separatedBy: CharacterSet(charactersIn: "/:\0")).joined(separator: "-")
        while base.hasPrefix(".") { base.removeFirst() }
        while base.utf8.count > 200 { base.removeLast() }
        if base.isEmpty { base = "audio" }
        var candidate = folder.appendingPathComponent("\(base).\(ext)")
        var n = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = folder.appendingPathComponent("\(base) (\(n)).\(ext)")
            n += 1
        }
        return candidate
    }
}
