"""mSNAP, document « Guide de l'utilisateur » (FR | EN)."""
from socle_pdf import *

d = Doc("guide", ("Guide de l'utilisateur", "User guide"), "cover-guide.jpg")
d.cover(("Ouvrir une vidéo, trouver l'image, la capturer, l'agrandir et exporter des séries.",
         "Open a video, find the frame, capture it, upscale it and export sequences."))
d.toc()

S = ("Démarrer", "Start")
d.opener("1", ("Démarrer", "Getting started"), ("Installer mSNAP et ouvrir une première vidéo.", "Install mSNAP and open a first video."), "ch-open.jpg", S)

d.add(title(S, ("Installer et ouvrir", "Install and open")) +
      steps([("Téléchargez le zip de la dernière version sur github.com/starbudweiser/mSNAP, décompressez-le et déposez <b>mSNAP.app</b> dans Applications.",
              "Download the zip of the latest release from github.com/starbudweiser/mSNAP, unzip it and drop <b>mSNAP.app</b> into Applications."),
             ("Lancez l'appli. Elle demande macOS 14 ou plus récent et une puce Apple Silicon.",
              "Start the app. It needs macOS 14 or later and an Apple Silicon chip."),
             ("Ouvrez une vidéo : bouton <b>Ouvrir…</b> (⌘O), glisser-déposer sur la fenêtre, ou « Ouvrir avec » dans le Finder.",
              "Open a video: the <b>Open…</b> button (⌘O), drag and drop onto the window, or “Open With” in the Finder.")]) +
      h3(("Depuis Photos ou le web", "From Photos or the web")) +
      bullets([("<b>Photos</b> liste les 120 vidéos les plus récentes. macOS demande votre accord la première fois.",
                "<b>Photos</b> lists your 120 most recent videos. macOS asks for permission the first time."),
               ("<b>Lien HTTP</b> ouvre l'adresse d'un fichier vidéo en http ou https.",
                "<b>HTTP Link</b> opens the address of a video file over http or https.")]),
      S)

d.add(title(("La fenêtre", "The window"), ("Les repères", "Finding your way")) +
      shot_marked("fenetre", [(30, 3), (66, 3), (42, 40), (42, 84), (87, 8)],
                  [("Ouvrir un fichier, Photos ou un lien HTTP.", "Open a file, Photos or an HTTP link."),
                   ("Disposition, thème, langue et grille des tiers.", "Layout, theme, language and rule of thirds grid."),
                   ("La vidéo, son nom, ses dimensions à la sortie et le numéro de l'image.", "The video, its name, output size and frame number."),
                   ("Transport, pellicule et plage In / Out.", "Transport, filmstrip and In / Out range."),
                   ("Onglets Capture, Batch, GIF / MP4 et EXIF.", "Capture, Batch, GIF / MP4 and EXIF tabs.")]),
      ("La fenêtre", "The window"))

d.add(title(("Dispositions", "Layouts"), ("Épuré, Banc, Cinéma", "Clean, Bench, Cinema")) +
      shot("banc", ("Banc : la colonne Sources à gauche et les captures récentes sous la pellicule. Un clic sur une vignette montre le fichier dans le Finder.",
                    "Bench: the Sources column on the left and recent captures under the filmstrip. Click a thumbnail to reveal the file in the Finder."), width="86%") +
      text("<b>Épuré</b> est la disposition de départ. <b>Cinéma</b> garde les captures récentes et permet de fermer le tiroir de droite pour agrandir l'image.",
           "<b>Clean</b> is the default layout. <b>Cinema</b> keeps the recent captures and lets you close the right drawer to enlarge the picture."),
      ("Dispositions", "Layouts"))

S = ("Capturer", "Capture")
d.opener("2", ("Trouver et capturer", "Find and capture"), ("Se placer à l'image près, puis enregistrer.", "Land on the exact frame, then save it."), "ch-capture.jpg", S, right=True)

d.add(title(("Transport", "Transport"), ("Se déplacer", "Moving around")) +
      table((["Geste", "Effet"], ["Action", "Result"]),
            [(["<kbd>Espace</kbd>", "Lire ou mettre en pause"], ["<kbd>Space</kbd>", "Play or pause"]),
             (["<kbd>←</kbd> <kbd>→</kbd>", "Une image en arrière ou en avant (boutons -1f et +1f)"], ["<kbd>←</kbd> <kbd>→</kbd>", "One frame back or forward (-1f and +1f buttons)"]),
             (["-1s, +1s", "Une seconde en arrière ou en avant"], ["-1s, +1s", "One second back or forward"]),
             (["Clic ou glissé", "Sur la pellicule ou la barre, aller à cet endroit"], ["Click or drag", "On the filmstrip or bar, jump there"]),
             (["<kbd>I</kbd> <kbd>O</kbd>", "Poser le début (In) et la fin (Out) de la plage"], ["<kbd>I</kbd> <kbd>O</kbd>", "Set the start (In) and end (Out) of the range"])]) +
      h3(("Tourner et retourner", "Rotate and flip")) +
      text("Les boutons -90°, +90°, H et V de l'onglet Capture agissent sur les captures, les lots, les GIF et les MP4. La vidéo d'origine reste telle quelle. « Réinitialiser » annule tout.",
           "The -90°, +90°, H and V buttons in the Capture tab apply to captures, batches, GIF and MP4 files. The original video is left as it is. “Reset” undoes everything."),
      ("Transport", "Transport"))

d.add(title(S, ("Enregistrer une image", "Saving a frame")) +
      steps([("Dans <b>Capture</b>, choisissez PNG, JPEG, HEIF ou TIFF. La qualité (50 à 100 %) se règle pour JPEG et HEIF.",
              "In <b>Capture</b>, choose PNG, JPEG, HEIF or TIFF. Quality (50 to 100%) applies to JPEG and HEIF."),
             ("Activez <b>Copier presse-papiers</b> si vous voulez aussi coller l'image ailleurs.",
              "Turn on <b>Copy to clipboard</b> if you also want to paste the frame elsewhere."),
             ("Cliquez sur <b>Capturer l'image</b> ou tapez ⌘S. Le nom proposé reprend celui de la vidéo et le numéro de l'image.",
              "Click <b>Capture frame</b> or press ⌘S. The suggested name is the video's name plus the frame number.")]) +
      note(("L'agrandissement 2× est activé au départ : une image de 1920×1080 sort en 3840×2160. Coupez « Modèle Photo Ultra HD » pour garder la taille d'origine.",
            "2× upscaling is on from the start: a 1920×1080 frame comes out at 3840×2160. Turn off “Ultra HD Photo Model” to keep the original size.")),
      S)

S = ("Agrandir", "Upscale")
d.opener("3", ("Agrandir avec l'IA", "AI upscaling"), ("Trois niveaux et une comparaison en direct.", "Three levels and a live comparison."), "ch-enhance.jpg", S)

d.add(title(S, ("Les trois niveaux", "The three levels")) +
      table((["Niveau", "Ce qu'il fait"], ["Level", "What it does"]),
            [(["1× Net", "Même taille, léger micro-contraste. Aucun modèle d'IA."], ["1× Crisp", "Same size, light micro-contrast. No AI model."]),
             (["2× UHD", "Double la largeur et la hauteur avec le modèle NomosUni (SPAN)."], ["2× UHD", "Doubles width and height with the NomosUni (SPAN) model."]),
             (["4× Studio", "Quadruple les côtés avec NomosWebPhoto (RealPLKSR). Plus lent, surtout sur une source 4K."], ["4× Studio", "Quadruples both sides with NomosWebPhoto (RealPLKSR). Slower, especially on a 4K source."])]) +
      text("Les modèles tournent avec CoreML sur le Neural Engine et le GPU de votre Mac. Aucun débruitage n'est appliqué, pour garder le grain, les pores et les cheveux.",
           "The models run with CoreML on your Mac's Neural Engine and GPU. No denoising is applied, to keep grain, pores and hair."),
      S)

d.add(title(("Avant / Après", "Before / After"), ("Comparer", "Compare")) +
      shot("avantapres", ("Activez « Avant / Après », vidéo en pause, puis glissez le curseur. L'aperçu est calculé à 1280 pixels au plus ; la capture, elle, part de la pleine taille.",
                          "Turn on “Before / After” with the video paused, then drag the handle. The preview is computed at 1280 pixels at most; the capture uses the full frame."), width="92%"),
      ("Avant / Après", "Before / After"))

S = ("Exporter", "Export")
d.opener("4", ("Séries et animations", "Batches and animations"), ("Travailler sur une plage plutôt que sur une image.", "Work on a range instead of a single frame."), "ch-batch.jpg", S, right=True)

d.add(title(("Lot", "Batch"), ("Une image toutes les N secondes", "One frame every N seconds")) +
      text("Posez In et Out, ouvrez l'onglet <b>Batch</b>, réglez l'intervalle puis cliquez sur <b>Extraire le lot</b> et choisissez un dossier. Les fichiers s'appellent <i>video</i>_batch_0001, 0002… Un nouveau lot dans le même dossier continue la numérotation sans rien écraser.",
           "Set In and Out, open the <b>Batch</b> tab, set the interval, click <b>Extract batch</b> and pick a folder. Files are named <i>video</i>_batch_0001, 0002… A new batch in the same folder carries on the numbering and overwrites nothing.") +
      shot("lot", ("Le nombre d'images est estimé avant de lancer. « Annuler » arrête le lot et garde les fichiers déjà écrits.",
                   "The image count is estimated before you start. “Cancel” stops the batch and keeps the files already written."), width="84%"),
      ("Lot", "Batch"))

d.add(title(("Animation", "Animation"), ("GIF ou MP4 en boucle", "GIF or looping MP4")) +
      text("L'onglet <b>GIF / MP4</b> exporte la plage In / Out entre 5 et 30 images par seconde. Le GIF est limité à 960 pixels de large et à 300 images ; au-delà, la fin de la plage est coupée. « Boucle infinie » désactivée, il se joue une fois. Le MP4 (H.264) garde la taille de la vidéo. Aucun des deux n'a de son.",
           "The <b>GIF / MP4</b> tab exports the In / Out range at 5 to 30 frames per second. A GIF is capped at 960 pixels wide and 300 frames; beyond that the end of the range is cut off. With “Loop forever” off, it plays once. The MP4 (H.264) keeps the video's size. Neither has sound.") +
      shot("gif", ("Sans repères In et Out, la plage couvre toute la vidéo.", "Without In and Out markers, the range covers the whole video."), width="84%"),
      ("Animation", "Animation"))

S = ("Réglages", "Settings")
d.opener("5", ("Métadonnées et mises à jour", "Metadata and updates"), ("Ce qui est écrit dans vos images, et comment l'appli se tient à jour.", "What goes into your images, and how the app stays up to date."), "ch-open.jpg", S)

d.add(title(("Métadonnées", "Metadata"), ("Date et position", "Date and position")) +
      shot("exif", ("L'onglet EXIF montre ce qui sera écrit pour l'image affichée.", "The EXIF tab shows what will be written for the frame on screen."), width="84%") +
      bullets([("La date EXIF et IPTC est celle de la vidéo, plus le temps écoulé jusqu'à l'image. Sans date dans la vidéo, mSNAP prend la date de création du fichier.",
                "The EXIF and IPTC date is the video's date plus the time elapsed to the frame. If the video has no date, mSNAP uses the file's creation date."),
               ("Un lien HTTP sans date ne reçoit aucune date. La position GPS n'est écrite que si la vidéo la contient.",
                "An HTTP link without a date gets no date at all. The GPS position is written only when the video has one.")]),
      ("Métadonnées", "Metadata"))

d.add(title(("Mises à jour", "Updates"), ("Rester à jour", "Staying current")) +
      text("mSNAP cherche une nouvelle version une fois par jour sur GitHub et vérifie sa signature avant de l'installer. Dans <b>Réglages</b> (⌘,), « Installer les mises à jour automatiquement » est activé au départ ; l'installation attend qu'aucun traitement ne soit en cours et qu'aucune vidéo ne soit ouverte. Si vous la désactivez, l'appli vous prévient seulement qu'une version existe.",
           "mSNAP looks for a new release on GitHub once a day and checks its signature before installing. In <b>Settings</b> (⌘,), “Install updates automatically” is on by default; installation waits until nothing is being processed and no video is open. If you turn it off, the app only tells you a release exists.", tags=True) +
      h3(("En cas de souci", "If something goes wrong")) +
      table((["Symptôme", "À essayer"], ["Symptom", "Try this"]),
            [(["La vidéo ne s'ouvre pas", "Vérifiez que le Mac sait la lire (aperçu Quick Look). Les formats non pris en charge par macOS ne s'ouvrent pas."],
              ["The video won't open", "Check that your Mac can play it (Quick Look). Formats macOS does not support will not open."]),
             (["Photos refuse l'accès", "Réglages Système, Confidentialité et sécurité, Photos."], ["Photos access denied", "System Settings, Privacy & Security, Photos."]),
             (["La capture est très lente", "Passez de 4× à 2×, ou coupez l'agrandissement."], ["Capture is very slow", "Switch from 4× to 2×, or turn upscaling off."])]),
      ("Mises à jour", "Updates"))

d.chapter("6", ("Licence et soutien", "License and support"))
d.add(title(("Licence et soutien", "License and support"), ("Libre et gratuit", "Free and open source")) +
      identity("mSNAP fait partie du DESKTOP MAC TOOLKIT.", "mSNAP is part of the DESKTOP MAC TOOLKIT.") +
      text("Licence MIT, en l'état et sans garantie. Modèles d'agrandissement de Philip Hofmann sous CC BY 4.0. Inspiré de SnapMotion, sans lien avec son auteur.",
           "MIT license, as is and without warranty. Upscaling models by Philip Hofmann under CC BY 4.0. Inspired by SnapMotion, not affiliated with its author.", tags=True) +
      note(("Le soutien est facultatif : github.com/sponsors/starbudweiser.", "Support is optional: github.com/sponsors/starbudweiser.")),
      ("Licence", "License"))
