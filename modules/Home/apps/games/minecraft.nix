# Minecraft (Prism Launcher)
# nixpkgs の prismlauncher は cache.nixos.org にビルド済みがあるので手元ビルドは不要。
# Java ランタイムはパッケージ側でラップ済み (jdk8/17/21 など) なので別途導入しなくてよい。
{ pkgs, ... }:
{
  home.packages = [ pkgs.prismlauncher ];
}
