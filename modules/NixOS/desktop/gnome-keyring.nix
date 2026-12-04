# GNOME Keyring (Secret Service / パスワード・鍵の保管)。
# ログイン時のパスワードでキーリングを自動解錠する (GDM の PAM が login の設定を見て pam_gnome_keyring を差し込む)。
{ pkgs, ... }:
{
  services.gnome.gnome-keyring.enable = true;

  # キーリングの中身を GUI で確認・編集する。
  programs.seahorse.enable = true;

  # Flatpak などがポータル経由でシークレットを使えるようにする。
  # Hyprland の既定 (hyprland;gtk) では Secret ポータルが割り当たらないため明示する。
  xdg.portal.config.hyprland."org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];

  environment.systemPackages = [ pkgs.libsecret ]; # secret-tool
}
