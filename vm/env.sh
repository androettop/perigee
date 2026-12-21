# Shared by the VM scripts
VM=${VM:-arch-hypr}
VM_DIR="$HOME/VMs/$VM"            # disk and SSH key, outside the repo
KEY="$VM_DIR/id_ed25519"
VM_USER=${VM_USER:-$USER}
# The GPU that draws the VM: the first one not on the NVIDIA driver, by path since the numbers change between boots.
if [ -z "${RENDER_NODE:-}" ]; then
  for RENDER_NODE in /dev/dri/by-path/*-render; do
    driver=$(readlink -f "/sys/class/drm/$(basename "$(readlink -f "$RENDER_NODE")")/device/driver")
    [ "${driver##*/}" = nvidia ] || break
  done
fi
export LIBVIRT_DEFAULT_URI=qemu:///system
SSH_OPTS=(-i "$KEY" -o IdentitiesOnly=yes -o StrictHostKeyChecking=no
          -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5)

vm_ip() { virsh domifaddr "$VM" --source lease 2>/dev/null | awk '/ipv4/{sub("/.*","",$4); ip=$4} END{print ip}'; }

wait_ssh() { # wait_ssh <user> [seconds]
  local end=$((SECONDS + ${2:-180})) ip
  while ((SECONDS < end)); do
    ip=$(vm_ip)
    [ -n "$ip" ] && ssh "${SSH_OPTS[@]}" -o BatchMode=yes "$1@$ip" true 2>/dev/null && return 0
    sleep 2
  done
  echo "The VM did not answer over SSH" >&2; return 1
}
