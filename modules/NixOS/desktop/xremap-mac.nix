# macOS と同じ感覚のキー操作 (Odin: Hyprland + Magic Keyboard、Command = SUPER)。
#   - Command+文字 でコピー・ペーストなど (アプリには Ctrl+文字 として届ける)
#   - Control+文字 で Emacs 風のカーソル移動 (macOS のテキスト欄と同じ)
# Ghostty は対象外にする (シェルや vim が Control をそのまま使うため)。Ghostty では
# Command+C/V/T/W/N だけを Ghostty 既定の Ctrl+Shift+文字 に変える。
#
# パッケージは nixpkgs の xremap (既定の wlroots 版、キャッシュあり)。Hyprland は
# wlr-foreign-toplevel に対応しているので、wlroots 版でアプリを判別できる。
# アプリの判別に Wayland への接続が要るので、ユーザーサービスとして動かす。
# アプリ名 (application) は `hyprctl clients` の class。
#
# xremap が出したキーは再変換されないので、Command+A (→ Ctrl+A、全選択) と
# Control+A (→ Home) を両立できる。Hyprland のキー (Command+Tab/Space/Q など) は
# ここに書かないので、そのまま Hyprland に届く。
{ pkgs, username, ... }:
let
  terminals = [ "com.mitchellh.ghostty" ];
in
{
  services.xremap = {
    enable = true;
    # flake 既定のパッケージは手元ビルドになるため、nixpkgs 版 (wlroots 版) を使う。
    package = pkgs.xremap;
    withWlroots = true;
    serviceMode = "user";
    userName = username;
    config.keymap = [
      {
        # 追加の修飾キーはそのまま残る (Command+Shift+Z → Ctrl+Shift+Z など)。
        name = "mac: Command+文字 を Ctrl+文字 に (Ghostty 以外)";
        application.not = terminals;
        remap = {
          "Super-a" = "C-a"; # 全選択
          "Super-c" = "C-c"; # コピー
          "Super-v" = "C-v"; # ペースト
          "Super-x" = "C-x"; # 切り取り
          "Super-z" = "C-z"; # 取り消し (Shift 付きでやり直し)
          "Super-s" = "C-s"; # 保存
          "Super-o" = "C-o"; # 開く
          "Super-p" = "C-p"; # 印刷
          "Super-f" = "C-f"; # 検索
          "Super-g" = "C-g"; # 次を検索
          "Super-b" = "C-b"; # 太字
          "Super-i" = "C-i"; # 斜体
          "Super-u" = "C-u"; # 下線
          "Super-k" = "C-k"; # リンクの挿入
          "Super-n" = "C-n"; # 新規ウィンドウ
          "Super-t" = "C-t"; # 新規タブ (Shift 付きで閉じたタブを開く)
          "Super-w" = "C-w"; # タブを閉じる
          "Super-r" = "C-r"; # 再読み込み
          "Super-l" = "C-l"; # アドレスバー
          "Super-comma" = "C-comma"; # 設定 (VS Code など)
          "Super-equal" = "C-equal"; # 拡大
          "Super-minus" = "C-minus"; # 縮小
          "Super-0" = "C-0"; # 等倍
          "Super-enter" = "C-enter";
          "Super-left" = "home"; # 行頭
          "Super-right" = "end"; # 行末
          "Super-up" = "C-home"; # 文頭
          "Super-down" = "C-end"; # 文末
          "Super-backspace" = [
            "Shift-home"
            "backspace"
          ]; # 行頭まで削除
        };
      }
      {
        name = "mac: Ghostty では Command+文字 を Ctrl+Shift+文字 に";
        application.only = terminals;
        remap = {
          "Super-c" = "C-Shift-c"; # コピー
          "Super-v" = "C-Shift-v"; # ペースト
          "Super-t" = "C-Shift-t"; # 新規タブ
          "Super-w" = "C-Shift-w"; # タブを閉じる
          "Super-n" = "C-Shift-n"; # 新規ウィンドウ
        };
      }
      {
        # 修飾キーが完全に一致するときだけ変える。Option+Control+H などのウィンドウ配置
        # (Hyprland) や Ctrl+Shift+文字 のアプリのショートカットを壊さないため。
        name = "Emacs: Control+文字 でカーソル移動 (Ghostty 以外)";
        application.not = terminals;
        exact_match = true;
        remap = {
          "C-a" = "home";
          "C-e" = "end";
          "C-f" = "right";
          "C-b" = "left";
          "C-n" = "down";
          "C-p" = "up";
          "C-d" = "delete";
          "C-h" = "backspace";
          # 行末まで切り取り、C-y で貼り付け (macOS の kill / yank の代わり)。
          "C-k" = [
            "Shift-end"
            "C-x"
          ];
          "C-y" = "C-v";
        };
      }
    ];
  };
}
