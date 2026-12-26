{
  homebrew.casks = [
    "aerospace"
    "audacity"
    "blender" # nixpkgs 版は darwin のキャッシュが無く手元ビルドになるため cask で管理。
    "chatgpt" # GUI 本体のみ。Codex CLI は Home Manager の llm-agents で管理。
    "claude"
    "cloudflare-warp"
    "discord"
    "figma"
    "gdlauncher"
    "hammerspoon"
    "microsoft-excel"
    "microsoft-onenote"
    "microsoft-powerpoint"
    "microsoft-word"
    "moonlight"
    "nextcloud"
    "onedrive"
    "parsec"
    "playcover-community"
    "slack"
    "vlc"
    "zoom"
    "wireshark-app"
    "teddychan/tap/ice-2"
    "kicad"
  ];
}
