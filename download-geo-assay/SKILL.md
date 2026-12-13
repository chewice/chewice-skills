---
name: download-geo-assay
description: 规划、下载、续传和校验 GEO、SRA、ENA、NGDC 公共组学原始数据（GSE/GSM/GPL、SRR、FASTQ/SRA、CEL/IDAT），按需转换为可审计的开放格式，支持配额受限时逐文库处理与恢复。不用于 GEO series matrix、logcounts 或下游统计分析。
---

# Download GEO Assay

先读 [执行关卡](references/gates.md)。按 GSM/文库验收，测序以 run（如 SRR）为下载单元。每个文库必须覆盖全部成员，不能把 GSM 自动等同于生物学样本。

## 选择交付目标

| 用户目标 | 存储策略 | 完成条件 |
|---|---|---|
| 只取原始文件 | Mode A，保留 raw | 验证文件完整性、来源和样本归属，交付 raw 与证据，跳过转换、产物审计和释放 |
| 标准产物并保留原料 | Mode A，保留 raw | 完成上述验证，再转换、审计并发布独立样本包 |
| 标准产物并滚动释放 | Mode B，需事先明确授权 | 通过同样的转换、审计和发布关卡，再按[存储策略](references/storage-policy.md)逐文库释放 |

未确定目标或 raw 去留时保留 `pending`，可规划和探测，下载前须确认。禁止以空间紧张、审计通过或脚本参数代替删除授权。

## 建项和分流

1. 新项目用 `scripts/scaffold_project.py`。长任务使用项目 Pixi 环境。续跑沿用项目脚本和能力表快照，不自动迁移、不热改活动脚本。
2. 所有外网请求（含元数据、HEAD、AWS 和预取）使用指定 HTTP(S) 代理，仅本机通信可绕过。代理不可用或工具无法强制使用时暂停，禁止直连或记录凭据。
3. 按[元数据发现](references/metadata-discovery.md)采集必要字段，运行 `detect_assay.py`。混合 GSE 按 workflow 和 modality 分开执行。路由和校验须实际读取 `assay_capability.yaml` 和 `source_capability.yaml`，只加载当前技术和来源对应的文档。
4. 自动探测参考、工具、read length、endpoint、配额与剩余空间。仅确认无法推导且影响结果的选择，包括交付物、raw 去留、预算、指定来源、Lite 和自动恢复授权。用 `record_storage_policy.py` 按 assay/modality 登记。配置和证据字段按需查[状态表](references/manifest-schema.md)。

| 技术 | 处理规则 |
|---|---|
| [bulk RNA-seq](references/assays/bulk-rnaseq.md) | 转换时用 STAR，保留 GeneCounts 三列。链方向未知写 `unknown/pending`，不得推定为 unstranded |
| [sc/snRNA-seq](references/assays/scrna.md) | 转换前确认 barcode/UMI/cDNA、参考和计数策略。复杂结构查 [STARsolo](references/starsolo-read-geometry.md) |
| [表达或甲基化芯片](references/assays/array.md) | CEL/IDAT 默认仅取 raw。明确指定可审计产物后才可转换，芯片矩阵的释放策略在分流后登记 |
| [ATAC、ChIP、miRNA 等](references/assays/raw-only-seq.md) | 仅取 raw，禁止 Mode B |

## 来源与执行

- **测序**按 [NGDC/GSA](references/sources/ngdc.md)、[ENA](references/sources/ena.md) 或 [NCBI SRA](references/sources/ncbi-sra.md) 探测候选。用 `select_sources.py` 排除产物不兼容、文件角色不明或校验元数据不足的对象，记录 `selection_reason`。用户限定来源时无合格对象即停止。自动模式先按保真度再选 endpoint，NGDC 镜像偏好仅在自动模式生效。
- **[GEO 附件与平台](references/sources/geo-supplement.md)** 使用 `download_geo_supplement.py` 和按需的 `download_geo_platform.py`。CEL/IDAT 不走测序队列。
- 分开记录 provenance 和 transport。Phred 分布不能证明作者提交。SRA Lite 必须显式获准并标记 `SIMPLIFIED`。ODP HEAD 返回 000、TLS 错误或超时须用 AWS 复核精确对象，存在则下载完整归档。
- 按[峰值预算](references/download-quota.md)检查项目、working/temporary、用户 quota 和文件系统的最严限制，运行中共享预算并留足余量。测序先用 `audit_manifest.py` 预检，再按[队列说明](references/queue-execution.md)运行 `run_queue.py`。需要标准矩阵时下载前备好经审核的 `--convert-script`。
- 先验证一个 GSM/文库，再启动剩余队列。Mode B 须先验证逐文库释放才能 tmux 脱钩。失败单元保留原料并按[恢复手册](references/recovery-playbook.md)处理。watchdog 默认仅监测，自动恢复须显式授权、持久预算和新进展。重试预算仅经人工归档恢复，`--clear-error` 不清零。

## 转换与验收

仅转换任务读取[开放格式交付](references/open-delivery.md)。逐文库核对全部输入，转换前用 `artifact_integrity.py --gsm` 保存指纹。转换后用 `audit_processed_outputs.py --gsm` 全量审计内容、样本覆盖、输入映射与 provenance，再用 `publish_sample.py --gsm` 原子发布。交付 Matrix Market、TSV/TSV.gz、JSON 与校验和，独立于分析软件及其对象格式。

仅 Mode B 在确认授权、当前产物和正式包与审计指纹一致后，才由 `apply_storage_policy.py --gsm ... --confirm-delete` 持久化释放证据并删除对应 raw。中断、成员缺失、仅结构检查或任一证据不足均不得交付、报完成或删除。

按交付目标逐一核对全部预期 GSM。pilot 成功或退出码 0 不代表全集完成。每个 GSE 生成一份中文 `reports/report.html`，保留 TSV/JSON 证据。止于原始文件或标准分析输入，不执行 RMA、差异分析、富集或生物学解释。
