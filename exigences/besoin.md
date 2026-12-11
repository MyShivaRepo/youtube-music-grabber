# Expression du besoin

## Demande initiale
Une application basique, installable sur un MacBook via un fichier `.dmg`, dont la
fonctionnalité principale est de récupérer des musiques sur YouTube.

## Exigences (version 1)
1. Une seule fenêtre : un champ pour coller un lien YouTube et un bouton « Télécharger ».
2. Une barre de progression et un message clair en cas de succès ou d'échec.
3. Audio enregistré au format `.m4a` dans le dossier `Musique`.
4. Un bouton pour retrouver le fichier téléchargé dans le Finder.
5. `yt-dlp` et `Deno` intégrés à l'application : rien d'autre à installer.
6. Cible : macOS 15 ou plus récent, avec un `.dmg` pour Apple Silicon et un autre pour Intel.
   Application non notariée, à usage personnel.
7. Une version Windows 10 et 11 (64 bits Intel ou AMD), livrée sous forme d’installateur `.exe`,
   avec les mêmes fonctions ; `yt-dlp`, `Deno` et `FFmpeg` y sont intégrés. Non signée.
8. Un sélecteur de format : `.m4a` (audio, par défaut), `.mp3` (audio) ou `.mp4` (vidéo jusqu'à
   1080p avec le son). Les trois sont enregistrés dans le dossier `Musique` ; `FFmpeg` est
   intégré à toutes les versions.

## Cadre d'usage
Réservée aux vidéos de l'utilisateur et aux contenus libres ou autorisés.
