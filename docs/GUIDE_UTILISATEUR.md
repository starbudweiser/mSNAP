# mSNAP : guide utilisateur

Version 1.0.5 · macOS 14 ou plus récent (Apple Silicon) · DESKTOP MAC TOOLKIT

mSNAP sert à choisir une image précise dans une vidéo, à l'enregistrer et, si on veut, à l'agrandir avec une IA qui tourne sur le Mac. Version mise en page : [guide PDF](mSNAP-guide-FR-EN.pdf), [présentation PDF](mSNAP-presentation-FR-EN.pdf).

![Fenêtre de mSNAP](img/fenetre-fr.png)

## Installer

Téléchargez le zip de la [dernière version](https://github.com/starbudweiser/mSNAP/releases/latest), décompressez-le et déposez `mSNAP.app` dans Applications. L'appli est signée et notarisée.

## Ouvrir une vidéo

- Bouton « Ouvrir… » (⌘O), glisser-déposer sur la fenêtre, ou « Ouvrir avec » dans le Finder.
- « Photos » liste les 120 vidéos les plus récentes de la photothèque. macOS demande votre accord la première fois.
- « Lien HTTP » ouvre l'adresse d'un fichier vidéo en http ou https.

## Se déplacer

| Geste | Effet |
| --- | --- |
| Espace | Lire ou mettre en pause |
| ← → (boutons -1f, +1f) | Une image en arrière ou en avant |
| -1s, +1s | Une seconde en arrière ou en avant |
| Clic ou glissé sur la pellicule ou la barre | Aller à cet endroit |
| I, O (boutons [ In, Out ]) | Début et fin de la plage des lots et animations |

Les boutons -90°, +90°, H et V tournent ou retournent l'image, pour les captures, les lots, les GIF et les MP4. La vidéo d'origine n'est pas modifiée.

## Dispositions et apparence

« Épuré » (par défaut), « Banc » (colonne des sources et captures récentes) et « Cinéma » (captures récentes, tiroir de droite refermable). La barre du haut propose aussi le thème (Auto, Sable, Sombre), la langue (français, anglais, italien, espagnol) et la grille des tiers.

## Capturer

1. Choisissez PNG, JPEG, HEIF ou TIFF. La qualité (50 à 100 %) concerne JPEG et HEIF.
2. Activez « Copier presse-papiers » si vous voulez aussi coller l'image ailleurs.
3. Cliquez sur « Capturer l'image » ou tapez ⌘S, puis choisissez l'emplacement.

En Banc et Cinéma, un clic sur une capture récente montre le fichier dans le Finder.

## Agrandir

| Niveau | Effet |
| --- | --- |
| 1× Net | Même taille, léger micro-contraste, sans modèle d'IA |
| 2× UHD (par défaut) | Modèle NomosUni (SPAN), largeur et hauteur doublées |
| 4× Studio | Modèle NomosWebPhoto (RealPLKSR), côtés quadruplés, plus lent |

Aucun débruitage n'est appliqué. L'agrandissement est activé au départ : coupez « Modèle Photo Ultra HD » pour garder la taille d'origine. « Avant / Après » affiche, vidéo en pause, un curseur de comparaison ; l'aperçu est calculé à 1280 pixels au plus.

![Comparaison avant / après](img/avantapres-fr.png)

## Lots

Posez In et Out, ouvrez l'onglet « Batch », réglez l'intervalle et cliquez sur « Extraire le lot ». Les fichiers s'appellent `nom_batch_0001`, `0002`, etc. Un nouveau lot dans le même dossier continue la numérotation sans rien écraser. « Annuler » garde les images déjà écrites.

## GIF et MP4

L'onglet « GIF / MP4 » exporte la plage In / Out (toute la vidéo si vous n'avez rien marqué), de 5 à 30 images par seconde. Le GIF est limité à 960 pixels de large et 300 images ; la suite de la plage est coupée. Sans « Boucle infinie », il se joue une fois. Le MP4 garde la taille de la vidéo. Ni l'un ni l'autre n'est agrandi ou sonorisé.

## Métadonnées

La date EXIF et IPTC est celle de la vidéo, plus le temps écoulé jusqu'à l'image. Sans date dans la vidéo, mSNAP prend la date de création du fichier ; un lien HTTP sans date n'en reçoit aucune. La position GPS n'est écrite que si la vidéo la contient. L'onglet « EXIF » montre ces valeurs et permet de les retirer.

## Mises à jour

mSNAP interroge GitHub une fois par jour et vérifie la signature de la nouvelle version. L'installation automatique (Réglages, ⌘,) attend qu'aucune vidéo ne soit ouverte et qu'aucun traitement ne tourne. Si vous la désactivez, l'appli signale seulement la nouvelle version.

## Confidentialité et crédits

Les images sont traitées sur votre Mac. Le réseau sert aux mises à jour, aux liens HTTP que vous ouvrez et aux vidéos Photos restées dans iCloud. Licence MIT, fourni en l'état. Modèles de Philip Hofmann, CC BY 4.0 ([crédits](../Resources/models/CREDITS.md)). Inspiré de SnapMotion, sans lien avec son auteur.
