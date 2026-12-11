#!/bin/sh
# ~/.local/bin/grd-cred.sh
# 自動ログイン後は login キーリングが閉じたままで、GNOME リモートデスクトップが RDP の資格情報を読めない。
# TPM で封じた資格情報を、メモリ上の session キーリングへ入れ直す。
S=/org/freedesktop/secrets
alias_to() { gdbus call --session --dest org.freedesktop.secrets --object-path $S --method org.freedesktop.Secret.Service.SetAlias default $S/collection/$1 >/dev/null; }
P=$(cat "$CREDENTIALS_DIRECTORY/rdp") || exit 1
[ ${#P} -ge 12 ] || exit 1
alias_to session || exit 1
timeout 30 grdctl rdp set-credentials "$(id -un)" "$P"; rc=$?
alias_to login
exit $rc
