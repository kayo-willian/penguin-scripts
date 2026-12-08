#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
case ${1:-} in
    debian)
        base=https://cloud.debian.org/images/cloud/trixie/latest
        image=debian-13-genericcloud-amd64.qcow2
        checksum=SHA512SUMS
        hash=sha512sum ;;
    ubuntu)
        base=https://cloud-images.ubuntu.com/resolute/current
        image=resolute-server-cloudimg-amd64.img
        checksum=SHA256SUMS
        hash=sha256sum ;;
    fedora)
        base=https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Cloud/x86_64/images
        image=Fedora-Cloud-Base-Generic-45-1.4.x86_64.qcow2
        checksum=Fedora-Cloud-45-1.4-x86_64-CHECKSUM
        hash=sha256sum ;;
    *) printf 'Choose debian, ubuntu or fedora.\n' >&2; exit 2 ;;
esac

distro=$1
profile=${2:-smoke}
case $profile in
    smoke|server|desktop) ;;
    *) printf 'Choose smoke, server or desktop.\n' >&2; exit 2 ;;
esac
workspace=$(mktemp -d)
qemu_pid=''
cleanup() {
    local status=$?
    if [[ -n $qemu_pid ]]; then
        kill "$qemu_pid" 2>/dev/null || true
        wait "$qemu_pid" 2>/dev/null || true
    fi
    if (( status != 0 )); then tail -100 "$workspace/console.log" 2>/dev/null || true; fi
    rm -rf -- "$workspace"
}
trap cleanup EXIT
cd "$workspace"
curl -fLsS --connect-timeout 15 --retry 2 --retry-max-time 360 --max-time 300 "$base/$image" -o "$image"
curl -fLsS --retry 3 --max-time 60 "$base/$checksum" -o checksum
"$hash" --ignore-missing -c checksum
qemu-img create -f qcow2 -F qcow2 -b "$workspace/$image" guest.qcow2 12G

ssh-keygen -q -t ed25519 -N '' -f key
cat > user-data <<CLOUD
#cloud-config
users:
  - name: penguin
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys:
      - $(cat key.pub)
ssh_pwauth: false
CLOUD
printf 'instance-id: penguin-ci\nlocal-hostname: penguin-ci\n' >meta-data
cat >network-config <<'NETWORK'
version: 2
ethernets:
  test-nic:
    match:
      macaddress: '52:54:00:12:34:56'
    dhcp4: true
NETWORK
cloud-localds --network-config=network-config seed.img user-data meta-data
acceleration=tcg cpu=max
if [[ -r /dev/kvm && -w /dev/kvm ]]; then
    acceleration=kvm cpu=host
fi
port=22282
qemu-system-x86_64 -accel "$acceleration" -cpu "$cpu" -m 3072 -smp 2 -display none \
    -serial file:console.log -drive file=guest.qcow2,if=virtio,format=qcow2 \
    -drive file=seed.img,if=virtio,format=raw \
    -nic "user,model=virtio-net-pci,mac=52:54:00:12:34:56,hostfwd=tcp:127.0.0.1:$port-:22" &
qemu_pid=$!
ssh_args=(-i key -o BatchMode=yes -o StrictHostKeyChecking=accept-new
    -o "UserKnownHostsFile=$workspace/known_hosts" -o ConnectTimeout=4)
guest=penguin@127.0.0.1
ready=0
for (( attempt=1; attempt<=90; attempt++ )); do
    kill -0 "$qemu_pid" || exit 1
    if timeout 8s ssh "${ssh_args[@]}" -p "$port" "$guest" true 2>/dev/null; then ready=1; break; fi
    sleep 5
done
(( ready )) || { printf 'SSH did not become ready in the guest.\n' >&2; exit 1; }

ssh "${ssh_args[@]}" -p "$port" "$guest" 'timeout 300 cloud-init status --wait'
tar -C "$root" -cf - penguin.sh scripts core tests/service-guest.sh |
    ssh "${ssh_args[@]}" -p "$port" "$guest" 'mkdir penguin && tar -C penguin -xf -'
ssh "${ssh_args[@]}" -p "$port" "$guest" "cd penguin && PENGUIN_DISPOSABLE_VM=1 bash tests/service-guest.sh $distro $profile"
