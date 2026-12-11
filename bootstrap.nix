# 入れ替え直後の最小構成：ssh（鍵だけ）、Tailscale、ふた閉じ無視、自動ログイン。
# ここを通して ssh と Tailscale がつながったら、残り（server.nix）は ssh 越しに入れる。
{ pkgs, lib, options, ... }:
let
  s = import ./settings.nix;
  # services.logind の設定名はチャンネルで違う。新しい名前（settings）があるかで分ける。
  newLogind = options.services.logind ? settings;
in
{
  # 分岐は imports ではなく config に置く（imports に書くと無限再帰になる）。
  config = lib.mkMerge [
    (lib.optionalAttrs newLogind {
      services.logind.settings.Login = {
        HandleLidSwitch = "ignore";
        HandleLidSwitchExternalPower = "ignore";
        HandleLidSwitchDocked = "ignore";
      };
    })
    (lib.optionalAttrs (!newLogind) {
      services.logind.lidSwitch = "ignore";
      services.logind.lidSwitchExternalPower = "ignore";
      services.logind.lidSwitchDocked = "ignore";
    })
    {
      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
        };
        # 既定では 22 番が LAN にも開く。ssh も Tailscale からだけにするなら次の行を有効に。
        # openFirewall = false;
      };
      services.tailscale.enable = true;
      networking.firewall.trustedInterfaces = [ "tailscale0" ];

      users.users.${s.user} = {
        extraGroups = [ "wheel" "networkmanager" ];
        # ログインしていなくても、ユーザーの常駐サービス（systemd --user）を起動時に動かす。
        linger = true;
        openssh.authorizedKeys.keys = s.sshKeys;
      };
      security.sudo.wheelNeedsPassword = false;

      # ふたを閉じても動かし続ける。スリープもしない。
      systemd.targets.sleep.enable = false;
      systemd.targets.suspend.enable = false;
      systemd.targets.hibernate.enable = false;
      systemd.targets.hybrid-sleep.enable = false;

      # 再起動のあと、人がログインしなくてもデスクトップまで上がる（画面共有のため）。
      services.displayManager.autoLogin = {
        enable = true;
        user = s.user;
      };
      systemd.services."getty@tty1".enable = false;
      systemd.services."autovt@tty1".enable = false;

      programs.nix-ld.enable = true;
      nix.settings.experimental-features = [ "nix-command" "flakes" ];
      nix.settings.trusted-users = [ "root" s.user ];
      environment.systemPackages = with pkgs; [ git gh curl vim tmux rsync ];
    }
  ];
}
