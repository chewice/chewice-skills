# Array 与甲基化芯片

- Affymetrix CEL、Illumina expression IDAT、methylation IDAT 默认是 raw-only 获取任务；本 Skill 不执行 RMA、归一化、差异分析或甲基化统计。
- platform 元数据优先请求最小范围的 GPL self/full、platform-only MINiML/SOFT 或官方 family 附件。最小端点失败后自动回退到官方 family SOFT/MINiML，再从中提取目标 GPL；不得把一次大文件事故泛化为全局禁用 `family.soft`。
- 记录 endpoint、范围、内容类型、大小、校验与 fallback 原因，避免把 HTML 错误页当平台文件。
- 建项时省略 raw 去留参数，默认保持 `pending`。表达芯片可指定 `intensity` 或 `intensity_matrix`，甲基化芯片可指定 `methylation_matrix`。这两种矩阵名可用于建项规划，不能在 scaffold 中直接授权删除。运行 `detect_assay.py` 后用 `record_storage_policy.py` 传入与路由一致的 `--assay-type`、`--modality`（`microarray` 或 `methylation`）、`--raw-file-type` 和 `--final-product`，按用户确认的选择记录 `--retain-raw-files`。混合项目分开登记。
- 转换脚本由项目准备，覆盖当前 GSM 的全部成员。文本矩阵须有唯一 `feature_id`/`probe_id`/`cpg_id`、当前 GSM 数值列和完整 conversion provenance。仅已授权的 Mode B 完成[审计和发布](../open-delivery.md)并满足[释放条件](../storage-policy.md)后才可释放原料。
- 芯片 GSM 没有 SRR。请在项目根目录运行 `python scripts/audit_processed_outputs.py --root . --manifest metadata/assay_routing.tsv --gsm GSM...`，按路由表定位待审计的芯片单元。附件原件及成员完整性仍由下载记录和转换前输入指纹证明。
