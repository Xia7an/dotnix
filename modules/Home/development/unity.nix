# Unity Hub のみを nix で導入する。
# Editor のインストールとバージョン管理は Unity Hub に任せる
# (プロジェクトの ProjectSettings/ProjectVersion.txt に従って Hub が導入を促す)。
# Hub から起動した Editor は Hub の FHS 環境内で動くため、必要なライブラリはそこで揃う。
{ pkgs, ... }:
let
  # UnityShaderCompiler (libdxcompiler.so) は libtinfo.so.6 を要求するが、
  # nixpkgs の ncurses は libtinfo.so.6 を libncursesw.so.6 への symlink としてしか
  # 持たず SONAME が libncursesw.so.6 のため、FHS 環境の ld.so.cache に載らない。
  # SONAME を libtinfo.so.6 に書き換えたコピーを用意する (コピー + patchelf のみ)。
  libtinfo-compat = pkgs.runCommand "libtinfo-compat" { nativeBuildInputs = [ pkgs.patchelf ]; } ''
    mkdir -p $out/lib
    cp ${pkgs.ncurses}/lib/libncursesw.so.6 $out/lib/libtinfo.so.6
    chmod +w $out/lib/libtinfo.so.6
    patchelf --set-soname libtinfo.so.6 $out/lib/libtinfo.so.6
  '';
in
{
  home.packages = [
    (pkgs.unityhub.override {
      # pkgs.ncurses を併記すると FHS の merge で ncurses 側の libtinfo.so.6 symlink
      # (SONAME libncursesw.so.6) が勝ってしまうため入れない。
      # libncursesw を NEEDED とするものは Unity Tools 内に無いので compat 単独で足りる。
      extraLibs = _: [ libtinfo-compat ];
      # Unity Editor は fontconfig を介さず /usr/share/fonts を直接走査するため、
      # 日本語表示用の CJK フォントを FHS 環境に入れる。
      # 可変フォント (NotoSansCJK-VF) は Unity の TextCore で扱いが怪しいので static 版。
      extraPkgs = pkgs: [ pkgs.noto-fonts-cjk-sans-static ];
    })
  ];
}
