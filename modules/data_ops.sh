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
    if printf '%s\n' "${row[*]}" >> "$data_file"; then
        print_success "Row inserted."
    else
        print_error "Could not insert row."
    fi
}

# Ask for a column by name; sets col to its position (starting at 1).
read_column() {
    local name i
    echo "Columns: ${cols[*]}"
    while read_name name "Enter column name: "; do
        for i in "${!cols[@]}"; do
            if [[ ${cols[i]} == "$name" ]]; then
                col=$((i + 1))
                return 0
            fi
        done
        print_error "Column '$name' does not exist."
    done
    return 1
}

select_from_table() {
    local data_file cols types choice col value

    load_table "$1" || return

    echo "1. Select all"
    echo "2. Select with condition"
    read -r -p "Enter your choice: " choice || return

    case $choice in
        1)
            print_table "$data_file"
            ;;
        2)
            read_column || return
            read_value value "${types[col-1]}" "Enter value to match: " || return
            # Appending "" makes awk compare as text.
            V="$value" awk -F: -v c="$col" 'NR == 1 || $c "" == ENVIRON["V"] ""' "$data_file" |
                print_table
            ;;
        *)
            print_error "Invalid choice."
            ;;
    esac
}

delete_from_table() {
    local data_file cols types key tmp

    load_table "$1" || return
    read_value key "${types[0]}" "Enter ${cols[0]} (Primary Key) to delete: " || return

    if ! pk_exists "$key" "$data_file"; then
        print_error "No row with Primary Key '$key'."
        return
    fi

    # Hidden temporary file, so list_tables never shows it.
    tmp="$1/.tmp.$$"
    if cp -p -- "$data_file" "$tmp" &&
        K="$key" awk -F: 'NR == 1 || $1 "" != ENVIRON["K"] ""' "$data_file" > "$tmp" &&
        mv -- "$tmp" "$data_file"; then
        print_success "Row deleted."
    else
        rm -f -- "$tmp"
        print_error "Could not delete row."
    fi
}

update_row() {
    local data_file cols types key col value tmp

    load_table "$1" || return
    read_value key "${types[0]}" "Enter ${cols[0]} (Primary Key) to update: " || return

    if ! pk_exists "$key" "$data_file"; then
        print_error "No row with Primary Key '$key'."
        return
    fi

    read_column || return

    while true; do
        read_value value "${types[col-1]}" "Enter new value (${types[col-1]}): " || return

        # A new Primary Key must not belong to another row.
        if (( col == 1 )) && [[ $value != "$key" ]] && pk_exists "$value" "$data_file"; then
            print_error "Primary Key '$value' already exists."
            continue
        fi
        break
    done

    tmp="$1/.tmp.$$"
    if cp -p -- "$data_file" "$tmp" &&
        K="$key" V="$value" awk -F: -v OFS=: -v c="$col" \
            'NR > 1 && $1 "" == ENVIRON["K"] "" { $c = ENVIRON["V"] } { print }' "$data_file" > "$tmp" &&
        mv -- "$tmp" "$data_file"; then
        print_success "Row updated."
    else
        rm -f -- "$tmp"
        print_error "Could not update row."
    fi
}
