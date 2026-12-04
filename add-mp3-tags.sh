#!/usr/bin/env bash

set -euo pipefail

if [[ $# -lt 5 || $# -gt 6 ]]; then
    echo "Usage: $0 input.mp3 \"Title\" \"Artist\" \"Album\" \"Date\" [cover]"
    exit 1
fi

INPUT="$1"
TITLE="$2"
ARTIST="$3"
ALBUM="$4"
DATE="$5"
COVER="${6:-}"

TEMP1="${INPUT}.tmp.mp3"
TEMP2="${INPUT}.tmp2.mp3"


[[ -f "$INPUT" ]] || { echo "Input not found"; exit 1; }

# Step 1: Add metadata
if ffmpeg -i "$INPUT" \
    -c:a copy \
    -metadata "title=$TITLE" \
    -metadata "artist=$ARTIST" \
    -metadata "album=$ALBUM" \
    -metadata "date=$DATE" \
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



