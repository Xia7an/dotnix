# Home Manager の programs.neovim は pkgs.wrapNeovimUnstable (= stable) で
# programs.neovim.package をラップするが、本リポジトリでは package に
# pkgs.unstable.neovim-unwrapped を渡している。
# neovim 0.13 で desktop ファイル名が nvim.desktop → org.neovim.nvim.desktop に
# 変わり、stable のラッパは旧名を rm しようとしてビルドに失敗する。
# (unstable のラッパは引数の仕様が変わっていて Home Manager 25.11 から使えない)
# そのため stable のラッパの postBuild だけ新しいファイル名に書き換える。
# stable 側のラッパが追従したら削除できる。
final: prev: {
  wrapNeovimUnstable =
    neovim-unwrapped: args:
    let
      wrapped = prev.wrapNeovimUnstable neovim-unwrapped args;
    in
    if final.lib.versionAtLeast neovim-unwrapped.version "0.13" then
      wrapped.overrideAttrs (old: {
        postBuild =
          builtins.replaceStrings [ "/nvim.desktop" ] [ "/org.neovim.nvim.desktop" ]
            old.postBuild;
      })
    else
      wrapped;
}
