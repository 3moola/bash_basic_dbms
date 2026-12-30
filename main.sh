#!/usr/bin/env bash

# Go to the folder where this script is stored.
cd "$(dirname "$0")" || {
    echo "Error: Could not go to the script folder."
    exit 1
}

mkdir -p ./databases

for module in utils auth table_ops data_ops db_ops; do
    if [ ! -f "./modules/$module.sh" ]; then
        echo "Error: ./modules/$module.sh not found."
        exit 1
    fi
    source "./modules/$module.sh"
done

show_main_menu() {
    cat <<'EOF'

========== Bash DBMS ==========
1. Create Database
2. List Databases
3. Connect To Database
4. Drop Database
5. Add User
6. Exit
===============================
EOF
}

login || exit 1
wait_for_enter

while true; do
    clear_screen
    show_main_menu
    read -r -p "Enter your choice: " choice || {
        echo
        echo "Goodbye!"
        exit 0
    }

    case "$choice" in
        1) can create_db && create_db ;;
        2) list_dbs ;;
        3) connect_db ;;
        4) can drop_db && drop_db ;;
        5) can create_user && create_user ;;
        6) echo "Goodbye!"; exit 0 ;;
        *) echo "Invalid choice. Please enter a number from 1 to 6." ;;
    esac

    wait_for_enter
done
