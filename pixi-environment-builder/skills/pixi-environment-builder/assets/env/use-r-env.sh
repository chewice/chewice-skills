#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
r_env="${1:-default}"

# 仅列出本仓库中实际含 R 的 Pixi 环境名（存在 .pixi/envs/<name>/bin/R）。
# 复制到项目后按 pixi.toml 的 [environments] 与已安装环境增删；至少保留 default。
case "${r_env}" in
    default)
        ;;
    *)
        echo "Unknown R environment: ${r_env}" >&2
        echo "Usage: bash env/use-r-env.sh [default]" >&2
        exit 1
        ;;
esac

mkdir -p "${ROOT}/.vscode"

cat > "${ROOT}/.vscode/settings.json" <<EOF
{
    "r.rpath.linux": "\${workspaceFolder}/.pixi/envs/${r_env}/bin/R",
    "r.rterm.linux": "\${workspaceFolder}/.pixi/envs/${r_env}/bin/R",
    "r.env": {
        "RETICULATE_PYTHON": "\${workspaceFolder}/.pixi/envs/${r_env}/bin/python"
    },
    "[r]": {
        "editor.formatOnSave": true,
        "editor.defaultFormatter": "Posit.air-vscode" // 改为 Air 作为格式化器
    },
    "python.terminal.activateEnvironment": false
}
EOF
