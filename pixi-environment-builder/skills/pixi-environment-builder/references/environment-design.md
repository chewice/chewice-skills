# 环境设计与迁移

## 设计原则

- 项目工作流使用仓库级 Pixi workspace；独立 CLI 工具才使用 `pixi global`。
- 只声明用户直接依赖、运行时锚点和硬件约束。
- 为同一个包族指定一个主要来源，避免 Conda 和 PyPI 同时无约束声明。
- 把结果复现所需的版本与旧环境偶然存在的传递依赖分开。
- 先使用宽但有意义的兼容范围；只有证据要求时才固定补丁版本。

## 新工作区

优先通过 CLI 初始化，避免手写当前版本不支持的字段：

```bash
pixi init --format pixi --channel conda-forge .
pixi add python
```

最小 manifest 通常包含 workspace 名称、channels、platforms 和顶层依赖。按项目已有配置、用户要求和实际运行目标选择平台；目标未指定时，以当前实际运行平台为起点，并说明假设。需要支持多个操作系统时，先确认包在所有目标平台均可用；平台专用依赖应放入 target 或 feature，不要让一个平台的 CUDA 包破坏其他平台求解。

保留已有 workspace 名称；新项目优先采用项目目录或用户指定的名称，并按当前 Pixi 的规则校验。`dinghowl_zhou` 只是用户特定工作流中的可选名称，不应写入无关项目。

Linux VS Code / Cursor 的 R 配置模板在 `assets/env/`：`setup-vscode.sh` 委托
`use-r-env.sh` 写入 `.vscode/settings.json`。按本 skill 新建工作区时默认复制到项目
`env/`，并添加 `[tasks.init] = bash env/setup-vscode.sh`。复制后必须把
`use-r-env.sh` 的允许环境名改成项目里实际含 R 的 Pixi 环境；不要把脚本放在仓库根，
也不要把无 R 的环境写进 `case`。脚本会覆盖 `.vscode/settings.json` 中的 R 相关键；
已有非 R 设置须合并保留。仅用户要求时执行 `pixi run init` 或 `bash env/use-r-env.sh`。

## 包来源

通常优先使用 Conda：

- Python/R 运行时和原生 ABI 依赖
- 生物信息学 CLI、系统库和难以本地编译的科学包
- 希望由 Conda 二进制统一管理的 CUDA/PyTorch 栈

通常优先使用 PyPI：

- 官方主要发布渠道是 PyPI 的 Python 包
- Conda 缺失或明显滞后的纯 Python 包
- Git、editable 或本地源码包

不要同时这样声明同一依赖图：

```toml
[dependencies]
scanpy = "*"
anndata = "*"

[pypi-dependencies]
framework-that-depends-on-scanpy = "*"
```

先让顶层框架拥有其 Python 依赖；只有 ABI 或已验证兼容要求存在时，才把子依赖固定在
Conda 侧。

## 从 Conda 迁移

1. 按路径导出，避免同名环境：

   ```bash
   conda env export -p /path/to/env --no-builds
   conda list -p /path/to/env
   ```

2. 搜索代码和 notebook 的直接依赖及版本证据：

   ```bash
   rg -n "^(import|from) " scripts src tests --glob '*.py'
   rg -n "__version__|sessionInfo|packageVersion" . --glob '*.ipynb' --glob '*.R'
   ```

3. 分类为直接依赖、运行时依赖、传递依赖、Git/本地包和历史遗留包。
4. 保留论文流程、已发布结果、模型权重或 CUDA 栈要求的兼容锚点。
5. 先生成最小 manifest，再通过锁定和验收补齐。

## Features 与 Environments

例如，统计和出图都需要 R，只有出图需要 ggplot2。先把 R 和绘图依赖分别定义为 `r` 和 `plot` 两个 feature，再按用途组合：

```toml
[feature.r.dependencies]
r-base = "*"

[feature.plot.dependencies]
r-ggplot2 = "*"

[environments]
stats = ["r"]
figures = ["r", "plot"]
```

调整 `r` 的依赖约束时只需改一处，两个环境都会采用该约束。若还要求两个环境锁定相同的 R 版本，将它们放入同一个 `solve-group`。

通过当前 Pixi CLI 的 `pixi workspace feature` 和
`pixi workspace environment` 命令确认或修改结构。

## 验收

为关键目标添加任务，例如：

```toml
[tasks]
check = "python -c \"import sys; print(sys.version)\""
```

验收至少覆盖：

- 关键 import 和版本
- 需要的 CLI 是否可执行
- GPU 可用性和设备名（如果是 GPU 项目）
- Jupyter kernel 是否注册（如果用户要求）
- 项目最小 smoke test
