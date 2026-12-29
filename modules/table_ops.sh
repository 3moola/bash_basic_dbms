#!/usr/bin/env bash

# Table operations for the Bash DBMS.
# Each function receives the database folder path as $1.
# Uses helpers from modules/utils.sh for names, validation, and errors.

create_table() {
    local db_path="$1"
    local table_name
    local data_file
    local meta_file
    local cols_count
    local col_name
    local col_type
    local i
    local existing
    local duplicate
    local header=""
    local columns=()
    local meta_lines=()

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

    # Read a positive whole number of columns.
    while true; do
        read -r -p "Enter number of columns: " cols_count || return

        if is_digit "$cols_count" && [ "$cols_count" -gt 0 ]; then
            break
        fi

        print_error "Enter a positive whole number."
    done

    echo "Column 1 is the Primary Key."

    # Read each column name and type.
    i=1
    while [ "$i" -le "$cols_count" ]; do
        read_name col_name "Enter name for column $i: " || return

        # Make sure this column name is not already used in this table.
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

        # Type must be int or str.
        while true; do
            read -r -p "Enter type for column '$col_name' (int/str): " col_type || return

            case "$col_type" in
                int|str)
                    break
                    ;;
                *)
                    print_error "Type must be int or str."
                    ;;
            esac
        done

        columns+=("$col_name")
        meta_lines+=("$col_name:$col_type")

        if [ -z "$header" ]; then
            header="$col_name"
        else
            header="$header:$col_name"
        fi

        i=$((i + 1))
    done

    # Raw data file: first line is the colon-separated header.
    if ! echo "$header" > "$data_file"; then
        print_error "Could not create data file for table '$table_name'."
        return
    fi

    # Hidden metadata file.
    if ! {
        echo "table_name:$table_name"
        echo "cols_count:$cols_count"
        for existing in "${meta_lines[@]}"; do
            echo "$existing"
        done
    } > "$meta_file"; then
        print_error "Could not create metadata file for table '$table_name'."
        rm -f "$data_file"
        return
    fi

    echo "Table '$table_name' created successfully."
}

list_tables() {
    local db_path="$1"
    local table_path
    local table_name
    local found=0

    if [ ! -d "$db_path" ]; then
        print_error "Database folder '$db_path' does not exist."
        return
    fi

    # The * pattern skips hidden metadata files like .table_meta.
    for table_path in "$db_path"/*; do
        if [ -f "$table_path" ]; then
            table_name="$(basename "$table_path")"

            if [ "$found" -eq 0 ]; then
                echo "Tables:"
            fi

            echo "- $table_name"
            found=1
        fi
    done

    if [ "$found" -eq 0 ]; then
        echo "No tables found."
    fi
}

drop_table() {
    local db_path="$1"
    local table_name
    local data_file
    local meta_file
    local confirm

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
