#!/usr/bin/env bash

# Authentication and authorization.
# ./.users holds one "username:role:sha256" line per user.
# Roles: admin (everything), editor (read and change rows), viewer (read only).

USERS_FILE="./.users"
CURRENT_USER=""
CURRENT_ROLE=""

hash_password() {
    printf '%s' "$1" | sha256sum | cut -d' ' -f1
}

user_exists() {
    [[ -f $USERS_FILE ]] && grep -q "^$1:" "$USERS_FILE"
}

add_user() {  # <role>
    local name pass again

    while true; do
        read_name name "New username: " || return 1
        user_exists "$name" || break
        print_error "User '$name' already exists."
    done

    while true; do
        IFS= read -r -s -p "New password (6+ characters): " pass || return 1; echo
        IFS= read -r -s -p "Repeat password: " again || return 1; echo
        if (( ${#pass} < 6 )); then
            print_error "Password is too short."
        elif [[ $pass != "$again" ]]; then
            print_error "Passwords don't match."
        else
            break
        fi
    done

    ( umask 077
      printf '%s:%s:%s\n' "$name" "$1" "$(hash_password "$pass")" >> "$USERS_FILE"
    ) && print_success "User '$name' created as $1."
}

create_user() {
    local role

    while read -r -p "Role (admin/editor/viewer): " role; do
        case $role in
            admin|editor|viewer) add_user "$role"; return ;;
            *) print_error "Unknown role." ;;
        esac
    done
}

# Returns 0 after a successful login, 1 after 3 failures or Ctrl+D.
login() {
    local name pass role hash try

    if [[ ! -s $USERS_FILE ]]; then
        echo "First run: create the admin account."
        add_user admin || return 1
    fi

    for try in 1 2 3; do
        read -r -p "Username: " name || return 1
        IFS= read -r -s -p "Password: " pass || return 1; echo
        hash=$(hash_password "$pass")
        role=$(awk -F: -v u="$name" -v h="$hash" '$1 == u && $3 == h { print $2; exit }' "$USERS_FILE")

        if [[ -n $role ]]; then
            CURRENT_USER=$name
            CURRENT_ROLE=$role
            print_success "Welcome, $name ($role)."
            return 0
        fi

        print_error "Wrong username or password."
        sleep 1
    done
    return 1
}

# can <function_name> : is the current role allowed to run it?
can() {
    case "$CURRENT_ROLE:$1" in
        admin:*) return 0 ;;
        editor:list_tables|editor:select_from_table|editor:insert_into_table|editor:update_row|editor:delete_from_table) return 0 ;;
        viewer:list_tables|viewer:select_from_table) return 0 ;;
    esac
    print_error "Permission denied for role '$CURRENT_ROLE'."
    return 1
}
