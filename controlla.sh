#!/usr/bin/env bash
# Apre il file dell'aggiornamento e lo lascia passare solo se è firmato con la chiave giusta ed è integro.
#   controlla.sh <cartella con aggiornamento-*.tar> <cartella del sito> <chiave pubblica>
set -euo pipefail
muori() { echo "::error::$*"; exit 1; }
[ -s "$3" ] || muori "Manca $3 in questo repository."
[ "$(find "$1" -name 'aggiornamento-*.tar' | wc -l)" = 1 ] || muori "Nella release serve un solo file aggiornamento-X.Y.Z.tar."
mkdir -p "$2"; tar -C "$2" --no-same-owner -xf "$(find "$1" -name 'aggiornamento-*.tar')"
K="$(mktemp)"; gpg --batch --dearmor <"$3" >"$K"
I="$2/dists/stabile/InRelease"; P=main/binary-amd64/Packages; F="$2/dists/stabile/$P"
[ -s "$I" ] && [ -s "$F" ] || muori "Il file non contiene un aggiornamento di MCT OS."
gpgv -q --keyring "$K" "$I" || muori "La firma non è della chiave in $3: non pubblico."
cmp -s "$K" "$2/mct-os.gpg" || muori "La chiave dentro il file è diversa da $3."
gpgv -q --keyring "$K" --output - "$I" | grep -q "^ $(sha256sum "$F" | cut -d' ' -f1) .* $P\$" || muori "L'indice non corrisponde alla firma."
awk '/^Filename: /{f=$2} /^SHA256: /{print $2 "  " f}' "$F" >"$K.somme"; [ -s "$K.somme" ] || muori "L'indice è vuoto."
( cd "$2" && sha256sum -c --quiet "$K.somme" ) || muori "Un pacchetto è rovinato: ricarica il file."
[ "$(find "$2/pool" -type f | wc -l)" = "$(wc -l <"$K.somme")" ] || muori "Ci sono pacchetti che l'indice non elenca."
echo "Firma e pacchetti a posto: $(wc -l <"$K.somme")."
