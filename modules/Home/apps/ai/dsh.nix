{ inputs, pkgs, ... }:

{
  # DeepSeek Harness: DeepSeek 公式のエージェントハーネス (`dsh` コマンド)。
  # API キーは Nix store に入れず、環境変数 DEEPSEEK_API_KEY などで渡す。
  home.packages = [ inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.dsh ];
}
