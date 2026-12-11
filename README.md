# nixos-remote-server-template

余っていたノート PC を、NixOS で「ふたを閉じたまま置いておけるリモートの開発サーバー」にする設定の雛形です。手元の Mac で AI エージェントを並べるとメモリと CPU が足りなくなるので、エージェントを走らせる Orca のリモートサーバーとして資源を足すのが主な用途です。画面共有（RDP）は、ssh や Orca でどうにもならないときの緊急の逃げ道として入れています。

- ふたを閉じても止まらず、毎朝 4:00 に自動で再起動して、人が触らずに元に戻る（すぐに手が届かない所に置いたままでも使い続けるため）
- 常駐サービスと画面共有は Tailscale の中からだけ届く。ssh は鍵だけ（22 番は NixOS の既定で LAN にも開く。`bootstrap.nix` の `openFirewall = false;` で Tailscale だけにできる）
- 設定は Git で持ち、入れ直せる

> [!CAUTION]
> ノート PC を 24 時間つなぎっぱなしのサーバーにするなら、まずバッテリーを外してください。充電器につなぎっぱなしで何か月も動かすと、リチウムイオン電池が劣化して膨らみ、発火するおそれがあります。まじで危ないです。内蔵バッテリーの機種は、その機種の保守マニュアルに従って外してください。外すと停電した瞬間に電源が落ちますが、電気が戻って起動さえすれば、この設定は人が触らずに元に戻ります。

手順と、つまずいた所の直し方は記事にまとめています：https://zenn.dev/junhat6/articles/nixos-remote-dev-server

## ファイル

| ファイル | 役目 |
| --- | --- |
| `settings.nix` | 自分の値を書くのはここだけ（ユーザー名、ホスト名、ssh の公開鍵） |
| `install.sh` | 最小 ISO の USB から、内蔵 NVMe を消して NixOS を入れる |
| `bootstrap.sh` | グラフィカルなインストーラーで入れた後に、`bootstrap.nix` だけを足す |
| `bootstrap.nix` | ssh・Tailscale・sudo・ふた閉じ無視・スリープ無効・自動ログイン・linger・nix-ld |
| `hosts/my-server/configuration.nix` | 機械全体（起動、NetworkManager、GNOME、言語） |
| `hosts/my-server/server.nix` | 開発の道具、docker、毎朝の再起動、1Password、画面共有（緊急用） |
| `user/` | ユーザーの systemd unit の例（RDP の資格情報の入れ直し、Tailscale のアドレスだけで待ち受ける常駐サービス） |
| `.github/workflows/eval.yml` | 3 つのチャンネルで `nix-instantiate` の評価が通るかを CI で確かめる |

## 使い方（短く）

```sh
# 最小 ISO の USB で起動し、Wi-Fi につないでから
nix-shell -p git
git clone https://github.com/junhat6/nixos-remote-server-template
cd nixos-remote-server-template
vim settings.nix          # ユーザー名・ホスト名・ssh の公開鍵
sudo sh install.sh
```

flake ではなくチャンネルで運用する前提です。ディスクは消えるので、入れる PC を間違えないでください。

## License

MIT
