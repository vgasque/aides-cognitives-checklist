#!/bin/bash
# Les adresses du site, inscrites dans l'app au moment de la signer (A2122). Xcode Cloud lance ce script juste après la copie
# du dépôt. Le dépôt est PUBLIC : aucune adresse n'y figure, ni ici, ni dans un message. Elles viennent de la variable SECRÈTE
# `SITE_DOMAINES` du workflow (App Store Connect), séparées par des virgules ou des espaces, la première étant celle des
# liens envoyés. Sans variable, rien n'est inscrit : l'app envoie le code seul et la signature n'exige rien de plus.
set -euo pipefail
cd "$(dirname "$0")/.."
droits=App/Apple/AidesCognitives.entitlements
infos=App/Apple/Info.plist
cle=com.apple.developer.associated-domains
buddy=/usr/libexec/PlistBuddy

read -r -a adresses <<< "$(printf '%s' "${SITE_DOMAINES:-}" | tr ',;\n\t' '    ')"
if [ "${#adresses[@]}" -eq 0 ]; then echo "SITE_DOMAINES absente : l'app enverra le code seul."; exit 0; fi

"$buddy" -c "Add :$cle array" "$droits"
n=0
for a in "${adresses[@]}"; do
  a="$(printf '%s' "$a" | tr '[:upper:]' '[:lower:]')"; a="${a#https://}"; a="${a%/}"
  if ! [[ "$a" =~ ^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z][a-z0-9-]*[a-z0-9]$ ]]; then
    echo "error: l'adresse n° $((n + 1)) de SITE_DOMAINES n'est pas un nom de site (attendu : exemple.fr)"; exit 1
  fi
  "$buddy" -c "Add :$cle:$n string applinks:$a" "$droits"
  if [ "$n" -eq 0 ]; then "$buddy" -c "Add :SiteDomaine string $a" "$infos"; fi
  n=$((n + 1))
done
echo "$n adresse(s) inscrite(s)."
