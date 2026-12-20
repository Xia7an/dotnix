{
  pkgs,
  lib,
  config,
  ...
}:
let
  # VSCode のユーザーデータディレクトリ。darwin だけ ~/.config ではない。
  vscodeUserDir =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "${config.home.homeDirectory}/Library/Application Support/Code/User"
    else
      "${config.xdg.configHome}/Code/User";

  # modules/Home/development/tex.nix と同じ派生物 (nix store 上は同一実体)。
  # texlive.combined.scheme-full は非推奨かつ cache.nixos.org に無いため texliveFull を使う。
  texliveFull = pkgs.texliveFull;

  userSettings = {
    "locale" = "ja";
    "editor.fontFamily" = "'HackGen Console NF'";
    "editor.fontSize" = 13;
    "editor.acceptSuggestionOnCommitCharacter" = false;
    "editor.inlineSuggest.enabled" = false;
    # keyCode だと Linux の Chromium は物理位置 (US 配列) で判定するため、JIS で
    # Ctrl+Shift+@ が ctrl+shift+[ になり ctrl+shift+` のバインドが効かない。
    # settings.json は上書きマージなので、既存の keyCode を消すため code を明示する。
    "keyboard.dispatch" = "code";
    "chat.tools.global.autoApprove" = true;

    # VSCode 本体は Nix で更新するので自己更新は止める
    "update.mode" = "none";

    # 拡張機能は Settings Sync 管理。Nix での更新が無くなるため VSCode に更新させる。
    # 既存の settings.json にはマージで上書きするため、明示的に true を書く。
    "extensions.autoCheckUpdates" = true;
    "extensions.autoUpdate" = true;

    # latex-workshop: VSCode.app を Dock/Spotlight から GUI 起動すると
    # fish の home.sessionPath を継承せず PATH に nix store が乗らないため、
    # latexmk はコマンド名ではなく nix store の絶対パスで直接指定する。
    "latex-workshop.latex.tools" = [
      {
        "name" = "latexmk";
        "command" = "${texliveFull}/bin/latexmk";
        "args" = [
          "-pdf"
          "-interaction=nonstopmode"
          "-synctex=1"
          "-outdir=%OUTDIR%"
          "%DOC%"
        ];
      }
    ];
    "latex-workshop.latex.recipes" = [
      {
        "name" = "latexmk";
        "tools" = [ "latexmk" ];
      }
    ];
    "latex-workshop.view.pdf.viewer" = "tab";
  };

  settingsJson = (pkgs.formats.json { }).generate "vscode-user-settings.json" (
    userSettings
    // {
      # 設定の同期を有効にしても Nix 管理のキー (nix store のパスを含む) は同期させない
      "settingsSync.ignoredSettings" = builtins.attrNames userSettings;
    }
  );

  vscodeWrapped = pkgs.unstable.vscode.overrideAttrs (old: {
    # ./bin/code を置き換える
    postFixup = ''
      wrapProgram $out/bin/code \
        # --add-flags "--ozone-platform=x11"
    '';
  });
in
{
  programs.vscode = {
    enable = true;
    package = pkgs.unstable.vscode;

    # 拡張機能は Nix では管理せず、VSCode の Settings Sync (GitHub アカウント) で同期する。
    # VSCode 自身がインストール・更新できるよう、実ディレクトリのままにしておく。
    # Settings Sync の有効化とサインインは VSCode の内部状態なので、マシンごとに
    # GUI で一度だけ行う。同期対象は「拡張機能」だけにすること
    # (settings.json と keybindings.json は Nix が管理している)。
    mutableExtensionsDir = true;

    profiles.default = {
      # settings.json は home.file (= store への読み取り専用 symlink) にすると
      # VSCode が書き込めずエラーになるため、ここでは設定せず
      # home.activation.vscodeUserSettings で実ファイルとして配置する。

      keybindings = [
        # エディター(Vimノーマルモード)からエクスプローラーへ
        {
          key = "ctrl+shift+h";
          command = "workbench.view.explorer";
          when = "editorFocus && vim.mode == 'Normal'";
        }
        # ターミナルからエクスプローラーへ
        {
          key = "ctrl+shift+h";
          command = "workbench.view.explorer";
          when = "terminalFocus";
        }
        # エクスプローラーからエディターへ
        {
          key = "ctrl+shift+l";
          command = "workbench.action.focusActiveEditorGroup";
          when = "explorerViewletFocus && explorerViewletVisible && !inputFocus";
        }
        # エクスプローラーからターミナルへ
        {
          key = "ctrl+shift+j";
          command = "workbench.action.terminal.focus";
          when = "explorerViewletFocus && explorerViewletVisible && !inputFocus";
        }
        # エディター(Vimノーマルモード)からターミナルへ
        {
          key = "ctrl+shift+j";
          command = "workbench.action.terminal.focus";
          when = "editorFocus && explorerViewletVisible && vim.mode == 'Normal'";
        }
        # ターミナルからエディターへ
        {
          key = "ctrl+shift+k";
          command = "workbench.action.focusActiveEditorGroup";
          when = "terminalFocus";
        }
        # デフォルトキーバインドの無効化
        {
          key = "ctrl+shift+k";
          command = "-editor.action.deleteLines";
          when = "textInputFocus && !editorReadonly";
        }
        {
          key = "ctrl+shift+h";
          command = "-workbench.action.replaceInFiles";
        }
        {
          key = "ctrl+w";
          command = "-extension.vim_ctrl+w";
          when = "editorTextFocus && vim.active && vim.use<C-w> && !inDebugRepl";
        }
      ];
    };
  };
  # 拡張が空でも HM は ~/.vscode/extensions 配下にこのファイルを置こうとする。
  # 旧世代の extensions は store へのディレクトリ symlink なので、残すと HM が symlink を
  # 掃除せず、読み取り専用の store に書き込もうとして switch が失敗する。
  home.file.".vscode/extensions/.extensions-immutable.json".enable = lib.mkForce false;

  # VSCode は通常操作の中で settings.json を書き換える (言語パックの再起動プロンプト、
  # 「今後表示しない」トグル、拡張機能の初回セットアップなど)。
  # home.file 経由だと settings.json が nix store への symlink = 読み取り専用になり、
  # 「ユーザー設定を書き込めません」と出たうえ差分の保存も失敗する。
  # そこで実ファイルとして配置し、切り替えのたびに宣言的な値だけを上書きマージする。
  # ここに書いていないキー (VSCode が勝手に足した値) はそのまま残る。
  home.activation.vscodeUserSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    PATH=${
      lib.makeBinPath [
        pkgs.jq
        pkgs.coreutils
      ]
    }''${PATH:+:}$PATH
    target="${vscodeUserDir}/settings.json"

    if [[ -v DRY_RUN ]]; then
      verboseEcho "Would merge VSCode user settings into $target"
    else
      mkdir -p "$(dirname "$target")"

      # 旧世代が残した store への symlink は実ファイルに置き換える
      if [ -L "$target" ]; then
        rm -f "$target"
      fi

      if [ -f "$target" ] && jq -e . "$target" > /dev/null 2>&1; then
        # 既存の値をベースに、宣言的な値で上書きする (宣言側が勝つ)
        jq -s '.[0] * .[1]' "$target" ${settingsJson} > "$target.hm-new"
      else
        # JSON として壊れている / コメント付きなどマージ不能な場合は退避して作り直す
        if [ -e "$target" ]; then
          mv "$target" "$target.hm-bak"
          verboseEcho "Could not parse $target as JSON, backed up to $target.hm-bak"
        fi
        cp ${settingsJson} "$target.hm-new"
      fi

      mv "$target.hm-new" "$target"
      chmod u+w "$target"
    fi
  '';

  # VSCode の多重起動防止は「バージョン文字列の先頭 4 文字」のソケット (1.14-main.sock など)
  # で行われるため、1.129 と 1.144 のように離れたバージョン同士は同時に起動できてしまう。
  # 両者は同じユーザーデータを使うので、後から起動した側は Service Worker DB のロックを取れず、
  # webview (Claude Code のチャット画面など) が真っ白になる。
  # 起こり得るのは次の 2 つなので、switch の最後に検出して警告する。
  #   1. Nix 管理外の VSCode が /Applications に残っている
  #   2. VSCode を起動したまま switch して、別バージョンに入れ替わった
  home.activation.vscodeDuplicateCheck = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
    lib.hm.dag.entryAfter [ "linkGeneration" "installPackages" "copyApps" ] ''
      if [ -e "/Applications/Visual Studio Code.app" ]; then
        warnEcho "Nix 管理外の /Applications/Visual Studio Code.app があります。Nix 版と同時に起動すると webview が壊れるので削除してください。"
      fi

      if [ -n "''${oldGenPath:-}" ] \
        && [ "$(readlink -f "$oldGenPath/home-path/bin/code")" != "$(readlink -f "$newGenPath/home-path/bin/code")" ] \
        && /bin/ps -axo comm= | grep -F "Visual Studio Code.app/Contents/MacOS/Code" > /dev/null; then
        warnEcho "VSCode が更新されましたが、古いバージョンが起動中です。Cmd+Q で完全に終了してから開き直してください。"
      fi
    ''
  );

  # Hyprland などでは XDG_CURRENT_DESKTOP から GNOME/KDE と判定できず、VSCode (Electron) は
  # OS のキーリングを使わず basic (平文同然) にフォールバックする。gnome-keyring は
  # Secret Service として動いているので、libsecret を明示的に使わせる。
  # argv.json は VSCode 自身も書き換える (crash-reporter-id, locale など) うえコメント付きの
  # JSONC なので、symlink や jq マージはせず password-store の行だけを差し込む/書き換える。
  home.activation.vscodeArgvPasswordStore = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      PATH=${
        lib.makeBinPath [
          pkgs.gnused
          pkgs.gnugrep
          pkgs.coreutils
        ]
      }''${PATH:+:}$PATH
      target="${config.home.homeDirectory}/.vscode/argv.json"

      if [[ -v DRY_RUN ]]; then
        verboseEcho "Would set password-store=gnome-libsecret in $target"
      elif [ ! -e "$target" ]; then
        mkdir -p "$(dirname "$target")"
        printf '{\n\t"password-store": "gnome-libsecret"\n}\n' > "$target"
      elif grep -qE '^[[:space:]]*"password-store"' "$target"; then
        sed -i -E 's/^([[:space:]]*"password-store"[[:space:]]*:[[:space:]]*)"[^"]*"/\1"gnome-libsecret"/' "$target"
      else
        sed -i '0,/^{/s//{\n\t"password-store": "gnome-libsecret",/' "$target"
      fi
    ''
  );

  xdg.configFile."code-flags.conf" = {
    text = ''
      --enable-wayland-ime
      --enable-features=UseOzonePlatform,WaylandWindowDecorations
      --ozone-platform=wayland
      --gtk-version=4
      --disable-features=WaylandTextInputV3
      --ime-mode=async
    '';
  };

  # NOTE: darwin では VSCode が読むのは ~/Library/Application Support/Code/User なので、
  # この xdg.configFile 版 (~/.config/Code/User) は mac 上では効いていない。
  # programs.vscode.profiles.default.userMcp に移すと両プラットフォームで正しい場所に置けるが、
  # 現行 mac の実ファイルには serena / brave-search / websearcher が手動で入っており、
  # 移行するとそれらが消えるため一旦保留。
  xdg.configFile."Code/User/mcp.json".text = builtins.toJSON {
    servers = {
      notionMCP = {
        command = "npx";
        args = [
          "-y"
          "mcp-remote"
          "https://mcp.notion.com/sse"
        ];
        type = "stdio";
      };
    };
    inputs = [ ];
  };

  # VSCode argv.json でIME設定を追加
  # home.file.".vscode/argv.json".text = builtins.toJSON {
  #   enable-crash-reporter = true;
  #   crash-reporter-id = "1a93b80d-ce8f-4f89-ab61-829c60f7e187";
  #   password-store = "basic";
  #   locale = "ja";
  #   disable-hardware-acceleration = false;
  #   enable-wayland-ime = true;
  # };
}
