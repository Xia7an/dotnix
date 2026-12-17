{ username, ... }:
{
  # VirtualBox ホスト。
  # カーネルモジュール (vboxdrv など) と setuid ラッパーが必要なので Home Manager ではなく NixOS 側で入れる。
  # pkgs.virtualbox と linuxPackages.virtualbox はどちらも cache.nixos.org にビルド済みのものがある。
  #
  # 以下はキャッシュが効かず手元ビルドになるので有効にしないこと (AGENTS.md):
  #   - enableExtensionPack (unfree のため Hydra でビルドされない)
  #   - enableKvm (KVM パッチを当てた VirtualBox を手元でビルドすることになる)
  virtualisation.virtualbox.host = {
    enable = true;
  };

  # VM から USB デバイスを使ったり、一般ユーザーで VM を操作したりするため。
  users.users.${username}.extraGroups = [ "vboxusers" ];
}
