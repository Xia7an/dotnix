# nix-portable で動かすホスト (host.nix の portable = true) に必須の設定。
# lib/mk-configurations.nix が自動で読み込むため、home.nix を書き換えても失われない。
{ config, pkgs, ... }:
{
  targets.genericLinux = {
    enable = true;
    gpu.enable = false;
  };

  # nix-portable の中で nix / home-manager コマンドを使うため。
  home.packages = [ pkgs.nix ];

  # /nix/store は nix-portable の中からしか見えない。~/.bashrc などをリンクにすると、
  # サーバーの Bash が設定を読めず、fish にも切り替わらなくなる。
  assertions = [
    {
      assertion = !config.programs.bash.enable;
      message = ''
        portable = true のホストでは programs.bash を有効にできません。
        ~/.bashrc は scripts/setup-linux-portable.sh が管理するので、bash.nix の import を外してください。
      '';
    }
  ];
}
