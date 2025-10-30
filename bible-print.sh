#!/bin/bash

# =================================================================
# SCRIPT: VERSÍCULO ALEATORIO FORMATO CITA
# =================================================================
declare -a JSON_FILES=("rv_1858.json" "rv_1909.json" "rv_1909_strongs.json" "rvg.json" "sagradas.json")

MAX_WIDTH=70

clean_text() {
    sed -r 's/\{[HG][0-9]*\}//g; s/<[^>]*>//g'
}

get_metadata() {
    local file="$1"
    if [ -f "$file" ]; then
        jq -r '.metadata | select(.name != null) | "\(.name)"' "$file" 2>/dev/null
    fi
}

format_and_center_quote() {
    local text="$1"

    local formatted_text=$(echo "$text" | fmt -w $MAX_WIDTH)

    local terminal_width=$(tput cols 2>/dev/null || echo 80)

    local padding=$(((terminal_width - MAX_WIDTH) / 2))
    local margin_spaces=$(printf "%*s" $padding "")

    echo -e "$formatted_text" | while IFS= read -r line; do
        echo "$margin_spaces$line"
    done
}

mode_random_verse() {
    if ! command -v jq &> /dev/null; then
        echo "ERROR: Se requiere 'jq'." >&2
        exit 1
    fi

    local num_files=${#JSON_FILES[@]}
    if [ "$num_files" -eq 0 ]; then
        echo "ERROR: No se encontraron archivos JSON de la Biblia." >&2
        exit 1
    fi

    local random_index_file=$(( $(head -c 4 /dev/random 2>/dev/null | od -An -i | tr -d ' ') % num_files ))
    local random_file="${JSON_FILES[$random_index_file]}"

    if [ ! -f "$random_file" ]; then
        echo "ERROR: Archivo seleccionado aleatoriamente no encontrado: $random_file" >&2
        exit 1
    fi

    local total_verses=$(jq '.verses | length' "$random_file" 2>/dev/null)

    if [ -z "$total_verses" ] || [ "$total_verses" -eq 0 ]; then
        echo "ERROR: La versión '$random_file' está vacía o es inválida." >&2
        return 1
    fi

    local random_bytes=$(head -c 8 /dev/random 2>/dev/null | od -An -t u8 | tr -d ' ')
    local random_index_verse=$((random_bytes % total_verses))

    local result=$(
        jq -r --arg index "$random_index_verse" \
              '.verses[($index | tonumber)] |
               "\(.book_name) \(.chapter):\(.verse)\t\(.text)"
              ' "$random_file" 2>/dev/null | clean_text
    )

    local version_name=$(get_metadata "$random_file")
    local reference=$(echo -e "$result" | cut -f 1)
    local text=$(echo -e "$result" | cut -f 2)
    local full_citation="$reference ($version_name)"


    echo ""

    format_and_center_quote "\"$text\""

    local ref_length=${#full_citation}
    local ref_padding=$(((terminal_width - ref_length) / 2))
    local ref_margin_spaces=$(printf "%*s" $ref_padding "")

    echo ""
    echo "$ref_margin_spaces— $full_citation"
    echo ""
}

mode_random_verse
