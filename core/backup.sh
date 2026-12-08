#!/usr/bin/env bash

# Copy one regular file to a private, uniquely named directory and print its path.
backup_file() {
    local original=$1 destination=$2 backup_dir backup_path
    if [[ ! -f $original || -L $original || ! -d $destination ]]; then
        log ERROR 'Backup needs a regular file and an existing destination directory.'
        return 1
    fi
    backup_dir=$(mktemp -d -- "${destination%/}/penguin-backup.XXXXXXXX") || return
    backup_path=$backup_dir/${original##*/}
    if ! cp -p -- "$original" "$backup_path"; then
        rm -f -- "$backup_path"
        rmdir -- "$backup_dir"
        return 1
    fi
    printf '%s\n' "$backup_path"
}
