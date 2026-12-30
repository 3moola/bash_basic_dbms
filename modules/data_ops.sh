#!/usr/bin/env bash

# Data operations for the Bash DBMS. Each function receives the database path as $1.
# Data file: <db>/<table>, line 1 is the header, fields are separated by ':'.
# Metadata:  <db>/.<table>_meta, "table_name:..", "cols_count:..", then "column:type".

# Ask for a table and load its details into the caller's variables:
# data_file, cols (column names) and types. Column 1 is the Primary Key.
load_table() {
    local table_name meta_file name type

    read_name table_name "Enter table name: " || return 1
    data_file="$1/$table_name"
    meta_file="$1/.${table_name}_meta"

    if [[ ! -f $data_file || ! -f $meta_file ]]; then
        print_error "Table '$table_name' does not exist."
        return 1
    fi

    cols=()
    types=()
    while IFS=: read -r name type; do
        cols+=("$name")
        types+=("$type")
    done < <(tail -n +3 -- "$meta_file")
}

insert_into_table() {
    local data_file cols types i value row=()

    load_table "$1" || return

    for i in "${!cols[@]}"; do
        while true; do
            read_value value "${types[i]}" "Enter ${cols[i]} (${types[i]}): " || return

            if (( i == 0 )) && pk_exists "$value" "$data_file"; then
                print_error "Primary Key '$value' already exists."
                continue
            fi
            break
        done
        row+=("$value")
    done

    # Join the values with ':' and append the row.
    local IFS=:
    printf '%s\n' "${row[*]}" >> "$data_file" && print_success "Row inserted."
}