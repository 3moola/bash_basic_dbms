#!/usr/bin/env bash

# Database operations for the Bash DBMS.
# Uses helpers from modules/utils.sh for input reading and error messages.

# Call a table/data function from another module if it exists yet.
run_table_function() {
    local function_name="$1"
    local db_path="$2"

    if declare -F "$function_name" > /dev/null 2>&1; then
        "$function_name" "$db_path"
    else
        echo "Not implemented yet."
    fi
}

create_db() {
    local db_name

    read_name db_name "Enter new database name: " || return

    if [ -d "./databases/$db_name" ]; then
        print_error "Database '$db_name' already exists."
        return
    fi

    if mkdir -p "./databases/$db_name"; then
        echo "Database '$db_name' created successfully."
    else
        print_error "Could not create database '$db_name'."
    fi
}

list_dbs() {
    local db_path
    local found=0

    for db_path in ./databases/*; do
        if [ -d "$db_path" ]; then
            if [ "$found" -eq 0 ]; then
                echo "Databases:"
            fi
            echo "- $(basename "$db_path")"
            found=1
        fi
    done

    if [ "$found" -eq 0 ]; then
        echo "No databases found."
    fi
}

drop_db() {
    local db_name
    local confirm

    list_dbs

    read_name db_name "Enter database name to drop: " || return

    if [ ! -d "./databases/$db_name" ]; then
        print_error "Database '$db_name' does not exist."
        return
    fi

    read -r -p "Are you sure you want to drop '$db_name'? (y/n): " confirm || return

    case "$confirm" in
        y|Y)
            rm -rf "./databases/$db_name"
            echo "Database '$db_name' dropped."
            ;;
        *)
            echo "Drop cancelled."
            ;;
    esac
}

show_db_menu() {
    local db_name="$1"

    echo
    echo "========== Database: $db_name =========="
    echo "1. Create Table"
    echo "2. List Tables"
    echo "3. Drop Table"
    echo "4. Insert into Table"
    echo "5. Select From Table"
    echo "6. Delete From Table"
    echo "7. Update Row"
    echo "8. Back to Main Menu"
    echo "========================================"
}

connect_db() {
    local db_name
    local db_path
    local choice

    read_name db_name "Enter database name to connect to: " || return

    db_path="./databases/$db_name"

    if [ ! -d "$db_path" ]; then
        print_error "Database '$db_name' does not exist."
        return
    fi

    echo "Connected to database '$db_name'."

    while true; do
        show_db_menu "$db_name"

        if ! read -r -p "Enter your choice: " choice; then
            echo
            echo "Back to Main Menu."
            return
        fi

        case "$choice" in
            1)
                run_table_function "create_table" "$db_path"
                ;;
            2)
                run_table_function "list_tables" "$db_path"
                ;;
            3)
                run_table_function "drop_table" "$db_path"
                ;;
            4)
                run_table_function "insert_into_table" "$db_path"
                ;;
            5)
                run_table_function "select_from_table" "$db_path"
                ;;
            6)
                run_table_function "delete_from_table" "$db_path"
                ;;
            7)
                run_table_function "update_row" "$db_path"
                ;;
            8)
                echo "Back to Main Menu."
                return
                ;;
            *)
                echo "Invalid choice. Please enter a number from 1 to 8."
                ;;
        esac
    done
}
