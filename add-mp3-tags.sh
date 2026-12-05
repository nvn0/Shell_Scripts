#!/usr/bin/env bash

set -euo pipefail

if [[ $# -lt 1 ]]; then
    echo "Usage: $0 input.mp3 [-t title] [-a artist] [-l album] [-d date] [-c cover]"
    exit 1
fi




INPUT="$1"
shift

TITLE=""
ARTIST=""
ALBUM=""
DATE=""
COVER=""

while getopts ":t:a:l:d:c:h" opt; do
    case "$opt" in
        t) TITLE="$OPTARG" ;;
        a) ARTIST="$OPTARG" ;;
        l) ALBUM="$OPTARG" ;;
        d) DATE="$OPTARG" ;;
        c) COVER="$OPTARG" ;;
        h)
            echo "Usage: $0 input.mp3 [-t title] [-a artist] [-l album] [-d date] [-c cover]"
            exit 0
            ;;
        :)
            echo "Option -$OPTARG requires an argument." >&2
            exit 1
            ;;
        \?)
            echo "Unknown option: -$OPTARG" >&2
            exit 1
            ;;
    esac
done


METADATA=()

[[ -n "$TITLE" ]]  && METADATA+=(-metadata "title=$TITLE")
[[ -n "$ARTIST" ]] && METADATA+=(-metadata "artist=$ARTIST")
[[ -n "$ALBUM" ]]  && METADATA+=(-metadata "album=$ALBUM")
[[ -n "$DATE" ]]   && METADATA+=(-metadata "date=$DATE")



TEMP1="${INPUT}.tmp.mp3"
TEMP2="${INPUT}.tmp2.mp3"


[[ -f "$INPUT" ]] || { echo "Input not found"; exit 1; }



# Confirmação
read -r -p "Do you want to continue? [y/N] " CONFIRM

if [[ ! "$CONFIRM" =~ ^[Yy](es)?$ ]]; then
    echo "Operation cancelled."
    exit 1
fi

echo "Starting..."



# Step 1: Add metadata
if ffmpeg -i "$INPUT" \
    -c:a copy \
    "${METADATA[@]}" \
    "$TEMP1"; then

    echo "[OK] Metadata added successfully."

else
    echo "[ERROR] Failed to add metadata." >&2
    rm -f "$TEMP1"
    exit 1
fi


# Step 2: Add thumbnail (optional)
if [[ -n "$COVER" ]]; then
    [[ -f "$COVER" ]] || { echo "Cover not found"; exit 1; }

    if ffmpeg -i "$TEMP1" -i "$COVER" \
        -map 0:a -map 1:v \
        -c:a copy \
        -id3v2_version 3 \
        -metadata:s:v title="Album cover" \
        -metadata:s:v comment="Cover (Front)" \
        "$TEMP2"; then

        echo "[OK] Thumbnail added successfully."
    else
        echo "[ERROR] Failed to add thumbnail." >&2
        rm -f "$TEMP1" "$TEMP2"
        exit 1
    fi
else
    mv "$TEMP1" "$TEMP2"
fi

# Step 3: Replace original file
if mv "$TEMP2" "$INPUT"; then
    rm -f "$TEMP1"
    echo "[OK] File successfully updated: $INPUT"
else
    echo "[ERROR] Failed to replace original file." >&2
    exit 1
fi



