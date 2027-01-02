#!/bin/bash
# Filme `testFilm` (lire un PDF, surligner, compléter le protocole) dans un simulateur, en vidéo.
#   natif/outils/film.sh <identifiant du simulateur> <dossier de sortie> [dossier de compilation]
# Sortie : film.mp4 (l'écran, du lancement à la fin) et film.txt (les heures de chaque geste, et celle du début de la vidéo).
set -uo pipefail
SIM=$1; mkdir -p "$2"; SORTIE=$(cd "$2" && pwd); cd "$(dirname "$0")/.."
C=(-project AidesCognitives.xcodeproj -scheme Captures -destination "id=$SIM" -derivedDataPath "${3:-$SORTIE/dd}"
   CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM=)
xcodebuild build-for-testing "${C[@]}" | grep -E "error:|\*\* "
xcrun simctl boot "$SIM" 2>/dev/null; xcrun simctl bootstatus "$SIM"
xcrun simctl ui "$SIM" appearance light
xcrun simctl io "$SIM" recordVideo --codec=h264 --force "$SORTIE/film.mp4" 2> >(while read -r l; do echo "VIDEO $(date +%s) $l"; done | tee -a "$SORTIE/film.txt") &
V=$!; sleep 3
xcodebuild test-without-building "${C[@]}" -only-testing:AidesCaptures/CapturesTests/testFilm | grep -E "error:|\*\* |FILM|Test Case" | tee -a "$SORTIE/film.txt"
kill -INT $V; wait $V
ls -la "$SORTIE"
