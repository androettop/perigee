#!/usr/bin/env bash
# Second half of create.sh: installs Arch once the live ISO is up.
set -euo pipefail
cd "$(dirname "$0")"; . ./env.sh

echo "Waiting for the live ISO..."; wait_ssh root 300
ip=$(vm_ip)
scp "${SSH_OPTS[@]}" install-arch.sh "$KEY.pub" "root@$ip:/root/"
ssh "${SSH_OPTS[@]}" "root@$ip" \
  "bash /root/install-arch.sh '$VM' '$VM_USER' '$(timedatectl show -p Timezone --value)' /root/$(basename "$KEY").pub"

# Power off, eject the CDs and save the clean state.
ssh "${SSH_OPTS[@]}" "root@$ip" poweroff || true
until [ "$(virsh domstate "$VM" | head -1)" = "shut off" ]; do sleep 1; done
for d in $(virsh domblklist "$VM" --details | awk '$2=="cdrom"{print $3}'); do
  virsh detach-disk "$VM" "$d" --config >/dev/null
done
virsh snapshot-create-as "$VM" clean "Fresh Arch"
virsh start "$VM"; wait_ssh "$VM_USER"
echo "Ready: vm/vm ssh"
