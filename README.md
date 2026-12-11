# YouTube Music Grabber

Application macOS (Apple Silicon) qui enregistre l'audio d'une vidéo YouTube au
format `.m4a` dans le dossier `Musique`. Besoin : [exigences/besoin.md](exigences/besoin.md).

## Télécharger

[Release v1.0](https://github.com/MyShivaRepo/youtube-music-grabber/releases/tag/v1.0) :
le fichier `YouTubeMusicGrabber.dmg` se trouve dans la section **Assets**.

## Construire

    ./build.sh

Le fichier produit est `dist/YouTubeMusicGrabber.dmg`.

## Mettre à jour yt-dlp

Si les téléchargements cessent de fonctionner : changer la version dans
`fetch-vendor.sh`, puis lancer `./fetch-vendor.sh` et `./build.sh`.

## Usage autorisé

Réservée à vos propres vidéos et aux contenus libres ou autorisés. L'application
n'est pas notariée par Apple : elle est destinée à un usage personnel.
