using System.Diagnostics;

namespace YouTubeMusicGrabber;

public sealed class MainForm : Form
{
    private readonly Engine engine = new(Path.Combine(AppContext.BaseDirectory, "tools"));
    private readonly TextBox link = new()
        { PlaceholderText = "https://www.youtube.com/watch?v=…", Anchor = AnchorStyles.Left | AnchorStyles.Right };
    private readonly Button action = new() { Text = "Télécharger", AutoSize = true };
    private readonly ProgressBar bar = new() { Dock = DockStyle.Fill, Maximum = 1000, Height = 16 };
    private readonly Label status = new()
        { Text = "Collez le lien d'une vidéo YouTube.", AutoSize = true, MaximumSize = new Size(320, 0) };
    private readonly Button show = new()
        { Text = "Afficher dans l'Explorateur", AutoSize = true, Visible = false, Anchor = AnchorStyles.Right };
    private CancellationTokenSource? running;
    private string? file;

    public MainForm()
    {
        Text = "YouTube Music Grabber";
        AutoScaleDimensions = new SizeF(96, 96);
        AutoScaleMode = AutoScaleMode.Dpi;
        ClientSize = new Size(540, 150);
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;

        var grid = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(16), ColumnCount = 2 };
        grid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        grid.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        grid.Controls.Add(link, 0, 0);
        grid.Controls.Add(action, 1, 0);
        grid.Controls.Add(bar, 0, 1);
        grid.SetColumnSpan(bar, 2);
        grid.Controls.Add(status, 0, 2);
        grid.Controls.Add(show, 1, 2);
        Controls.Add(grid);
        AcceptButton = action;

        action.Click += async (_, _) => await ToggleAsync();
        show.Click += (_, _) => Process.Start("explorer.exe", $"/select,\"{file}\"");
        FormClosing += (_, _) => running?.Cancel();
    }

    private async Task ToggleAsync()
    {
        if (running is not null)
        {
            running.Cancel();
            return;
        }
        var url = Engine.YouTubeUrl(link.Text);
        if (url is null)
        {
            status.Text = "Ce n'est pas un lien YouTube valide.";
            return;
        }
        running = new CancellationTokenSource();
        action.Text = "Annuler";
        link.Enabled = false;
        show.Visible = false;
        bar.Value = 0;
        status.Text = "Téléchargement en cours…";
        try
        {
            var progress = new Progress<double>(v => bar.Value = Math.Clamp((int)(v * 1000), 0, 1000));
            var music = Environment.GetFolderPath(Environment.SpecialFolder.MyMusic);
            file = await engine.DownloadAsync(url, music, progress, running.Token);
            bar.Value = 1000;
            status.Text = "Enregistré dans Musique : " + Path.GetFileName(file);
            show.Visible = true;
        }
        catch (OperationCanceledException)
        {
            bar.Value = 0;
            status.Text = "Téléchargement annulé.";
        }
        catch (Exception error)
        {
            bar.Value = 0;
            status.Text = error.Message;
        }
        finally
        {
            running.Dispose();
            running = null;
            action.Text = "Télécharger";
            link.Enabled = true;
        }
    }
}
