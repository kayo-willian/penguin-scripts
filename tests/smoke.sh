#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../core/common.sh
source "$root/core/common.sh"

scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cd "$scratch"

expect_status() {
    local expected=$1 actual=0
    shift
    "$@" >"$scratch/stdout" 2>"$scratch/stderr" || actual=$?
    if (( actual != expected )); then
        cat "$scratch/stdout" "$scratch/stderr" >&2
        die 1 "Expected exit $expected from $*, got $actual."
    fi
}

cli=$root/penguin.sh
"$cli" --help | grep 'Usage:'
"$cli" --version | grep -Fx 'Penguin Scripts v1.0.0-rc.1'
"$cli" --list >modules
grep -F 'Ubuntu 26.04' modules
grep -F 'Fedora 45' modules
"$cli" --system | grep 'Architecture:'
printf 'invalid\n0\n' | "$cli" >menu 2>prompt
grep -F '7) Diagnostics' menu
grep -F 'Invalid option' prompt
"$cli" </dev/null >/dev/null 2>prompt

expect_status 2 "$cli" --unknown
expect_status 2 "$cli" --run
expect_status 2 "$cli" --run '../ubuntu'
expect_status 2 "$cli" --list extra
expect_status 2 "$cli" ''
for module in ubuntu fedora; do
    expect_status 2 bash "$root/docs/$module.sh" extra
    expect_status 2 bash "$root/scripts/post-install/$module.sh" extra
done

# shellcheck disable=SC2016
expect_status 4 bash -c 'source "$1"; require_commands penguin_nonexistent_dependency' bash "$PENGUIN_CORE/common.sh"
grep -F 'penguin_nonexistent_dependency' stderr
# shellcheck disable=SC2016
expect_status 3 bash -c 'source "$1"; DISTRO_ID=unknown; select_package_manager' bash "$PENGUIN_CORE/common.sh"

for distro in debian ubuntu fedora; do
    printf 'ID=%s\nVERSION_ID=123\nVARIANT_ID=test\nPRETTY_NAME="Test Linux"\n' "$distro" >release
    detect_distro release
    [[ $DISTRO_ID == "$distro" && $DISTRO_VERSION == 123 && $DISTRO_VARIANT == test ]]
    [[ $DISTRO_NAME == 'Test Linux' && $ARCHITECTURE == "$(uname -m)" ]]
done
detect_distro ./missing-release
[[ $DISTRO_ID == unknown && $DISTRO_VERSION == unknown ]]

# Exercise both package backends with a shell function in place of sudo.
sudo() { printf '%s\n' "$*"; }
require_commands() { :; }
DISTRO_ID=ubuntu
select_package_manager
[[ $(update_package_index) == 'apt-get update' ]]
[[ $(upgrade_packages) == 'apt-get upgrade --no-remove -o APT::Get::Assume-Yes=false' ]]
[[ $(install_packages sample) == 'apt-get install --no-remove -o APT::Get::Assume-Yes=false sample' ]]
DISTRO_ID=fedora
select_package_manager
[[ $(update_package_index) == 'dnf makecache --refresh' ]]
[[ $(upgrade_packages) == 'dnf upgrade --refresh --setopt=assumeyes=False' ]]
[[ $(install_packages sample) == 'dnf install --setopt=assumeyes=False sample' ]]

if printf 'n\n' | confirm 'Test confirmation?'; then
    die 1 'Declining confirmation was accepted.'
fi
if confirm 'Test confirmation?' </dev/null; then
    die 1 'Closing input was accepted as confirmation.'
fi
printf 'Y\n' | confirm 'Test confirmation?'

mkdir 'backup destination'
printf 'original\n' >'file with spaces'
first=$(backup_file 'file with spaces' 'backup destination')
printf 'changed\n' >'file with spaces'
second=$(backup_file 'file with spaces' 'backup destination')
[[ $first != "$second" && $(cat "$first") == original ]]
cmp 'file with spaces' "$second"
if backup_file missing 'backup destination'; then
    die 1 'A missing backup source was accepted.'
fi
ln -s 'file with spaces' symlink
if backup_file symlink 'backup destination'; then
    die 1 'A symbolic link was accepted as a backup source.'
fi
printf 'Smoke tests passed.\n'
