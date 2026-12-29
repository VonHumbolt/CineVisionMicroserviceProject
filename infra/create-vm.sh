#!/usr/bin/env bash
# Creates the VM that plays the role of our cloud server.
# Run as a user in the "libvirt" group. No sudo needed.
set -euo pipefail

export LIBVIRT_DEFAULT_URI=qemu:///system
NAME=cinevision-k3s
IP=192.168.122.50
MAC=52:54:00:c1:4e:50
CPUS=4
RAM_MB=6144
DISK=50G
KEY="$HOME/.ssh/cinevision_vm"
CACHE="$HOME/.cache/cinevision"
IMAGE=ubuntu-24.04-server-cloudimg-amd64.img
URL=https://cloud-images.ubuntu.com/releases/24.04/release
HERE="$(cd "$(dirname "$0")" && pwd)"

if virsh dominfo "$NAME" >/dev/null 2>&1; then
  echo "VM $NAME already exists, nothing to do."
  exit 0
fi

echo "1. Download the Ubuntu image and verify its checksum"
mkdir -p "$CACHE"
cd "$CACHE"
curl -fsSL -o SHA256SUMS "$URL/SHA256SUMS"
[ -f "$IMAGE" ] || curl -fL -o "$IMAGE" "$URL/$IMAGE"
grep "[ *]$IMAGE\$" SHA256SUMS | sha256sum -c -

echo "2. Create an SSH key used only for this VM"
[ -f "$KEY" ] || ssh-keygen -q -t ed25519 -N "" -C cinevision-vm -f "$KEY"

echo "3. Reserve the fixed IP $IP"
if ! virsh net-dumpxml default | grep -q "$MAC"; then
  virsh net-update default add ip-dhcp-host \
    "<host mac='$MAC' name='$NAME' ip='$IP'/>" --live --config
fi

echo "4. Copy the image into libvirt's storage and grow the disk"
virsh vol-create-as default "$NAME.qcow2" "$(stat -c %s "$IMAGE")" --format qcow2
virsh vol-upload --pool default "$NAME.qcow2" "$IMAGE"
virsh vol-resize --pool default "$NAME.qcow2" "$DISK"

echo "5. Create and start the VM"
USER_DATA="$(mktemp)"
trap 'rm -f "$USER_DATA"' EXIT
sed "s|__SSH_PUBLIC_KEY__|$(cat "$KEY.pub")|" "$HERE/user-data.template" > "$USER_DATA"
virt-install --name "$NAME" --osinfo ubuntu24.04 \
  --vcpus "$CPUS" --memory "$RAM_MB" --import \
  --disk "vol=default/$NAME.qcow2,bus=virtio" \
  --network "network=default,model=virtio,mac=$MAC" \
  --cloud-init "user-data=$USER_DATA" \
  --graphics none --noautoconsole

echo "Done. Connect with: ssh -i $KEY devops@$IP"
