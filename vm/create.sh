#!/usr/bin/env bash
# Creates the VM and installs Arch unattended: vm/create.sh /path/to/archlinux.iso
set -euo pipefail
cd "$(dirname "$0")"; . ./env.sh
ISO=$(realpath "${1:?usage: create.sh <iso>}")

if virsh dominfo "$VM" &>/dev/null; then
  echo "The VM $VM already exists; delete it first to start over." >&2; exit 1
fi

mkdir -p "$VM_DIR"
[ -f "$KEY" ] || ssh-keygen -q -t ed25519 -N '' -C "$VM" -f "$KEY"

# The Arch ISO reads this cloud-init seed, which authorizes our key for root.
seed=$(mktemp -d); trap 'rm -rf "$seed"' EXIT
echo "instance-id: $VM-live" > "$seed/meta-data"
cat > "$seed/user-data" <<Y
#cloud-config
disable_root: false
users:
  - name: root
    ssh_authorized_keys:
      - $(cat "$KEY.pub")
Y
xorriso -as genisoimage -quiet -output "$VM_DIR/seed.iso" -volid cidata -joliet -rock \
  "$seed/user-data" "$seed/meta-data"

# BIOS, because internal qcow2 snapshots do not work with UEFI.
# SPICE with OpenGL hands the frames to the viewer on the GPU; egl-headless copies each one and looks choppy.
# It only works with a viewer on this machine, hence no listen address.
virt-install --name "$VM" --osinfo archlinux --memory 6144 --vcpus 6 \
  --cpu host-passthrough \
  --disk "path=$VM_DIR/disk.qcow2,size=40,format=qcow2,bus=virtio,discard=unmap" \
  --disk "path=$ISO,device=cdrom,readonly=on" \
  --disk "path=$VM_DIR/seed.iso,device=cdrom,readonly=on" \
  --boot hd,cdrom --network network=default,model=virtio \
  --graphics "spice,listen=none,gl.enable=yes,gl.rendernode=$RENDER_NODE" \
  --video model.type=virtio,model.acceleration.accel3d=yes \
  --sound ich9 --noautoconsole

./vm view || true

./provision.sh
