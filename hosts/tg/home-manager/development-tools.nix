{ lib, ... }:
{
  imports = [
    ../../../modules/Home/development/direnv.nix
    ../../../modules/Home/shell/git.nix
    ../../../modules/Home/shell/lazigit.nix
  ];

  # この構成には neovim を入れていない。
  programs.gh.settings.editor = lib.mkForce "vim";
}
