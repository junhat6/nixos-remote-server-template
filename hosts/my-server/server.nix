# 開発サーバーとして足す物（開発の道具、docker、画面共有、毎朝の再起動、1Password）。
{ pkgs, lib, ... }:
let
  s = import ./settings.nix;
in
{
  environment.systemPackages = with pkgs; [
    python3 uv nodejs
    git gh ghq curl wget unzip zip file tree usbutils pciutils
    ripgrep fd jq bat eza delta lazygit fzf zoxide atuin
    gcc gnumake pkg-config sqlite openssl
    tmux vim btop
    go rustup bun pnpm
    freerdp
    # 画面がロックされていても RDP でつなげるようにする GNOME 拡張（有効にするのは dconf で）。
    gnomeExtensions.allow-locked-remote-desktop
  ];

  # 配布のバイナリ（uv の Python、公式の Node、Playwright など）が動くように。
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib zlib openssl curl glib libGL
    nss nspr atk cups dbus expat libdrm libxkbcommon mesa pango cairo alsa-lib
    xorg.libX11 xorg.libXcomposite xorg.libXdamage xorg.libXext xorg.libXfixes xorg.libXrandr xorg.libxcb
    at-spi2-atk gtk3 udev libgbm
  ];

  virtualisation.docker.enable = true;
  users.users.${s.user}.extraGroups = [ "docker" ];

  programs.zsh.enable = true;

  # 1Password（アプリと op CLI）
  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ s.user ];
  };

  # 画面共有（GNOME リモートデスクトップ、RDP）。Tailscale 側は bootstrap.nix で通してある。
  services.gnome.gnome-remote-desktop.enable = true;

  # 毎朝 4:00 に再起動
  systemd.timers.daily-reboot = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 04:00:00 Asia/Tokyo";
      AccuracySec = "1s";
    };
  };
  systemd.services.daily-reboot = {
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.systemd}/bin/systemctl reboot";
    };
  };

  # uv の Python など配布のバイナリは証明書の場所を知らないので教える。
  environment.variables.SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";

  # ~/.local/bin に置いた道具を名前だけで呼べるように。
  environment.localBinInPath = true;
}
