# root 権限の無い共用サーバー向けの軽量構成 (scripts/setup-linux-portable.sh 用)。
#
# /nix/store は nix-portable の中からしか見えないため、サーバーの bash / zsh が
# 直接読むファイル (~/.bashrc, ~/.profile, ~/.zshrc など) をここで管理してはいけない。
# リンク切れになり、通常のログインシェルが設定を読めなくなる。
{ pkgs, ... }:
{
  targets.genericLinux = {
    enable = true;
    gpu.enable = false;
  };

  imports = [
    ./home-manager/development-tools.nix
    ./home-manager/shell-and-command-line.nix
  ];

  # nix-portable の中で nix / home-manager コマンドを使うため。
  home.packages = [ pkgs.nix ];

  home.sessionVariables = {
    EDITOR = "vim";
    VISUAL = "vim";
  };
}
