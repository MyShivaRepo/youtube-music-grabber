# YouTube Music Grabber

Application macOS (Apple Silicon et Intel, macOS 15 ou plus récent) qui enregistre l'audio d'une vidéo YouTube au
format `.m4a` dans le dossier `Musique`. Besoin : [exigences/besoin.md](exigences/besoin.md).

## Télécharger

[Dernière Release](https://github.com/MyShivaRepo/youtube-music-grabber/releases/latest) :
dans la section **Assets**, prendre `YouTubeMusicGrabber-Silicon.dmg` (Apple Silicon) ou
`YouTubeMusicGrabber-Intel.dmg` (Intel).

## Construire

    ./build.sh

Les fichiers produits sont `dist/YouTubeMusicGrabber-Silicon.dmg` (Apple Silicon) et
`dist/YouTubeMusicGrabber-Intel.dmg` (Intel). Pour n'en construire qu'un :
`./build.sh silicon` ou `./build.sh intel`.

## Mettre à jour yt-dlp

Si les téléchargements cessent de fonctionner : changer la version dans
`fetch-vendor.sh`, puis lancer `./fetch-vendor.sh` et `./build.sh`.

## Usage autorisé

Réservée à vos propres vidéos et aux contenus libres ou autorisés. L'application
n'est pas notariée par Apple : elle est destinée à un usage personnel.
