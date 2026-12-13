---
name: pixi-environment-builder
description: 创建、迁移、审查和诊断 Pixi 工作区，处理依赖求解、Conda/PyPI 来源、CUDA、Jupyter、VS Code/Cursor 的 Pixi R 设置，以及 pixi.toml 或 pixi.lock 中的清华 TUNA 镜像预览与转换。仅使用既有环境运行分析、讨论通用 Conda/Python 问题时不触发。
---

# Pixi 环境构建与诊断

先区分用户要诊断、设计、修改还是安装。只检查与当前目标有关的 manifest、锁文件、旧环境、代码导入、版本输出和报错。只要求诊断或预览时保持只读，不运行可能触发求解、安装或写入设置的命令。锁定、安装、删除环境、清缓存、注册用户级 kernel 和改写编辑器配置仅在授权范围内执行，事先说明状态变化。

## 创建或迁移

新建环境、从 Conda 迁移、规划多个环境时，按需查阅[环境设计](references/environment-design.md)。核对本机 Pixi 版本及支持的命令。

- 用户指定的目标优先，其次沿用项目已确定的平台、名称和运行约定。个人 Linux 科研工作区未另指定时，采用 `platforms = ["linux-64"]` 和 `dinghowl_zhou`。其他项目按目标平台和项目名确定，未指定平台时以实际运行平台为起点并说明假设。不要因编辑器所在系统增添平台。
- 新建时按当前 Pixi 版本校验 `[workspace].name`。个人默认名已规范为小写。用户指定的名称若不合法，指出原因与可用替代名，暂停写入该字段，不擅自改名。
- 从直接依赖和确有依据的 Python、R、CUDA 等版本约束开始。为重要包选定 Conda、PyPI、Git 或本地来源，避免重复声明和照搬全部传递依赖。能共用一套依赖时用默认环境，多环境按用途定义可复用的 feature，再在 `[environments]` 中组合。单独管理 CLI 时优先考虑 `pixi global`。
- 仅在必要工具无法直接安装时考虑以项目 `env/` 保存获取脚本和安装产物，通过 task 安装、activation 暴露命令。核对官方来源、版本和功能，排除二进制产物的版本控制，不向 `.pixi/envs/` 手工塞入程序。

## 诊断

按报错区分网络、包发布、名称映射、版本求解、安装与运行时问题。镜像、代理、私有源和 Conda/PyPI 映射见[网络与来源](references/network-and-sources.md)。CUDA、PyTorch、BLAS、Jupyter 和编辑器问题见[故障处理](references/troubleshooting.md)。不要用换源掩盖版本冲突。

需要收集工作区、配置或环境状态时，从本 Skill 目录运行下列命令，替换项目路径。指定已有环境时可加 `--environment <name>`，按需加 `--extended`。

```bash
python3 scripts/pixi_diagnose.py --manifest-path /path/to/project --json
```

脚本报告返回码、输出是否存在及 JSON 是否有效等元数据，不输出原始配置或报错。检查失败项，并在目标机器上定向核实必要细节。分享前检查路径、环境名和日志，隐去凭据、代理值与认证 URL。

## Linux 上的 VS Code / Cursor R 配置

只在用户要求或项目明确需要 R 编辑器集成时使用。纯 Python 项目不添加 R 脚本或初始化任务。先核对已有配置、任务和目标环境的可执行文件。

- 将 [setup-vscode.sh](assets/env/setup-vscode.sh)、[use-r-env.sh](assets/env/use-r-env.sh) 和 [update-r-settings.py](assets/env/update-r-settings.py) 一起放入项目 `env/`，需要 Bash 和 Python 3.8+ 标准库。先核对同名文件及调用方，不自动替换已有实现或删除旧脚本。
- 需要初始化任务时，令 `[tasks.init]` 调用 `bash env/setup-vscode.sh <env>`，使用实际含 R 的环境名。只有 `default` 含 R 时才省略名称。直接切换可用 `bash env/use-r-env.sh <env>`。分别执行两次 `bash -n` 检查两个脚本，并核对任务路径。语法检查不执行初始化。
- 执行时只修改项目 `.vscode/settings.json` 的 Linux R 路径。仅需联用同环境 Python 且获准调整终端激活时追加 `--reticulate`。保留 JSONC 注释、非目标设置和 `${workspaceFolder}` 字面量。合并失败时检查原因，禁止整份覆盖。键名和验证见[编辑器排查](references/troubleshooting.md#vs-code--cursor-指向-pixi-r)。

## 清华 TUNA 镜像

仅按明确请求处理指定的 `pixi.toml` 或 `pixi.lock`。核对[支持的来源](references/network-and-sources.md#清华-tuna-url-转换)，从下列预览命令中去掉未指定的文件。

```bash
python3 scripts/convert_pixi_mirror_to_tuna.py --dry-run /path/to/pixi.toml /path/to/pixi.lock
```

只要求预览时报告替换数即止。获准转换时核对预览，去掉 `--dry-run` 执行，再次预览确认替换数为 0 并检查目标旧 URL 无残留。报告各文件替换数和复查结果，不附带运行 `pixi lock` 或 `pixi install`。

## 验收

按任务报告实际变更、主要依赖来源及依据、仍未核实的事项。新增环境至少给出一条可重复的验证命令。在获准执行时，复测原失败命令或实际目标，例如关键导入、版本、CLI、GPU 运算或内核路径。区分安装成功和目标验证通过。
