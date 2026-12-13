# persistent-analysis-session

为探索性 R / Python 分析复用大型对象。先检查已有会话或 notebook 内核，同一任务通常只需普通交互进程。确需跨调用保持内存或用户指定时，才使用本机 HTTP 后端。生产批处理和 CI 通常继续独立运行。

可分发的目录是 [skills/persistent-analysis-session](skills/persistent-analysis-session/)，入口为 [SKILL.md](skills/persistent-analysis-session/SKILL.md)。

## 使用示例

> 复用已有 R 会话中的 Seurat 对象 `seu`，检查它是否来自当前样本集。不要重复加载 RDS。

> 用 persistent-analysis-session 建立本机 Python 后端，读取 `data/cells.h5ad` 为 `adata`。先用空会话检查认证和内存复用，再正式加载。沿用本项目的脚本和日志目录。

项目已有脚本和目录约定优先。只有明确要求记录时，才在指定位置使用[记录模板](skills/persistent-analysis-session/references/analysis-record.md)。进程终止后需要重载对象，恢复聊天不会恢复进程内存。

## HTTP 后端

选择一种语言。Python 3 服务使用标准库，读取特定对象可能需要 joblib、scanpy、anndata、pandas 或 Parquet 引擎。R 需要 Rscript、httpuv 和 jsonlite，读取 .qs 还需要 qs。只加载可信对象。

每次启动需要新生成的 32 字节随机密钥，以 64 位小写十六进制传入 `ANALYSIS_SESSION_TOKEN`。旧版无认证命令不再可用。服务只接受 `127.0.0.1`，默认端口为 `8787`。所有请求使用 Bearer 认证。持有密钥的本机进程可执行代码，切勿暴露服务、在日志中记录密钥或转发端口。

- [Bash 启动与 curl 调用](skills/persistent-analysis-session/references/http.md)
- [Windows PowerShell 启动与调用](skills/persistent-analysis-session/references/windows.md)
- [Python 加载器与参数](skills/persistent-analysis-session/references/python.md)
- [R 加载器与参数](skills/persistent-analysis-session/references/r.md)

从上面的可分发目录运行示例。先以空会话验证无凭据访问被拒绝，再确认认证后的 `/status` 和两次 `/run` 能共享状态。检查 HTTP 状态与返回的 `ok`，失败后核对已有对象再决定是否续跑。不要终止用户已有的会话。
