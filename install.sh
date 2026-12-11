#!/bin/sh
# Install NixOS from the live USB onto the internal disk.
#   cd nixos-remote-server-template && sudo sh install.sh
# All output is ASCII on purpose (the text console cannot show Japanese).
set -eu

say() { printf '\n==> %s\n' "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "run with sudo:  sudo sh install.sh"
[ -d /sys/firmware/efi ] || die "this machine did not boot in UEFI mode"
HERE="$(cd "$(dirname "$0")" && pwd)"
[ -f "$HERE/bootstrap.nix" ] && [ -f "$HERE/hosts/my-server/configuration.nix" ] || die "run from the repository folder"
grep -qE '^[[:space:]]*"(ssh|ecdsa)-' "$HERE/settings.nix" || die "put your ssh public key in settings.nix first"
U="$(sed -n 's/^ *user *= *"\([^"]*\)".*/\1/p' "$HERE/settings.nix")"
[ -n "$U" ] || die "could not read user from settings.nix"

# --- find the internal disk (NVMe, not USB) ---
CAND="$(lsblk -dno NAME,TYPE,TRAN | awk '$2=="disk" && $3=="nvme" {print $1}')"
N="$(printf '%s\n' "$CAND" | grep -c . || true)"
if [ "$N" = 1 ]; then
  DISK="/dev/$CAND"
else
  say "Could not pick the disk automatically. Disks:"
  lsblk -do NAME,SIZE,TRAN,MODEL
  printf 'Type the disk name to install to (example: nvme0n1): '
  read -r ANSWER
  DISK="/dev/$ANSWER"
fi
[ -b "$DISK" ] || die "$DISK is not a disk"
[ "$(lsblk -dno TRAN "$DISK")" != usb ] || die "$DISK is a USB device, refusing"
case "$DISK" in *[0-9]) P="${DISK}p" ;; *) P="$DISK" ;; esac

say "This will ERASE EVERYTHING on this disk:"
lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL "$DISK"
printf '\nType yes to erase %s and install NixOS: ' "$DISK"
read -r OK
[ "$OK" = yes ] || die "stopped, nothing was changed"

say "Checking the network"
curl -fsS --max-time 15 -o /dev/null https://cache.nixos.org/nix-cache-info || die "no network (cache.nixos.org unreachable). Fix Wi-Fi/DNS and run again"

say "Partitioning $DISK"
swapoff -a 2>/dev/null || true
umount -R /mnt 2>/dev/null || true
wipefs -a "$DISK" >/dev/null
parted -s "$DISK" -- mklabel gpt \
  mkpart ESP fat32 1MiB 1GiB set 1 esp on \
  mkpart root ext4 1GiB 100%
partprobe "$DISK" 2>/dev/null || true
udevadm settle
sleep 2
mkfs.fat -F 32 -n BOOT "${P}1" >/dev/null
mkfs.ext4 -q -F -L nixos "${P}2"
udevadm settle

say "Mounting"
mount "${P}2" /mnt
mkdir -p /mnt/boot
mount -o umask=077 "${P}1" /mnt/boot

say "Writing the configuration"
nixos-generate-config --root /mnt >/dev/null
SV="$(grep -oE 'stateVersion = "[0-9.]+"' /mnt/etc/nixos/configuration.nix | grep -oE '[0-9]+\.[0-9]+' | head -1 || true)"
[ -n "$SV" ] || SV="$(nixos-version | grep -oE '^[0-9]+\.[0-9]+')"
[ -n "$SV" ] || die "could not read the NixOS version"
mv /mnt/etc/nixos/configuration.nix /mnt/etc/nixos/configuration.nix.generated
sed "s/@STATE_VERSION@/$SV/" "$HERE/hosts/my-server/configuration.nix" > /mnt/etc/nixos/configuration.nix
cp "$HERE/bootstrap.nix" "$HERE/settings.nix" /mnt/etc/nixos/
cp "$HERE/hosts/my-server/server.nix" /mnt/etc/nixos/server.nix

# carry the Wi-Fi settings of this live session over, so Wi-Fi reconnects after reboot
if ls /etc/NetworkManager/system-connections/* >/dev/null 2>&1; then
  mkdir -p /mnt/etc/NetworkManager/system-connections
  cp /etc/NetworkManager/system-connections/* /mnt/etc/NetworkManager/system-connections/
  chmod 600 /mnt/etc/NetworkManager/system-connections/*
  echo "Wi-Fi settings copied."
else
  echo "No saved Wi-Fi settings found; you will pick the Wi-Fi again after reboot."
fi

say "Installing NixOS $SV with GNOME (downloads a lot, about 15-30 minutes)"
nixos-install --no-root-passwd

say "Set the login password for user $U (you will type it twice)"
until nixos-enter --root /mnt -c "passwd $U"; do echo "Try again."; done

cat <<MSG

==================================================================
 DONE. NixOS is installed.

 1. Type:  sudo reboot      and pull out the USB stick when the
    screen goes black.
 2. The desktop opens by itself (auto login as $U).
    If Wi-Fi is not connected: top-right corner -> Wi-Fi -> choose it.
 3. Open "Console" (press the Super/Windows key, type: console) and run:
        sudo tailscale up
    Open the printed URL (Firefox on this PC, or your phone) and log in.
 4. From your laptop:  ssh $U@<this PC's Tailscale IP>
    Nothing else to type here.
==================================================================
MSG
