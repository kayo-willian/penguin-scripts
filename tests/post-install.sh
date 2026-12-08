#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

# Redirect only the copy's default release file. Never change the host's identity.
cp -R -- "$root/core" "$root/scripts" "$root/docs" "$root/penguin.sh" "$scratch/"
sed -i 's@\${1:-/etc/os-release}@${1:-$PENGUIN_TEST_RELEASE}@' "$scratch/core/distro.sh"
export PENGUIN_TEST_RELEASE=$scratch/release
export PENGUIN_TEST_TRACE=$scratch/trace
mkdir "$scratch/bin"
export PATH="$scratch/bin:$PATH"

for tool in apt-get dnf curl flatpak; do
    cat >"$scratch/bin/$tool" <<'MOCK'
#!/usr/bin/env bash
printf 'Unexpected real-command path: %s\n' "$0" >>"$PENGUIN_TEST_TRACE"
exit 91
MOCK
done
cat >"$scratch/bin/sudo" <<'MOCK'
#!/usr/bin/env bash
printf 'sudo %s\n' "$*" >>"$PENGUIN_TEST_TRACE"
case $1 in
    -v|apt-get|dnf) exit 0 ;;
    *) exit 92 ;;
esac
MOCK
cat >"$scratch/bin/uname" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "${PENGUIN_TEST_ARCH:-x86_64}"
MOCK
chmod +x "$scratch/bin/"*
cli=$scratch/penguin.sh

fixture() {
    printf 'ID=%s\nVERSION_ID=%s\n' "$1" "$2" >"$PENGUIN_TEST_RELEASE"
}

expect_status() {
    local expected=$1 actual=0
    shift
    "$@" >"$scratch/out" 2>"$scratch/err" || actual=$?
    if (( actual != expected )); then
        cat "$scratch/out" "$scratch/err" >&2
        printf 'Expected exit %s, got %s from %s\n' "$expected" "$actual" "$*" >&2
        exit 1
    fi
}

for target in 'debian 13' 'ubuntu 26.04' 'fedora 45'; do
    read -r distro version <<< "$target"
    fixture "$distro" "$version"
    "$cli" --run auto --profile server --dry-run >"$scratch/out"
    grep -Fx "Target: $target (x86_64)" "$scratch/out"
    grep -Fx 'Categories: essential administration networking' "$scratch/out"
    if grep -Eq 'firefox|wireshark |libreoffice|Flatpak' "$scratch/out"; then
        printf 'Graphical packages appeared in the server plan.\n' >&2
        exit 1
    fi
    "$cli" --run "$distro" --profile desktop --dry-run >"$scratch/out"
    grep -E '^System packages: .*firefox' "$scratch/out" >/dev/null
    printf 'custom\nflatpak networking\n' | "$cli" --run auto --dry-run >"$scratch/out"
    grep -Fx 'Categories: networking flatpak' "$scratch/out"
    grep -F 'User Flathub applications:' "$scratch/out"
done

# VERSION_ID is local to detect_distro. Exercise the exact Fedora repository
# URL builder used for writes, via the real entry point without a privileged call.
"$cli" --run fedora --category multimedia --repo rpmfusion --dry-run >"$scratch/out"
grep -Fx 'RPM Fusion release: https://download1.rpmfusion.org/free/fedora/releases/45/Everything/x86_64/os' "$scratch/out"
grep -F 'gstreamer1-plugins-bad-freeworld' "$scratch/out"
bash "$scratch/docs/fedora.sh" --category essential --dry-run | grep -Fx 'Categories: essential'

expect_status 2 "$cli" --run auto --profile wrong
expect_status 2 "$cli" --run auto --category
# shellcheck disable=SC2016
expect_status 2 "$cli" --run auto --category 'bad]$(false)'
expect_status 2 "$cli" --run auto --repo unknown --profile server
expect_status 2 "$cli" --run auto --profile server --repo vscode
expect_status 2 "$cli" --run auto --profile desktop --category security
expect_status 3 "$cli" --run ubuntu --profile desktop --dry-run
expect_status 3 env PENGUIN_TEST_ARCH=aarch64 "$cli" --run auto --profile desktop --dry-run
fixture fedora 44
expect_status 3 "$cli" --run auto --profile desktop --dry-run
fixture unsupported 1
expect_status 3 "$cli" --run auto --profile desktop --dry-run
[[ ! -e $PENGUIN_TEST_TRACE ]]

fixture fedora 45
if (( EUID != 0 )); then
    printf 'n\n' | "$cli" --run auto --profile server >"$scratch/out"
    printf 'y\nn\n' | "$cli" --run auto --category virtualization --repo rpmfusion >"$scratch/out"
    printf 'y\nn\n' | "$cli" --run auto --profile server --upgrade >"$scratch/out"
    [[ ! -e $PENGUIN_TEST_TRACE ]]

    printf 'y\n' | "$cli" --run auto --profile server >"$scratch/out"
    grep -Fx 'sudo dnf makecache --refresh' "$PENGUIN_TEST_TRACE"
    grep -F 'sudo dnf install --setopt=assumeyes=False --setopt=install_weak_deps=False' "$PENGUIN_TEST_TRACE"
    fixture debian 13
    printf 'y\n' | "$cli" --run auto --profile server >"$scratch/out"
    grep -Fx 'sudo apt-get update' "$PENGUIN_TEST_TRACE"
    grep -F 'sudo apt-get install --no-remove -o APT::Get::Assume-Yes=false --no-install-recommends' "$PENGUIN_TEST_TRACE"
    if grep -Fq 'Unexpected real-command path' "$PENGUIN_TEST_TRACE"; then exit 1; fi
else
    printf 'Skipped install and confirmation tests because the test user is root.\n'
fi
# Exercise Flatpak config backup before adding a remote, without invoking Flatpak.
script_dir=$scratch/scripts/post-install
# shellcheck source=../scripts/post-install/post-install.sh
source "$script_dir/post-install.sh"
export XDG_DATA_HOME=$scratch/data XDG_STATE_HOME=$scratch/state
mkdir -p "$XDG_DATA_HOME/flatpak/repo"
printf 'existing Flatpak configuration\n' >"$XDG_DATA_HOME/flatpak/repo/config"
flatpak() {
    case $1 in
        list) printf '%s\n' com.example.Installed ;;
        remotes) return 0 ;;
        remote-add)
            find "$XDG_STATE_HOME" -type f -name config -exec                 cmp "$XDG_DATA_HOME/flatpak/repo/config" '{}' \;
            printf '%s\n' "$*" >>"$PENGUIN_TEST_TRACE"
            ;;
        install) printf '%s\n' "$*" >>"$PENGUIN_TEST_TRACE" ;;
        *) return 1 ;;
    esac
}
install_user_flatpaks com.example.Installed com.example.New
grep -Fx 'remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo' "$PENGUIN_TEST_TRACE"
grep -Fx 'install --user flathub com.example.New' "$PENGUIN_TEST_TRACE"
backup=$(find "$XDG_STATE_HOME" -type f -name config)
cmp "$XDG_DATA_HOME/flatpak/repo/config" "$backup"

printf 'Post-installation tests passed.\n'
