{ inputs, pkgs, ... }:

let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  # T3 Code: コーディングエージェント (Codex / Claude Code など) の GUI。
  # llm-agents 版はプロバイダ CLI を PATH に含め、テレメトリも既定で無効化済み。
  # デスクトップエントリとアイコンも上流パッケージに含まれる。
  home.packages = [
    # `t3` コマンド (ブラウザから使うサーバーモード)
    llmAgents.t3code
  ];
}
