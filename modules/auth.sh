#!/usr/bin/env bash

# Authentication and authorization.
# ./.users holds one "username:role:salt:sha256" line per user.
# Roles: admin (everything), editor (read and change rows), viewer (read only).

USERS_FILE="./.users"
CURRENT_USER=""
CURRENT_ROLE=""

hash_password() {  # <salt> <password>
    printf '%s%s' "$1" "$2" | sha256sum | cut -d' ' -f1
}

user_exists() {
    [[ -f $USERS_FILE ]] && cut -d: -f1 "$USERS_FILE" | grep -Fxq -- "$1"
}

add_user() {  # <role>
    local name pass again salt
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

    salt=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
    ( umask 077
      printf '%s:%s:%s:%s\n' "$name" "$1" "$salt" "$(hash_password "$salt" "$pass")" >> "$USERS_FILE"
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
    local name pass user role salt hash try

    if [[ ! -s $USERS_FILE ]]; then
        echo "First run: create the admin account."
        add_user admin || return 1
    fi

    for try in 1 2 3; do
        read -r -p "Username: " name || return 1
        IFS= read -r -s -p "Password: " pass || return 1; echo

        while IFS=: read -r user role salt hash; do
            if [[ $user == "$name" && $(hash_password "$salt" "$pass") == "$hash" ]]; then
                CURRENT_USER=$user
                CURRENT_ROLE=$role
                print_success "Welcome, $user ($role)."
                return 0
            fi
        done < "$USERS_FILE"

        print_error "Wrong username or password."
        sleep 1
    done
    return 1
}

# can <function_name> : is the current role allowed to run it?
can() {
    case "$CURRENT_ROLE:$1" in
        admin:*) return 0 ;;
        editor:insert_into_table|editor:update_row|editor:delete_from_table) return 0 ;;
        editor:list_tables|editor:select_from_table) return 0 ;;
        viewer:list_tables|viewer:select_from_table) return 0 ;;
    esac
    print_error "Permission denied for role '$CURRENT_ROLE'."
    return 1
}
