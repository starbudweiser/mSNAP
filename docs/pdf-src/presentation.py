"""mSNAP, document « Présentation » (FR | EN)."""
from socle_pdf import *

d = Doc("presentation", ("Présentation", "Overview"), "cover-presentation.jpg")
d.cover(("Choisir une image précise dans une vidéo, l'enregistrer et l'agrandir avec une IA qui tourne sur le Mac.",
         "Pick one exact frame in a video, save it and upscale it with an AI model that runs on your Mac."))
d.toc()

S1 = ("Pourquoi", "Why")
d.opener("1", ("Pourquoi mSNAP", "Why mSNAP"),
         ("Une capture d'écran prend ce que l'écran affiche, souvent un instant trop tôt ou trop tard. mSNAP lit la vidéo elle-même et vous laisse avancer image par image jusqu'à la bonne.",
          "A screenshot takes whatever the screen shows, often a moment too early or too late. mSNAP reads the video itself and lets you step frame by frame to the right one."),
         "ch-open.jpg", S1)

d.add(title(S1, ("Ce que fait mSNAP", "What mSNAP does")) +
      cards([("Trouver l'image", "La pellicule donne une vue d'ensemble, puis les flèches avancent d'une image à la fois.",
              "Find the frame", "The filmstrip gives an overview, then the arrow keys move one frame at a time."),
             ("L'enregistrer", "PNG, JPEG, HEIF ou TIFF, avec la date et la position GPS de la vidéo quand elle les contient.",
              "Save it", "PNG, JPEG, HEIF or TIFF, with the video's date and GPS position when it has them."),
             ("L'agrandir", "En 2× ou 4× avec CoreML sur votre Mac. Il n'y a pas de débruitage : la peau et les cheveux gardent leur texture.",
              "Upscale it", "2× or 4× with CoreML on your Mac. There is no denoising pass, so skin and hair keep their texture."),
             ("Aller plus loin", "Une image toutes les N secondes entre deux repères, un GIF animé ou un MP4 en boucle.",
              "Go further", "One frame every N seconds between two markers, an animated GIF or a looping MP4.")]),
      S1)

d.add(title(("La fenêtre", "The window"), ("Tout est à l'écran", "Everything on one screen")) +
      shot("fenetre", ("La vidéo au centre, le transport et la pellicule en dessous, les réglages de capture à droite.",
                       "The video in the middle, transport and filmstrip below, capture settings on the right."), width="92%"),
      ("La fenêtre", "The window"))

S2 = ("Comment ça marche", "How it works")
d.opener("2", ("Comment ça marche", "How it works"),
         ("Ouvrir, s'arrêter sur l'image, capturer.", "Open, stop on the frame, capture."), "ch-capture.jpg", S2, right=True)

d.add(title(S2, ("En quatre étapes", "In four steps")) +
      steps([("<b>Ouvrez une vidéo</b> depuis le Finder, votre photothèque Photos ou un lien HTTP.", "<b>Open a video</b> from the Finder, your Photos library or an HTTP link."),
             ("<b>Placez-vous sur l'image</b> avec la pellicule, puis les flèches gauche et droite.", "<b>Land on the frame</b> with the filmstrip, then the left and right arrows."),
             ("<b>Choisissez le format</b> et, si vous voulez, l'agrandissement 2× ou 4×.", "<b>Choose the format</b> and, if you like, the 2× or 4× upscale."),
             ("<b>Capturez</b> avec ⌘S et choisissez où enregistrer.", "<b>Capture</b> with ⌘S and choose where to save.")]) +
      note(("La vidéo d'origine n'est jamais modifiée, même quand vous la tournez ou la retournez.",
            "The original video is never modified, even when you rotate or flip it.")),
      S2)

d.add(title(("Avant / Après", "Before / After"), ("Juger sur pièce", "See the difference")) +
      shot("avantapres", ("À gauche du curseur, l'image de la vidéo ; à droite, la version agrandie.",
                          "Left of the handle, the video frame; right of it, the upscaled version."), width="92%"),
      ("Avant / Après", "Before / After"))

S3 = ("En bref", "At a glance")
d.opener("3", ("En bref", "At a glance"), ("La fiche technique et les limites.", "Technical facts and limits."), "ch-enhance.jpg", S3)

d.add(title(S3, ("Fiche technique", "Facts and limits")) +
      table((["Sujet", "Détail"], ["Topic", "Detail"]),
            [(["Version", "1.0.5, licence MIT"], ["Version", "1.0.5, MIT license"]),
             (["Système", "macOS 14 ou plus récent, Apple Silicon"], ["System", "macOS 14 or later, Apple Silicon"]),
             (["Langues", "français, anglais, italien, espagnol"], ["Languages", "French, English, Italian, Spanish"]),
             (["Agrandissement", "NomosUni (2×) et NomosWebPhoto (4×) de Philip Hofmann, CC BY 4.0"], ["Upscaling", "NomosUni (2×) and NomosWebPhoto (4×) by Philip Hofmann, CC BY 4.0"]),
             (["Apparence", "Auto, Sable ou Sombre"], ["Appearance", "Auto, Sand or Dark"])]) +
      h3(("À savoir", "Good to know")) +
      bullets([("Le traitement des images se fait sur votre Mac. Le réseau sert aux mises à jour, aux liens HTTP que vous ouvrez et aux vidéos Photos restées dans iCloud.",
                "Images are processed on your Mac. The network is used for updates, for HTTP links you open and for Photos videos still in iCloud."),
               ("Un GIF s'arrête à 300 images, soit 20 secondes à 15 images par seconde.", "A GIF stops at 300 frames, which is 20 seconds at 15 frames per second."),
               ("Les GIF et MP4 ne passent pas par l'agrandissement et n'ont pas de son.", "GIF and MP4 files are not upscaled and carry no sound."),
               ("mSNAP s'inspire de SnapMotion, sans lien avec son auteur.", "mSNAP is inspired by SnapMotion and is not affiliated with its author.")]),
      S3)

d.chapter("4", ("Licence et soutien", "License and support"))
d.add(title(("Licence et soutien", "License and support"), ("Libre et gratuit", "Free and open source")) +
      identity("mSNAP fait partie du DESKTOP MAC TOOLKIT.", "mSNAP is part of the DESKTOP MAC TOOLKIT.") +
      text("mSNAP est publié sous <b>licence MIT</b>, en l'état et sans garantie. Le code source est sur <b>github.com/starbudweiser/mSNAP</b>.",
           "mSNAP is released under the <b>MIT license</b>, as is and without warranty. The source code is at <b>github.com/starbudweiser/mSNAP</b>.", tags=True) +
      note(("Le soutien est facultatif et ne débloque rien de plus : github.com/sponsors/starbudweiser.",
            "Support is optional and unlocks nothing extra: github.com/sponsors/starbudweiser.")) +
      stats([("4", ("formats d'image", "image formats")), ("3", ("dispositions", "layouts")), ("4", ("langues", "languages")), ("2", ("modèles d'IA", "AI models"))]),
      ("Licence", "License"))
