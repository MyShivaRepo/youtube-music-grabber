using System.Diagnostics;
using System.Globalization;
using System.Text;

namespace YouTubeMusicGrabber;

public enum Format { M4a, Mp3, Mp4 }

/// <summary>Pilote yt-dlp, puis range le fichier obtenu dans le dossier demandé.</summary>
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
    public static string FreeName(string title, string folder, string extension)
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

        var path = Path.Combine(folder, $"{name}.{extension}");
        for (var n = 2; File.Exists(path); n++) path = Path.Combine(folder, $"{name} ({n}).{extension}");
        return path;
    }

    /// <summary>Options yt-dlp propres à chaque format.</summary>
    private static string[] FormatArguments(Format format) => format switch
    {
        Format.Mp3 => ["-f", "bestaudio[audio_channels<=2]/bestaudio",
                       "-x", "--audio-format", "mp3", "--audio-quality", "0"],
        Format.Mp4 => ["-f", "bestvideo[vcodec^=avc1][height<=1080]+bestaudio[ext=m4a][audio_channels<=2]" +
                             "/best[ext=mp4][height<=1080]",
                       "--merge-output-format", "mp4"],
        _ => ["-f", "bestaudio[ext=m4a][audio_channels<=2]/bestaudio[ext=m4a]"],
    };

    public async Task<string> DownloadAsync(Uri url, Format format, string folder,
                                            IProgress<double> progress, CancellationToken cancel)
    {
        var extension = format.ToString().ToLowerInvariant();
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
            foreach (var argument in FormatArguments(format).Concat(new[]
            {
                "--ignore-config", "--no-playlist", "--no-colors", "--newline", "--encoding", "utf-8",
                "--js-runtimes", "deno:" + Path.Combine(tools, "deno", "deno.exe"),
                "--ffmpeg-location", Path.Combine(tools, "ffmpeg"),
                "--embed-metadata",
                "--no-simulate", "--progress",
                "--progress-template", "download:PCT %(progress._percent_str)s",
                "--print", "before_dl:TITLE %(title)s",
                "-P", work, "-o", "audio.%(ext)s",
                "--", url.AbsoluteUri,
            })) start.ArgumentList.Add(argument);

            var title = "audio";
            var lastError = "";
            // En MP4, l'image puis le son sont téléchargés : une seule barre pour les deux.
            var stream = 0;
            var previous = 0.0;
            void Read(string? line)
            {
                if (line is null) return;
                if (line.StartsWith("PCT "))
                {
                    if (double.TryParse(line[4..].Trim(' ', '%'), CultureInfo.InvariantCulture, out var value))
                    {
                        value /= 100;
                        if (format == Format.Mp4)
                        {
                            if (value < previous - 0.5) stream = 1;
                            previous = value;
                            value = stream == 0 ? value * 0.9 : 0.9 + value * 0.1;
                        }
                        progress.Report(value);
                    }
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

            var source = Path.Combine(work, "audio." + extension);
            if (process.ExitCode != 0 || !File.Exists(source))
                throw new InvalidOperationException(
                    lastError.Length > 0 ? lastError : "Le téléchargement a échoué.");

            Directory.CreateDirectory(folder);
            var destination = FreeName(title, folder, extension);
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
