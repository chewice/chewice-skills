# GPU、Kernel 与故障处理

## 故障处理顺序

1. 保存完整错误及失败命令。
2. 判断是网络、包发现、映射、求解、安装还是运行时错误。
3. 找出错误中被固定的包和约束来源。
4. 每次只做一个可解释的调整。
5. 用原失败命令和目标验收命令复测。

## 包不存在

可能原因：

- 包未发布到当前 Conda channel 或 PyPI index
- Conda 名、PyPI distribution 名和 import 名不同
- 包来自 Git、本地源码或私有源
- 目标平台没有构建

检查旧环境 `*.dist-info/direct_url.json` 和项目安装说明。确认来源前不要虚构依赖。

## Conda/PyPI 版本冲突

重点阅读求解器中的 pinned、requires 和 incompatible。常用处理方式：

- 从 Conda 侧移除只作为 PyPI 框架传递依赖的包
- 将真正的 ABI 锚点改为兼容范围
- 统一 PyTorch、TensorFlow 或 JAX 包族的来源
- 删除没有结果复现依据的传递依赖固定

不要用无边界 `*` 同时声明一组互相拥有的顶层框架。

## CUDA 与 PyTorch

先收集：

```bash
nvidia-smi
pixi list -e <environment> --explicit
```

区分宿主驱动、环境 CUDA runtime、框架构建版本和实际设备能力。验证：

```bash
python -c "import torch; print(torch.__version__); print(torch.version.cuda); print(torch.cuda.is_available()); print(torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'NO GPU')"
```

不要仅凭 `nvidia-smi` 中显示的 CUDA 上限决定环境 runtime。一个包族应使用一致的
channel/source 策略。

## R 矩阵运算与 BLAS 线程

R 的 PCA、SVD 或矩阵乘法缓慢时，先在目标环境检查实际实现与线程变量：

```bash
pixi run -e <environment> Rscript -e 'print(extSoftVersion()); print(Sys.getenv(c("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS", "MKL_NUM_THREADS")))'
```

`extSoftVersion()` 返回的 BLAS 信息并非在所有平台都能完整标识实现；必要时检查实际加载的动态库。确认是 OpenBLAS 后，针对真实工作负载，在新进程启动前分别设置 `OPENBLAS_NUM_THREADS=1`、`2`、`4` 等候选值运行同一个代表性任务，记录耗时、内存与结果一致性。例如在 POSIX shell 中：

```bash
OPENBLAS_NUM_THREADS=2 pixi run -e <environment> Rscript analysis.R
```

先确认 Pixi activation 未覆盖该值，并在 R 进程内检查实际值。对于使用 OpenMP 构建的 OpenBLAS，线程控制可能依赖 `OMP_NUM_THREADS`，应检查构建和运行时；不要假设所有 BLAS 都遵守同一变量。控制任务输入、并发和可用 CPU，避免外层并行与 BLAS 线程过度嵌套。结果取决于矩阵大小、算法、硬件和配额，不设通用的最优线程比例或耗时阈值。修改持久配置前确认其作用范围。

## OpenCV

服务器通常优先使用 PyPI `opencv-python-headless`。只有确实需要 GUI/Qt 时才选择带
GUI 的 Conda OpenCV。不要同时安装 headless 和 GUI wheel。

## Jupyter 与 VS Code

- 环境中安装 `ipykernel`。
- 为每个需要暴露的 named environment 使用不同 kernel 名。
- kernel 注册是用户级状态变化，执行前征得授权。
- 注册后可在 VS Code 中选择 kernel，但不要假设会继承 Pixi activation 变量；检查 kernelspec 的 `argv`、`env` 和实际 kernel 进程内的变量，必要时采用符合当前 Pixi 版本的启动方式。

示意命令：

```bash
pixi run -e analysis python -m ipykernel install \
  --user --name analysis --display-name "Python (analysis)"
jupyter kernelspec list
```

删除环境不会自动删除用户级 kernelspec，需要单独检查。

## VS Code / Cursor 指向 Pixi R

- Linux 主配置键为 `r.rpath.linux` 与 `r.rterm.linux`，指向
  `${workspaceFolder}/.pixi/envs/<env>/bin/R`。不要把 `r.executablePath` /
  `r.consolePath` 当作 Linux 主路径。
- 使用 `bash env/use-r-env.sh <env>` 切换，省略名称会选择 `default`。模板检查对应的 `bin/R` 是否可执行。只有命名环境含 R 时，初始化任务也应指定该名称。
- 仅在需要 reticulate 且允许修改终端激活设置时追加 `--reticulate`。模板检查同环境的 `bin/python`，更新 `r.env` 中的 `RETICULATE_PYTHON` 并将 `python.terminal.activateEnvironment` 置为 `false`。未追加时保留原值，切换环境后若仍使用 reticulate，应核实所选 Python 路径。
- 模板只更新涉及的键，保留其他设置、JSONC 注释与尾随逗号。遇到重复键、非法内容、非对象型 `r.env`（需要修改时）或符号链接时停止。先检查现有文件，禁止以删除文件或覆盖为默认修复。
- R 扩展找不到解释器时，先确认 `.vscode/settings.json` 是否仍指向已删除的环境名，
  再确认 `.pixi/envs/<env>/bin/R` 可执行；然后重载窗口。
- 检查 `[tasks.init]` 的路径、参数与 `env/` 下的三个模板文件。迁移旧根脚本前核对调用方、现有定制内容和授权范围，保留未获准删除的文件。

## 安装成功但 import 失败

检查：

- 当前解释器是否来自目标 Pixi environment
- distribution 名与 import 名是否不同
- 动态库、CUDA 或系统依赖是否缺失
- notebook kernel 是否仍指向旧环境
- editable/path 依赖是否仍可访问

用 `pixi run -e <environment> python -c ...` 明确解释器，避免在激活状态不明的 shell
中判断。

## 警告处理

将警告分为：

- 不影响当前目标但应记录
- 即将弃用，需要后续迁移
- 会破坏复现或运行，应立即处理

不要把所有 warning 当成故障，也不要在没有依据时忽略 ABI、lock 或认证警告。
