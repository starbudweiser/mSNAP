# mSNAP user guide

Version 1.0.5 · macOS 14 or later (Apple Silicon) · DESKTOP MAC TOOLKIT

mSNAP picks one exact frame in a video, saves it and, if you want, upscales it with an AI model that runs on your Mac. Laid out versions: [guide PDF](mSNAP-guide-FR-EN.pdf), [overview PDF](mSNAP-presentation-FR-EN.pdf).

![The mSNAP window](img/fenetre-en.png)

## Install

Download the zip of the [latest release](https://github.com/starbudweiser/mSNAP/releases/latest), unzip it and drop `mSNAP.app` into Applications. The app is signed and notarized.

## Open a video

- "Open…" button (⌘O), drag and drop onto the window, or "Open With" in the Finder.
- "Photos" lists the 120 most recent videos in your library. macOS asks for permission the first time.
- "HTTP Link" opens the address of a video file over http or https.

## Move around

| Action | Result |
| --- | --- |
| Space | Play or pause |
| ← → (-1f, +1f buttons) | One frame back or forward |
| -1s, +1s | One second back or forward |
| Click or drag on the filmstrip or bar | Jump there |
| I, O ([ In, Out ] buttons) | Start and end of the range for batches and animations |

The -90°, +90°, H and V buttons rotate or flip the picture for captures, batches, GIF and MP4 files. The original video is not modified.

## Layouts and appearance

"Clean" (default), "Bench" (sources column and recent captures) and "Cinema" (recent captures, right drawer can be closed). The top bar also has the theme (Auto, Sand, Dark), the language (French, English, Italian, Spanish) and the rule of thirds grid.

## Capture

1. Choose PNG, JPEG, HEIF or TIFF. Quality (50 to 100%) applies to JPEG and HEIF.
2. Turn on "Copy to clipboard" if you also want to paste the frame elsewhere.
3. Click "Capture frame" or press ⌘S, then pick where to save.

In Bench and Cinema, clicking a recent capture reveals the file in the Finder.

## Upscale

| Level | Effect |
| --- | --- |
| 1× Crisp | Same size, light micro-contrast, no AI model |
| 2× UHD (default) | NomosUni (SPAN) model, width and height doubled |
| 4× Studio | NomosWebPhoto (RealPLKSR) model, sides quadrupled, slower |

No denoising is applied. Upscaling is on from the start: turn off "Ultra HD Photo Model" to keep the original size. "Before / After" shows a comparison handle while the video is paused; the preview is computed at 1280 pixels at most.

![Before / after comparison](img/avantapres-en.png)

## Batches

Set In and Out, open the "Batch" tab, set the interval and click "Extract batch". Files are named `name_batch_0001`, `0002` and so on. A new batch in the same folder carries on the numbering and overwrites nothing. "Cancel" keeps the frames already written.

## GIF and MP4

The "GIF / MP4" tab exports the In / Out range (the whole video if you marked nothing) at 5 to 30 frames per second. A GIF is capped at 960 pixels wide and 300 frames; the rest of the range is cut off. Without "Loop forever" it plays once. The MP4 keeps the video's size. Neither is upscaled or has sound.

## Metadata

The EXIF and IPTC date is the video's date plus the time elapsed to the frame. If the video has no date, mSNAP uses the file's creation date; an HTTP link without a date gets none. The GPS position is written only when the video has one. The "EXIF" tab shows these values and lets you leave them out.

## Updates

mSNAP checks GitHub once a day and verifies the signature of a new release. Automatic installation (Settings, ⌘,) waits until no video is open and nothing is running. If you turn it off, the app only tells you about the new release.

## Privacy and credits

Frames are processed on your Mac. The network is used for updates, for HTTP links you open and for Photos videos still in iCloud. MIT license, provided as is. Models by Philip Hofmann, CC BY 4.0 ([credits](../Resources/models/CREDITS.md)). Inspired by SnapMotion, not affiliated with its author.
