# root 権限の無い共用サーバー向けの軽量構成 (scripts/setup-linux-portable.sh 用)。
#
# ユーザー名やホームディレクトリは、このファイルではなく host.nix に書く。
# nix-portable に必須の設定は modules/Home/portable.nix から自動で入る。
{
  imports = [
    ./home-manager/development-tools.nix
    ./home-manager/shell-and-command-line.nix
  ];

  home.sessionVariables = {
    EDITOR = "vim";
    VISUAL = "vim";
  };
}
