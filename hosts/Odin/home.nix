{
  imports = [
    ./home-manager/applications.nix
    ./home-manager/desktop-environment.nix
    ./home-manager/development-tools.nix
    ./home-manager/editors.nix
    ./home-manager/shell-and-command-line.nix
    ./home-manager/terminal-emulators.nix
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  programs.ghostty.settings = {
    font-size = 14;
    theme = "Catppuccin Macchiato";
    background-opacity = 0.92;
    # Command+数字 でタブを切り替える (macOS の Ghostty と同じ)。Linux 既定の Option+数字 は
    # Hyprland のワークスペース切り替え (config/hypr/aerogrid/keybinds.conf) に取られて届かない。
    keybind = (map (n: "super+${toString n}=goto_tab:${toString n}") (builtins.genList (i: i + 1) 8)) ++ [
      "super+9=last_tab"
    ];
  };
}
