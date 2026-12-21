{ ... }:
{
  kind = "home";
  system = "__SYSTEM__";
  username = "__USER_NAME__";
  homeModule = ./home.nix;
  portable = true;
  homeDirectory = "__HOME_DIRECTORY__";
  homeStateVersion = "25.11";
}
