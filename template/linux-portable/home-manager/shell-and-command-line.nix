{ lib, pkgs, ... }:
{
  imports = [
    ../../../modules/Home/shell/fish.nix
    ../../../modules/Home/shell/starship.nix
    ../../../modules/Home/shell/tmux.nix
    ../../../modules/Home/shell/zellij.nix
  ];

  # modules/Home/shell/utils.nix は wireshark などを含み重いので、必要なものだけ入れる。
  home.packages = with pkgs; [
    bat
    bottom
    curl
    eza
    fd
    jq
    ripgrep
    unzip
    vim
    wget
    yazi-unwrapped # 通常の yazi はプレビュー用に ffmpeg などを引き込む
    zip
    zoxide
  ];

  # 共通設定のステータスバーは毎秒 ifconfig.me に問い合わせるため、共用サーバーでは使わない。
  programs.tmux.extraConfig = lib.mkAfter ''
    set -g status-interval 15
    set -g status-right '#{prefix_highlight} #H '
  '';
}
