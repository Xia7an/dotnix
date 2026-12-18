{ pkgs, ... }:
let
  # 原ノ味フォント (TeX Live 同梱)。
  # texlive のパッケージはフォントを share/texmf 以下にしか置かないが、
  # Home Manager の macOS フォント導入は share/fonts しか拾わないため、
  # キャッシュ済みの .tex 出力を share/fonts へリンクするだけのラッパーを作る (コンパイル無し)。
  haranoaji-fonts = pkgs.runCommand "haranoaji-fonts" { preferLocalBuild = true; } ''
    mkdir -p $out/share/fonts/opentype
    ln -s ${pkgs.texlivePackages.haranoaji.tex}/fonts/opentype/public/haranoaji \
      $out/share/fonts/opentype/haranoaji
    ln -s ${pkgs.texlivePackages.haranoaji-extra.tex}/fonts/opentype/public/haranoaji-extra \
      $out/share/fonts/opentype/haranoaji-extra
  '';
in
{
  # macOS 用フォント (Home Manager 経由)
  home.packages = with pkgs; [
    noto-fonts-cjk-serif
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    hackgen-nf-font
    source-han-sans
    source-han-serif
    nerd-fonts._0xproto
    rounded-mgenplus
    nerd-fonts.jetbrains-mono
    haranoaji-fonts
  ];
}
