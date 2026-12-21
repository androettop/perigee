#!/usr/bin/env bash
# Runs INSIDE the live ISO. Erases /dev/vda, the virtual disk.
set -euo pipefail
HOST=$1 USR=$2 TZ_=$3 PUB=$4
DISK=/dev/vda
systemd-detect-virt -q --vm || { echo "This is not a VM, stopping." >&2; exit 1; }

until systemctl is-active -q pacman-init.service; do sleep 1; done
timedatectl set-ntp true

wipefs -aq $DISK
printf 'label: gpt\nsize=1M,type=21686148-6449-6E6F-744E-656564454649\ntype=L\n' | sfdisk -q $DISK
udevadm settle
mkfs.ext4 -qF ${DISK}2
mount ${DISK}2 /mnt

pkgs=(base linux grub sudo networkmanager openssh rsync git base-devel neovim man-db
      qemu-guest-agent mesa vulkan-virtio noto-fonts)
pacstrap -K /mnt "${pkgs[@]}"
genfstab -U /mnt >> /mnt/etc/fstab

install -Dm644 "$PUB" /mnt/root/key.pub
arch-chroot /mnt bash -euo pipefail -s "$HOST" "$USR" "$TZ_" <<'C'
HOST=$1 USR=$2
ln -sf "/usr/share/zoneinfo/$3" /etc/localtime
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen; locale-gen
echo LANG=en_US.UTF-8 > /etc/locale.conf
echo KEYMAP=us-acentos > /etc/vconsole.conf
echo "$HOST" > /etc/hostname

useradd -m -G wheel,video,input "$USR"
echo "$USR:arch" | chpasswd
echo '%wheel ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/wheel; chmod 440 /etc/sudoers.d/wheel
install -d -m700 -o "$USR" -g "$USR" "/home/$USR/.ssh"
install -m600 -o "$USR" -g "$USR" /root/key.pub "/home/$USR/.ssh/authorized_keys"; rm /root/key.pub
printf 'PasswordAuthentication no\nPermitRootLogin no\n' > /etc/ssh/sshd_config.d/10-vm.conf

# Log in on tty1 and start Hyprland, once it is installed
install -d /etc/systemd/system/getty@tty1.service.d
cat > /etc/systemd/system/getty@tty1.service.d/autologin.conf <<A
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty --autologin $USR --noclear %I \$TERM
A
cat >> "/home/$USR/.bash_profile" <<'B'

if [ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" = 1 ] && command -v start-hyprland >/dev/null; then
  exec start-hyprland
fi
B
chown "$USR:$USR" "/home/$USR/.bash_profile"

systemctl enable NetworkManager sshd systemd-timesyncd fstrim.timer
sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=1/' /etc/default/grub
grub-install --target=i386-pc /dev/vda
grub-mkconfig -o /boot/grub/grub.cfg
C
sync; umount -R /mnt
echo "Done."
