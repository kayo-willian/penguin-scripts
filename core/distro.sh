#!/usr/bin/env bash

detect_distro() {
    local release_file=${1:-/etc/os-release}
    local ID= VERSION_ID= VARIANT_ID= PRETTY_NAME=
    if [[ $# == 0 && ! -r $release_file ]]; then
        release_file=/usr/lib/os-release
    fi
    if [[ -r $release_file ]]; then
        # shellcheck disable=SC1090
        source "$release_file" || die 3 "Could not read $release_file."
    fi
    DISTRO_ID=${ID:-unknown}
    DISTRO_VERSION=${VERSION_ID:-unknown}
    DISTRO_VARIANT=${VARIANT_ID:-unknown}
    DISTRO_NAME=${PRETTY_NAME:-$DISTRO_ID}
    ARCHITECTURE=$(uname -m)
}
