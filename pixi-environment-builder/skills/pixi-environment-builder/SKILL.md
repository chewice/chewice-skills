---
name: pixi-environment-builder
description: "创建、迁移、审查或诊断 Pixi 工作区和环境，并预览或转换 pixi.toml、pixi.lock 中的 TUNA 镜像 URL。覆盖科学 Python、生物信息学、Conda 到 Pixi 迁移、Conda/PyPI 混合依赖、CUDA/PyTorch、Jupyter/VS Code 内核与 env/ 下 R 环境切换脚本、镜像与网络、conda-pypi 映射和求解冲突。用户要求编写或修复 Pixi manifest、解释安装错误、复现旧环境、设计多环境工作区、配置 VS Code/Cursor 指向 Pixi R，或将 conda-forge/bioconda 地址切换到清华 TUNA 时使用。仅管理独立 CLI 工具时优先考虑 pixi global；只解释通用 Conda/Python 概念且不涉及 Pixi 时不使用。"
---

# Pixi 环境构建与诊断

先查明项目事实，再修改 manifest。不要把旧环境的全部传递依赖机械复制到
`pixi.toml`。

## 固定流程

1. 检查仓库中的 `pixi.toml`、`pyproject.toml`、`pixi.lock`、
   `environment.yml`、导入语句、notebook 版本输出和错误日志。
2. 确认运行平台（默认 `linux-64`，其余平台仅在用户明确要求时加入）、
   Python/R/CUDA 等兼容锚点、环境用途、网络限制和验收命令。
3. 为重要依赖明确唯一来源：Conda、PyPI、Git 或本地路径。
4. 先设计最小顶层依赖，再根据求解器和运行验证补充约束。
   一套依赖就够时使用默认环境。设计多环境时，先按用途定义可复用的 feature，再在 `[environments]` 中为每个环境组合所需的 feature。
5. 使用 Pixi CLI 修改或初始化 manifest 时，优先采用当前安装版本支持的命令。
6. 创建 `pixi.toml` 时，先校验再写入 `[workspace].name`。默认候选为
   `DingHowl_Zhou`。合法格式仅为小写字母 `a-z`、数字 `0-9`、连字符 `-` 与下划线
   `_`（`^[a-z0-9_-]+$`）。`DingHowl_Zhou` 含大写，格式不正确；写入合法名
   `dinghowl_zhou`，并向用户说明校验结果与采用的 name。用户另行指定 name 时同样先校验：合法则原样写入，不合法则停止并报告，不写入非法 name。
7. 创建 `pixi.toml` 时，默认设置 `platforms = ["linux-64"]`。仅当用户明确要求
   其他平台时再扩展；不要自行加入 `osx-*`、`win-*` 或多平台列表。
8. 创建 `pixi.toml` 时，默认添加 `[tasks.init]`，令其执行 `bash env/setup-vscode.sh`；
   从 `assets/env/` 复制 `setup-vscode.sh` 与 `use-r-env.sh` 到项目 `env/`。按项目
   实际含 R 的 Pixi 环境名改写 `use-r-env.sh` 的 `case` 列表；不要留在仓库根目录。
   已有根目录 `setup-vscode.sh` 时迁入 `env/` 并删除根脚本。
9. 运行锁定、安装或缓存清理前说明会发生的状态变化；用户只要求诊断时保持只读。
10. 用导入、版本、CLI、GPU 或 kernel 检查验证实际目标，而不只确认安装成功。
11. 当必要软件无法由 Pixi 的 Conda/PyPI/Git/本地包直接安装时，可在 `pixi.toml`
    同级建立 `env/` 保存获取脚本与安装产物，并用 Pixi task 执行安装、用
    `[activation]` 暴露可执行文件。记录官方来源、版本和可复验检查；不要把二进制
    塞进 `.pixi/envs/`，也不要把同名但不同用途的包当成替代。下载产物应排除版本控制。

## 按需读取

- 设计新环境、迁移 Conda 或拆分 features/environments：读取
  [references/environment-design.md](references/environment-design.md)。
- 处理镜像、代理、PyPI index、私有源或 conda-pypi 映射：读取
  [references/network-and-sources.md](references/network-and-sources.md)。
- 处理 CUDA、PyTorch、R 的 BLAS 性能、Jupyter、VS Code 或具体报错：读取
  [references/troubleshooting.md](references/troubleshooting.md)。

只读取与当前任务相关的 reference。

## 新建工作区默认初始化

新建 `pixi.toml` 前校验 `[workspace].name`：

- 合法：`^[a-z0-9_-]+$`（与 `pixi workspace name set` 的要求一致）。
- 默认候选：`DingHowl_Zhou`。该字符串含大写字母，格式不正确；采用 `dinghowl_zhou`。
- 不把未通过校验的 name 写入 manifest。

新建 `pixi.toml` 时必须包含：

```toml
platforms = ["linux-64"]

[tasks.init]
cmd = "bash env/setup-vscode.sh"
```

`platforms` 默认仅为 `linux-64`。用户另行指出其余平台需求时再修改；不要默认写成多平台。

## VS Code / Cursor R 环境脚本

将 [assets/env/setup-vscode.sh](assets/env/setup-vscode.sh) 与
[assets/env/use-r-env.sh](assets/env/use-r-env.sh) 复制到项目 `env/`（不是仓库根）。
职责拆分：

- `env/setup-vscode.sh`：固定调用 `use-r-env.sh default`，供 `[tasks.init]` 使用。
- `env/use-r-env.sh <env>`：写入 `.vscode/settings.json`，切换当前 R Pixi 环境。

复制后必须按项目改写 `use-r-env.sh`：

1. 从 `pixi.toml` 的 `[environments]` 与 `.pixi/envs/*/bin/R` 列出含 R 的环境。
2. 把这些名字写入 `case` 与 Usage 提示；至少保留 `default`。无 R 的环境（如纯
   GPU Python）不要列入。
3. 保留 `${workspaceFolder}` 字面量，复制时不要展开。
4. Linux 使用 `r.rpath.linux` / `r.rterm.linux`；不要用已淘汰的
   `r.executablePath` / `r.consolePath` 作为主配置。
5. 需要 reticulate 时写入 `r.env.RETICULATE_PYTHON` 指向同一环境的 `bin/python`，并
   关闭 `python.terminal.activateEnvironment`，避免终端双重激活。
6. 已有 `.vscode/settings.json` 时合并保留非 R 设置；`pixi run init` /
   `bash env/use-r-env.sh` 会覆盖该文件中的 R 相关键，仅在用户要求时执行。

创建后运行 `bash -n env/setup-vscode.sh env/use-r-env.sh` 并检查 manifest 任务路径。
从旧根目录脚本迁移时：写入 `env/` 两文件 → 更新 `[tasks.init]` → 删除根
`setup-vscode.sh` → 可选再跑一次 `bash env/setup-vscode.sh` 刷新设置。

## 只读诊断

需要收集 Pixi 版本、工作区信息、配置层级和环境列表时运行：

```bash
python3 scripts/pixi_diagnose.py --manifest-path /path/to/project
```

指定环境并输出机器可读结果：

```bash
python3 scripts/pixi_diagnose.py \
  --manifest-path /path/to/project \
  --environment gpu \
  --extended \
  --json
```

脚本不得安装包或修改 manifest。为避免凭据出现在任意 JSON 字段或错误文本中，脚本只报告命令返回码、输出存在状态及 JSON 是否有效，不输出原始命令结果；工作区路径和所选环境名仍会显示，分享前检查。需要详细错误时在本机单独运行对应命令，人工检查并脱敏后再分享。所有执行项均计入总状态。

## TUNA 镜像转换

用户明确要求把 `pixi.toml` 或 `pixi.lock` 中的 conda-forge、bioconda
地址转换为清华 TUNA 时，先读取
[references/network-and-sources.md](references/network-and-sources.md)，再运行：

```bash
python3 scripts/convert_pixi_mirror_to_tuna.py --dry-run \
  /path/to/pixi.toml /path/to/pixi.lock
```

确认预览结果后，去掉 `--dry-run` 执行转换。转换完成后再次运行 dry-run，
确认替换数为 0，并检查旧镜像字符串已不存在。不要自行运行 `pixi lock` 或
`pixi install`，除非用户同时要求更新锁文件或安装环境。

## 交付要求

- 说明每个主要包由哪个生态负责，以及选择原因。
- 区分网络、包不存在、版本冲突、映射失败和运行时错误。
- 报告 TUNA 转换涉及的文件、替换数量和幂等性检查结果。
- 对新增环境提供至少一个可重复的验证任务或命令。
- 不编造版本、镜像地址、私有仓库、CUDA 能力或本地路径。
- 不在未经授权时执行安装、删除环境、清缓存或注册用户级 kernel。
