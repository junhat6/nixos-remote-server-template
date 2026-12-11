#!/bin/sh
# For a machine installed with the GRAPHICAL installer only (already booted from the internal disk).
# From the live USB use:  sudo sh install.sh
set -eu
C=/etc/nixos/configuration.nix
M="$(cd "$(dirname "$0")" && pwd)/bootstrap.nix"
if grep -q "nixos" /etc/passwd && [ "$(id -un)" = nixos ]; then
  echo "This is the live USB. Run this instead:  sudo sh install.sh"; exit 1
fi
grep -qE '^[[:space:]]*"(ssh|ecdsa)-' "$(dirname "$M")/settings.nix" || { echo "Put your ssh public key in settings.nix first."; exit 1; }
if ! grep -q "$M" "$C"; then
  sudo cp "$C" "$C.before-bootstrap"
  sudo sed -i "s|\./hardware-configuration\.nix|./hardware-configuration.nix $M|" "$C"
fi
grep -q "$M" "$C" || { echo "Could not edit $C. Add $M to its imports by hand."; exit 1; }
sudo nixos-rebuild switch
echo
echo "Next: log in to Tailscale (open the URL that is printed)."
sudo tailscale up
echo "Done. Continue from your laptop over ssh."
