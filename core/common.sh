#!/usr/bin/env bash

PENGUIN_CORE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source-path=SCRIPTDIR
source "$PENGUIN_CORE/logging.sh"
# shellcheck source-path=SCRIPTDIR
source "$PENGUIN_CORE/validation.sh"
# shellcheck source-path=SCRIPTDIR
source "$PENGUIN_CORE/distro.sh"
# shellcheck source-path=SCRIPTDIR
source "$PENGUIN_CORE/packages.sh"
# shellcheck source-path=SCRIPTDIR
source "$PENGUIN_CORE/backup.sh"

begin_install() {
    select_package_manager
    if ! confirm "Apply Penguin Scripts ($1) to this computer?"; then
        log INFO 'Installation canceled.'
        exit 0
    fi
    sudo -v
}
