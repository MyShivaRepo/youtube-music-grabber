using System.Diagnostics;
using System.Globalization;
using System.Text;

namespace YouTubeMusicGrabber;

/// <summary>Pilote yt-dlp, puis range le fichier .m4a dans le dossier demandé.</summary>
public sealed class Engine(string tools)
{
    public static Uri? YouTubeUrl(string text)
    {
        if (!Uri.TryCreate(text.Trim(), UriKind.Absolute, out var url)) return null;
        if (url.Scheme != Uri.UriSchemeHttp && url.Scheme != Uri.UriSchemeHttps) return null;
        var host = url.Host.ToLowerInvariant();
        return host == "youtu.be" || host == "youtube.com" || host.EndsWith(".youtube.com") ? url : null;
    }

    /// <summary>Nom de fichier accepté par Windows, sans écraser un fichier existant.</summary>
    public static string FreeName(string title, string folder)
    {
        var invalid = Path.GetInvalidFileNameChars();
        var name = new string(title.Select(c => invalid.Contains(c) ? '-' : c).ToArray());
        if (name.Length > 150) name = name[..(char.IsHighSurrogate(name[149]) ? 149 : 150)];
        name = name.Trim().Trim('.').Trim();
        if (name.Length == 0) name = "audio";
        var stem = name.Split('.')[0].Trim().ToUpperInvariant();
        string[] reserved = ["CON", "PRN", "AUX", "NUL"];
        if (reserved.Contains(stem) ||
            (stem.Length == 4 && (stem.StartsWith("COM") || stem.StartsWith("LPT")) && char.IsDigit(stem[3])))
            name = "_" + name;

        var path = Path.Combine(folder, name + ".m4a");
        for (var n = 2; File.Exists(path); n++) path = Path.Combine(folder, $"{name} ({n}).m4a");
        return path;
    }

    public async Task<string> DownloadAsync(Uri url, string folder, IProgress<double> progress,
                                            CancellationToken cancel)
    {
        var work = Directory.CreateTempSubdirectory("ytmg-").FullName;
        try
        {
            var start = new ProcessStartInfo(Path.Combine(tools, "yt-dlp", "yt-dlp.exe"))
            {
                UseShellExecute = false,
                CreateNoWindow = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                StandardOutputEncoding = Encoding.UTF8,
                StandardErrorEncoding = Encoding.UTF8,
            };
            foreach (var argument in new[]
            {
                "--ignore-config", "--no-playlist", "--no-colors", "--newline", "--encoding", "utf-8",
                "--js-runtimes", "deno:" + Path.Combine(tools, "deno", "deno.exe"),
                "--ffmpeg-location", Path.Combine(tools, "ffmpeg"),
                "-f", "bestaudio[ext=m4a][audio_channels<=2]/bestaudio[ext=m4a]",
                "--embed-metadata",
                "--no-simulate", "--progress",
                "--progress-template", "download:PCT %(progress._percent_str)s",
                "--print", "before_dl:TITLE %(title)s",
                "-P", work, "-o", "audio.%(ext)s",
                "--", url.AbsoluteUri,
            }) start.ArgumentList.Add(argument);

            var title = "audio";
            var lastError = "";
            void Read(string? line)
            {
                if (line is null) return;
                if (line.StartsWith("PCT "))
                {
                    if (double.TryParse(line[4..].Trim(' ', '%'), CultureInfo.InvariantCulture, out var value))
                        progress.Report(value / 100);
                }
                else if (line.StartsWith("TITLE ")) title = line[6..];
                else if (line.StartsWith("ERROR:")) lastError = line;
            }

            using var process = new Process { StartInfo = start };
            process.OutputDataReceived += (_, e) => Read(e.Data);
            process.ErrorDataReceived += (_, e) => Read(e.Data);
            cancel.ThrowIfCancellationRequested();
            process.Start();
            process.BeginOutputReadLine();
            process.BeginErrorReadLine();
            try
            {
                await process.WaitForExitAsync(cancel);
            }
            catch (OperationCanceledException)
            {
                process.Kill(entireProcessTree: true);
                process.WaitForExit();
                throw;
            }

            var source = Path.Combine(work, "audio.m4a");
            if (process.ExitCode != 0 || !File.Exists(source))
                throw new InvalidOperationException(
                    lastError.Length > 0 ? lastError : "Le téléchargement a échoué.");

            Directory.CreateDirectory(folder);
            var destination = FreeName(title, folder);
            File.Move(source, destination);
            return destination;
        }
        finally
        {
            try { Directory.Delete(work, recursive: true); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }
    }
}
