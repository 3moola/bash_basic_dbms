#!/usr/bin/env bash

# Table operations for the Bash DBMS.
# Each function receives the database folder path as $1.

create_table() {
    local db_path="$1"
    local table_name data_file meta_file cols_count col_name col_type
    local i existing duplicate header="" meta columns=()

    if [ ! -d "$db_path" ]; then
        print_error "Database folder '$db_path' does not exist."
        return
    fi

    read_name table_name "Enter table name: " || return
    data_file="$db_path/$table_name"
    meta_file="$db_path/.${table_name}_meta"

    if [ -e "$data_file" ] || [ -e "$meta_file" ]; then
        print_error "Table '$table_name' already exists."
        return
    fi

    while true; do
        read -r -p "Enter number of columns: " cols_count || return
        if is_digit "$cols_count" && [ "$cols_count" -gt 0 ]; then
            break
        fi
        print_error "Enter a positive whole number."
    done

    echo "Column 1 is the Primary Key."
    meta="table_name:$table_name"$'\n'"cols_count:$cols_count"$'\n'

    i=1
    while [ "$i" -le "$cols_count" ]; do
        read_name col_name "Enter name for column $i: " || return

        duplicate=0
        for existing in "${columns[@]}"; do
            if [ "$existing" = "$col_name" ]; then
                duplicate=1
                break
            fi
        done

        if [ "$duplicate" -eq 1 ]; then
            print_error "Column '$col_name' already exists."
            continue
        fi

        while true; do
            read -r -p "Enter type for column '$col_name' (int/str): " col_type || return
            case "$col_type" in
                int|str) break ;;
                *) print_error "Type must be int or str." ;;
            esac
        done

        columns+=("$col_name")
        if [ -z "$header" ]; then
            header="$col_name"
        else
            header="$header:$col_name"
        fi
        meta+="$col_name:$col_type"$'\n'
        i=$((i + 1))
    done

    if ! printf '%s\n' "$header" > "$data_file"; then
        print_error "Could not create data file for table '$table_name'."
        return
    fi

    if ! printf '%s' "$meta" > "$meta_file"; then
        rm -f "$data_file"
        print_error "Could not create metadata file for table '$table_name'."
        return
    fi

    echo "Table '$table_name' created successfully."
}

list_tables() {
    local db_path="$1" table_path tables=()

    if [ ! -d "$db_path" ]; then
        print_error "Database folder '$db_path' does not exist."
        return
    fi

    # The * pattern skips hidden metadata files like .table_meta.
    for table_path in "$db_path"/*; do
        [ -f "$table_path" ] && tables+=("$(basename "$table_path")")
    done

    if [ "${#tables[@]}" -eq 0 ]; then
        echo "No tables found."
    else
        echo "Tables:"
        printf -- '- %s\n' "${tables[@]}"
    fi
}

drop_table() {
    local db_path="$1" table_name data_file meta_file confirm

    if [ ! -d "$db_path" ]; then
        print_error "Database folder '$db_path' does not exist."
        return
    fi

    read_name table_name "Enter table name to drop: " || return
    data_file="$db_path/$table_name"
    meta_file="$db_path/.${table_name}_meta"

    if [ ! -e "$data_file" ]; then
        print_error "Table '$table_name' does not exist."
        return
    fi

    read -r -p "Are you sure you want to drop table '$table_name'? (y/n): " confirm || return

    case "$confirm" in
        y|Y)
            rm -f "$data_file" "$meta_file"
            echo "Table '$table_name' dropped."
            ;;
        *)
            echo "Drop cancelled."
            ;;
    esac
}
