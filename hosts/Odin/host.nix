{ inputs, ... }:
{
  kind = "nixos";
  system = "x86_64-linux";
  username = "inoyu";
  systemModule = ./system.nix;
  homeModule = ./home.nix;
  homeDirectory = "/home/inoyu";
  homeStateVersion = "25.11";
  # services.xremap (modules/NixOS/desktop/xremap-mac.nix) のモジュール
  extraSystemModules = [ inputs.xremap-flake.nixosModules.default ];
}
