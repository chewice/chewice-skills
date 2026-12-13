# 存储策略与 raw release

`storage_policy.tsv` 按 assay/modality 记录最终产物、raw 去留、来源偏好、Lite 授权和确认时间。scaffold 可没有该文件；在下载前必须用 `record_storage_policy.py` 写入真实选择。

Mode A 始终保留 raw，包括需要转换的任务。仅获前置授权的 Mode B 逐 GSM/文库释放。先校验全部成员并记录输入指纹，再转换、审计和发布正式样本包。释放脚本复核当前文件指纹和授权，在删除前持久化 `reports/storage_release.tsv` 和逐文件 journal，只处理当前单元。

以下示例仅适用于已授权的 Mode B 测序转换。芯片的第一条命令须额外传入 `--manifest metadata/assay_routing.tsv`，详见[芯片说明](assays/array.md)。

```bash
python scripts/audit_processed_outputs.py --root . --gsm GSM...
python scripts/publish_sample.py --root . --gsm GSM...
python scripts/apply_storage_policy.py --root . --gsm GSM... --confirm-delete
```

任一门失败均保留 raw。raw-only assay，以及未指定可审计转换产品的 CEL/IDAT，不具备删除资格。完整不变量见 `gates.md`。

转换前还须运行 `artifact_integrity.py` 保存输入指纹。历史 PASS、仅结构检查、缺正式样本包均不允许释放；逐文件删除 journal 支持中断恢复。
