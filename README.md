# YouTube Music Grabber

Application macOS (Apple Silicon et Intel, macOS 15 ou plus récent) et Windows 10/11 (64 bits) qui enregistre une vidéo YouTube dans le dossier
`Musique`, au format `.m4a` (audio), `.mp3` (audio) ou `.mp4` (vidéo, 1080p au plus). Besoin : [exigences/besoin.md](exigences/besoin.md).

## Télécharger

[Dernière Release](https://github.com/MyShivaRepo/youtube-music-grabber/releases/latest) :
dans la section **Assets**, prendre `YouTubeMusicGrabber-Silicon.dmg` (Apple Silicon) ou
`YouTubeMusicGrabber-Intel.dmg` (Intel). Sous Windows, prendre
`YouTubeMusicGrabber-Windows.exe`.

## Construire

    ./build.sh

Les fichiers produits sont `dist/YouTubeMusicGrabber-Silicon.dmg` (Apple Silicon) et
`dist/YouTubeMusicGrabber-Intel.dmg` (Intel). Pour n'en construire qu'un :
`./build.sh silicon` ou `./build.sh intel`.

## Construire la version Windows

Elle est construite par GitHub Actions
([workflow](.github/workflows/windows.yml)), qui produit
`YouTubeMusicGrabber-Windows.exe`. Le code est dans `windows/`.

## Licences

Voir [THIRD-PARTY-LICENSES.md](THIRD-PARTY-LICENSES.md).

## Mettre à jour yt-dlp

Si les téléchargements cessent de fonctionner : changer la version dans
`fetch-vendor.sh` (et dans `windows/fetch-vendor.ps1`, avec son empreinte), puis lancer `./fetch-vendor.sh` et `./build.sh`.

## Usage autorisé

Réservée à vos propres vidéos et aux contenus libres ou autorisés. L'application
n'est pas notariée par Apple : elle est destinée à un usage personnel.
