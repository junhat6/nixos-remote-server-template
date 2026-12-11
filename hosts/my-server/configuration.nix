# The whole machine. install.sh writes this to /etc/nixos (with bootstrap.nix, server.nix, settings.nix).
{ config, pkgs, lib, options, ... }:
let
  s = import ./settings.nix;
  # GNOME / GDM moved from services.xserver.* to services.* in newer channels.
  newGnomeNames = (options.services ? desktopManager) && (options.services.desktopManager ? gnome);
in
{
  imports = [ ./hardware-configuration.nix ./bootstrap.nix ./server.nix ];

  config = lib.mkMerge [
    {
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      networking.hostName = s.hostName;
      # Wi-Fi is saved system-wide, so it reconnects after a reboot without anyone logging in.
      networking.networkmanager.enable = true;
      networking.networkmanager.insertNameservers = [ "8.8.8.8" "1.1.1.1" ];

      time.timeZone = "Asia/Tokyo";
      i18n.defaultLocale = "ja_JP.UTF-8";
      console.keyMap = "jp106";

      services.xserver.enable = true;
      services.xserver.xkb.layout = "jp";

      users.users.${s.user} = {
        isNormalUser = true;
        description = s.user;
      };

      nixpkgs.config.allowUnfree = true;
      programs.firefox.enable = true;
      fonts.packages = [ pkgs.noto-fonts-cjk-sans ];

      system.stateVersion = "@STATE_VERSION@";
    }
    (lib.optionalAttrs newGnomeNames {
      services.displayManager.gdm.enable = true;
      services.desktopManager.gnome.enable = true;
    })
    (lib.optionalAttrs (!newGnomeNames) {
      services.xserver.displayManager.gdm.enable = true;
      services.xserver.desktopManager.gnome.enable = true;
    })
  ];
}
