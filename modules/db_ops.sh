#!/usr/bin/env bash

# Database operations for the Bash DBMS.
# Uses helpers from modules/utils.sh.

create_db() {
    local db_name

    read_name db_name "Enter new database name: " || return

    if [ -e "./databases/$db_name" ]; then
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
    local db_path found=0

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
    local db_name confirm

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
    cat <<EOF

========== Database: $1 ==========
1. Create Table
2. List Tables
3. Drop Table
4. Insert into Table
5. Select From Table
6. Delete From Table
7. Update Row
8. Back to Main Menu
========================================
EOF
}

connect_db() {
    local db_name db_path choice

    read_name db_name "Enter database name to connect to: " || return
    db_path="./databases/$db_name"

    if [ ! -d "$db_path" ]; then
        print_error "Database '$db_name' does not exist."
        return
    fi

    echo "Connected to database '$db_name'."

    while true; do
        clear_screen
        show_db_menu "$db_name"

        if ! read -r -p "Enter your choice: " choice; then
            echo
            echo "Back to Main Menu."
            return
        fi

        case "$choice" in
            1) can create_table && create_table "$db_path" ;;
            2) can list_tables && list_tables "$db_path" ;;
            3) can drop_table && drop_table "$db_path" ;;
            4) can insert_into_table && insert_into_table "$db_path" ;;
            5) can select_from_table && select_from_table "$db_path" ;;
            6) can delete_from_table && delete_from_table "$db_path" ;;
            7) can update_row && update_row "$db_path" ;;
            8) echo "Back to Main Menu."; return ;;
            *) echo "Invalid choice. Please enter a number from 1 to 8." ;;
        esac

        wait_for_enter
    done
}
