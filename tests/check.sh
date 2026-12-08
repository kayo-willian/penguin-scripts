#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"
for tool in shellcheck bats; do
    command -v "$tool" >/dev/null || { printf 'Required test command: %s\n' "$tool" >&2; exit 1; }
done
find core scripts docs tests .github -type f -name '*.sh' -print0 | xargs -0 -r -n1 bash -n
bash -n penguin.sh
find core scripts docs tests .github -type f \( -name '*.sh' -o -name '*.bats' \) -print0 |
    xargs -0 -r shellcheck -x -P SCRIPTDIR penguin.sh
bash tests/smoke.sh
if (( EUID == 0 )) && command -v runuser >/dev/null; then
    runuser -u nobody -- bash tests/post-install.sh
else
    bash tests/post-install.sh
fi
bats tests/operations.bats
bash tests/standalone.sh
