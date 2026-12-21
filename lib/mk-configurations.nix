{
  inputs,
  hosts,
}:
let
  inherit (inputs.nixpkgs) lib;

  defaultUsername = "inoyu";
  supportedSystems = lib.unique (map (host: host.system) (lib.attrValues hosts));

  nixpkgsConfig = {
    allowUnfree = true;
  };

  # { <system> = [ overlay ... ]; ... }
  # nixpkgs-unstable も含めた overlay の組み立ては modules/overlays に集約している。
  overlaysFor = import ../modules/overlays {
    inherit inputs;
    config = nixpkgsConfig;
    systems = supportedSystems;
  };

  pkgsFor =
    system:
    import inputs.nixpkgs {
      inherit system;
      overlays = overlaysFor.${system};
      config = nixpkgsConfig;
    };

  nixpkgsModule =
    system:
    { lib, ... }:
    {
      nixpkgs = {
        hostPlatform = lib.mkDefault system;
        overlays = overlaysFor.${system};
        config = nixpkgsConfig;
      };
    };

  specialArgsFor = hostName: {
    inherit inputs hostName;
    username = hosts.${hostName}.username or defaultUsername;
  };

  systemSpecialArgsFor = hostName: specialArgsFor hostName // {
    homeManagerConfig = homeConfigurations."${hostName}Home".config;
  };

  # host.nix で省略された場合は OS の標準の場所を使う。
  homeDirectoryFor =
    host:
    host.homeDirectory or (
      (if lib.hasSuffix "-darwin" host.system then "/Users/" else "/home/")
      + (host.username or defaultUsername)
    );

  # host.nix の項目を home.nix に書いた場合に、正しい置き場所を示すエラーにする。
  misplacedHostOptions =
    map
      (
        name:
        lib.mkRemovedOptionModule [ name ] "`${name}` はホストの情報なので、home.nix ではなく host.nix に書いてください。"
      )
      [
        "kind"
        "system"
        "username"
        "homeModule"
        "homeDirectory"
        "homeStateVersion"
        "portable"
      ];

  nixosHosts = lib.filterAttrs (_: host: host.kind == "nixos") hosts;
  darwinHosts = lib.filterAttrs (_: host: host.kind == "darwin") hosts;

  nixosConfigurations = lib.mapAttrs (
    hostName: host:
    inputs.nixpkgs.lib.nixosSystem {
      specialArgs = systemSpecialArgsFor hostName;
      modules = [ (nixpkgsModule host.system) ] ++ host.extraSystemModules ++ [ host.systemModule ];
    }
  ) nixosHosts;

  darwinConfigurations = lib.mapAttrs (
    hostName: host:
    inputs.darwin.lib.darwinSystem {
      specialArgs = systemSpecialArgsFor hostName;
      modules = [ (nixpkgsModule host.system) ] ++ host.extraSystemModules ++ [ host.systemModule ];
    }
  ) darwinHosts;

  homeConfigurations = lib.mapAttrs' (
    hostName: host:
    lib.nameValuePair "${hostName}Home" (
      inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = pkgsFor host.system;
        extraSpecialArgs = specialArgsFor hostName;
        modules = [
          ../home.nix
          {
            home = {
              username = host.username or defaultUsername;
              homeDirectory = homeDirectoryFor host;
              stateVersion = host.homeStateVersion;
            };
          }
          host.homeModule
        ]
        ++ misplacedHostOptions
        ++ lib.optional (host.portable or false) ../modules/Home/portable.nix;
      }
    )
  ) hosts;
in
{
  inherit
    darwinConfigurations
    homeConfigurations
    nixosConfigurations
    pkgsFor
    supportedSystems
    ;
}
