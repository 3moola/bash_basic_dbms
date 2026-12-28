#!/usr/bin/env bash

# Go to the folder where this script is stored.
cd "$(dirname "$0")" || {
    echo "Error: Could not go to the script folder."
    exit 1
}

# Create ./databases if it does not exist.
mkdir -p "./databases"

# utils.sh is required for shared validation and error messages.
if [ ! -f "./modules/utils.sh" ]; then
    echo "Error: ./modules/utils.sh not found."
    exit 1
fi
source "./modules/utils.sh"

# Load table/data modules when they exist.
if [ -f "./modules/table_ops.sh" ]; then
    source "./modules/table_ops.sh"
fi

if [ -f "./modules/data_ops.sh" ]; then
    source "./modules/data_ops.sh"
fi

# This module is required for the main menu.
source "./modules/db_ops.sh"

show_main_menu() {
    echo
    echo "========== Bash DBMS =========="
    echo "1. Create Database"
    echo "2. List Databases"
    echo "3. Connect To Database"
    echo "4. Drop Database"
    echo "5. Exit"
    echo "==============================="
}

while true; do
    show_main_menu

    if ! read -r -p "Enter your choice: " choice; then
        echo
        echo "Goodbye!"
        exit 0
    fi

    case "$choice" in
        1)
            create_db
            ;;
        2)
            list_dbs
            ;;
        3)
            connect_db
            ;;
        4)
            drop_db
            ;;
        5)
            echo "Goodbye!"
            exit 0
            ;;
        *)
            echo "Invalid choice. Please enter a number from 1 to 5."
            ;;
    esac
done
