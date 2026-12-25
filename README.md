# mSNAP

Frame grabber for macOS: pick the exact frame in a video, export it, and upscale it with an AI model that runs on your Mac.

## About

mSNAP is part of the **DESKTOP MAC TOOLKIT**. Authors: Starbudweiser & Claude Code (Anthropic). MIT License, © 2026 Starbudweiser.
Provided as is, without warranty. Inspired by [SnapMotion](https://neededapps.com/snapmotion/), not affiliated with its author.
The upscaling models are by Philip Hofmann, under CC BY 4.0 ([credits](Resources/models/CREDITS.md)).
In the app: mSNAP menu, "About mSNAP".

![mSNAP showing the before / after comparison on a video frame](docs/screenshot.png)

## Features

- Open videos from the Finder (drag and drop works), from your Photos library or from an HTTP link
- Step frame by frame or second by second
- Save a frame as PNG, JPEG, HEIF or TIFF, with EXIF and IPTC dates (the video's, or else the file's creation date) and the GPS position when the video has one
- Upscale 2× or 4× with CoreML on the Apple Neural Engine and GPU, or sharpen at the original size. There is no denoising pass, so skin and hair keep their texture
- Compare before and after with a draggable divider
- Rotate and flip without re-encoding the video
- Extract one frame every N seconds between an In and an Out point
- Export the same range as an animated GIF or a looping MP4
- Three layouts, light sand and dark themes
- English, French, Italian and Spanish
- Daily update check from GitHub releases, with signature verification and an option to install automatically
- [User guide](docs/USER_GUIDE_EN.md) ([français](docs/GUIDE_UTILISATEUR.md), [PDF](docs/mSNAP-guide-FR-EN.pdf))

## Install

Download the zip from the [latest release](https://github.com/starbudweiser/mSNAP/releases/latest), unzip it and move
`mSNAP.app` to your Applications folder. The app is signed and notarized by Apple.
Requires macOS 14 or later on a Mac with Apple Silicon.

## Build

```bash
./build_app.sh          # build, sign and install locally
DEV=1 ./build_app.sh    # development build (fr.stephan.msnap.dev), not installed
./release.sh notes.md   # test, notarize and publish a GitHub release
swift test
```

## En français

mSNAP extrait des images fixes d'une vidéo sur macOS. Vous vous placez sur l'image voulue, à la frame près, puis vous
l'enregistrez en PNG, JPEG, HEIF ou TIFF avec la date de la vidéo (à défaut, celle du fichier) et sa position GPS quand
elle la contient. Un modèle d'IA
qui tourne sur votre Mac peut l'agrandir en 2× ou 4× sans lisser les peaux. L'appli sait aussi extraire une série
d'images entre deux repères et en faire un GIF animé ou un MP4 en boucle. Elle fait partie du **DESKTOP MAC TOOLKIT**.

Téléchargez le zip de la [dernière version](https://github.com/starbudweiser/mSNAP/releases/latest) et déposez
`mSNAP.app` dans votre dossier Applications. macOS 14 ou plus récent, puce Apple Silicon.

## Support / Soutenir

mSNAP is free. If it is useful to you, you can [support the project](https://github.com/sponsors/starbudweiser).
mSNAP est gratuit. S'il vous rend service, vous pouvez [soutenir le projet](https://github.com/sponsors/starbudweiser).
