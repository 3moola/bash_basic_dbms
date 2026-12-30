#!/usr/bin/env bash
# utils.sh - shared validation and messages. Load with: source ./modules/utils.sh
# Field separator is ':' and column types are 'int' or 'str'.

print_error()   { printf '\033[31mError: %s\033[0m\n' "$*" >&2; }
print_success() { printf '\033[32m%s\033[0m\n' "$*"; }

# clear_screen : clear the terminal when output is a terminal.
clear_screen() {
    [[ -t 1 ]] || return 0
    command -v clear >/dev/null 2>&1 && clear || printf '\033[2J\033[H'
}

# wait_for_enter : hold messages on screen until the user presses Enter.
wait_for_enter() {
    [[ -t 0 ]] || return 0
    read -r -p "Press Enter to continue..." _ || true
}

# print_table [file] : print colon-separated data in aligned columns.
# Reads from stdin when no file is given. Falls back to awk if 'column' is missing.
print_table() {
    local input=()
    [[ $# -gt 0 ]] && input=("$1")

    if command -v column >/dev/null 2>&1; then
        column -t -s ':' "${input[@]}"
    else
        awk -F: '
            { rows[NR] = $0
              for (i = 1; i <= NF; i++) if (length($i) > w[i]) w[i] = length($i) }
            END {
              for (r = 1; r <= NR; r++) {
                n = split(rows[r], f, ":")
                for (i = 1; i <= n; i++) printf "%-*s", w[i] + 2, f[i]
                printf "\n"
              }
            }' "${input[@]}"
    fi
}

# Database, table and column names: a letter first, then letters, digits or _.
# No spaces or symbols, at most 64 characters.
is_valid_name() {
    local LC_ALL=C
    (( ${#1} <= 64 )) && [[ $1 =~ ^[A-Za-z][A-Za-z0-9_]*$ ]]
}

# Non-negative whole number, no leading zeros (so 1 and 01 can't both be keys).
is_digit() {
    local LC_ALL=C
    [[ $1 =~ ^(0|[1-9][0-9]*)$ ]]
}

# Not blank; no ':' (our separator) and no control characters.
is_string() {
    [[ -n ${1//[[:space:]]/} && $1 != *:* && $1 != *[[:cntrl:]]* ]]
}

# validate_value <int|str> <value> : check a value against its column type.
validate_value() {
    case $1 in
        int) is_digit "$2"  || { print_error "Enter digits only, without leading zeros."; return 1; } ;;
        str) is_string "$2" || { print_error "Value can't be empty or contain ':'."; return 1; } ;;
        *)   print_error "Unknown type '$1'."; return 1 ;;
    esac
}

# pk_exists <value> <data_file> : true if the first column already has the value.
# Line 1 of the data file is the header, so it is skipped.
pk_exists() {
    [[ -f $2 ]] && tail -n +2 -- "$2" | cut -d: -f1 | grep -Fxq -- "$1"
}

# read_name <variable> <prompt> : ask until the name is valid (1 on Ctrl+D).
read_name() {
    local _input
    while IFS= read -r -p "$2" _input; do
        if is_valid_name "$_input"; then
            printf -v "$1" '%s' "$_input"
            return 0
        fi
        print_error "Start with a letter; use only letters, digits and _ (max 64 chars)."
    done
    return 1
}

# read_value <variable> <int|str> <prompt> : ask until the value fits the type.
read_value() {
    local _input
    [[ $2 == int || $2 == str ]] || { print_error "Unknown type '$2'."; return 1; }
    while IFS= read -r -p "$3" _input; do
        if validate_value "$2" "$_input"; then
            printf -v "$1" '%s' "$_input"
            return 0
        fi
    done
    return 1
}
