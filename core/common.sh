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
