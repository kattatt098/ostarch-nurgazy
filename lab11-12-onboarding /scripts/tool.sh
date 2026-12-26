#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR
set -E # the trap also works inside functions

usage() {
    echo "usage: tool.sh [disk | users | check NAME | newuser NAME | -h]"
}

bad_call() {
    echo "tool.sh: $1" >&2
    usage >&2
    exit 2
}

require_name() {
    local user="$1" action="$2"
    [[ -n "$user" ]] || bad_call "give a user name, for example: tool.sh $action dabenova"
    [[ "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]] ||
        bad_call "user name must be 3-16 lowercase letters or digits, got '$user'"
}

do_disk() {
    df -h
}

do_users() {
    who
}

do_check() {
    local user="$1"
    require_name "$user" check
    if ! id "$user" &>/dev/null; then
        echo "tool.sh: account '$user' does not exist"
        return 0
    fi
    id "$user"
    ls -ld "/home/$user"
}

do_newuser() {
    local user="$1"
    require_name "$user" newuser
    if [[ $EUID -ne 0 ]]; then
        echo "tool.sh: newuser needs root, run: sudo ./scripts/tool.sh newuser $user" >&2
        exit 1
    fi
    if id "$user" &>/dev/null; then
        echo "tool.sh: account '$user' already exists - nothing changed" >&2
        exit 3
    fi
    getent group staff >/dev/null || groupadd staff
    useradd -m -s /bin/bash -G staff "$user"
    chmod 750 "/home/$user"
    until passwd "$user"; do
        echo "Password was not set, try again."
    done
    chage -d 0 "$user"
    echo "tool.sh: account '$user' created"
}

run() {
    case "$1" in
        disk)    do_disk ;;
        users)   do_users ;;
        check)   do_check "$2" ;;
        newuser) do_newuser "$2" ;;
        -h)      usage ;;
        *)       bad_call "'$1' is not an entry. Use disk, users, check or newuser." ;;
    esac
}

action="${1:-}"
user="${2:-}"
if [[ -z "$action" ]]; then
    printf '1) disk\n2) users\n3) check\n4) newuser\n'
    read -rp "Choice: " choice
    case "$choice" in
        1) action=disk ;;
        2) action=users ;;
        3) action=check ;;
        4) action=newuser ;;
        *) action="$choice" ;;
    esac
    if [[ "$action" == check || "$action" == newuser ]]; then
        read -rp "User name: " user
    fi
fi
run "$action" "$user"
