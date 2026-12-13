# persistent-analysis-session

见 [SKILL.md](SKILL.md)。探索性分析优先复用已验证的 R / Python 会话或 notebook 内核，也可在当前任务维持一个普通交互进程。仅在确有需要时启动本机 HTTP 服务，沿用项目目录和记录授权。

## HTTP 使用条件

- [Python 3](references/python.md) 后端使用标准库。按对象格式选择额外依赖。
- [R](references/r.md) 后端需要 Rscript、httpuv 和 jsonlite，读取 .qs 还需 qs。
- 参考 [Bash](references/http.md) 或 [Windows PowerShell](references/windows.md) 示例，从当前目录启动测试会话。每次启动用新的随机密钥配置 `ANALYSIS_SESSION_TOKEN`。状态检查和执行请求均需认证，旧版无凭据命令不可用。
- 仅监听 `127.0.0.1`，默认端口为 `8787`。提交的代码具有进程权限，仅向已验证的进程提交可信脚本。按顺序执行，核对真实结果。服务退出后内存状态丢失。
