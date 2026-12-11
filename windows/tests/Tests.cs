using System.Drawing.Imaging;
using YouTubeMusicGrabber;

// Tests check <image.png>                 vérifications locales et image de la fenêtre
// Tests download <tools> <sortie> <lien>  téléchargement réel
static void Check(bool ok, string what)
{
    if (!ok) throw new Exception("Échec : " + what);
}

if (args[0] == "download")
{
    var file = await new Engine(args[1]).DownloadAsync(
        Engine.YouTubeUrl(args[3])!, args[2], new Progress<double>(), CancellationToken.None);
    Console.WriteLine(file);
    return;
}

Check(Engine.YouTubeUrl("https://youtu.be/abc") is not null, "youtu.be");
Check(Engine.YouTubeUrl("https://music.youtube.com/watch?v=abc") is not null, "music.youtube.com");
Check(Engine.YouTubeUrl("https://notyoutube.com/watch?v=abc") is null, "autre domaine");
Check(Engine.YouTubeUrl("--exec=calc") is null, "option déguisée");

var folder = Directory.CreateTempSubdirectory().FullName;
Check(Path.GetFileName(Engine.FreeName("a/b:c?", folder)) == "a-b-c-.m4a", "caractères interdits");
Check(Path.GetFileName(Engine.FreeName("CON", folder)) == "_CON.m4a", "nom réservé");
Check(Path.GetFileName(Engine.FreeName("..", folder)) == "audio.m4a", "nom vide");
File.WriteAllText(Path.Combine(folder, "x.m4a"), "");
Check(Path.GetFileName(Engine.FreeName("x", folder)) == "x (2).m4a", "pas d'écrasement");

var thread = new Thread(() =>
{
    Application.EnableVisualStyles();
    using var form = new MainForm();
    form.Show();
    Application.DoEvents();
    using var image = new Bitmap(form.Width, form.Height);
    form.DrawToBitmap(image, new Rectangle(Point.Empty, form.Size));
    image.Save(args[1], ImageFormat.Png);
});
thread.SetApartmentState(ApartmentState.STA);
thread.Start();
thread.Join();
Console.WriteLine("Vérifications réussies");
