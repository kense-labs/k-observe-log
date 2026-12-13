# 结构化日志接口草案

建议导入名为 `observe_log`。以下为讨论用伪签名，未承诺 K ABI。

```text
emit(level, fields)
flush(deadline)
close()
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 带时间戳事件，首个夹具使用「记录两条带 request_id 的事件并刷新」 |
| 成功 | 返回记录及统计结果，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。缓冲满时公开拒收或丢弃统计 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |

## 结构化日志栈（logrus / logr / zap / klog / ipfs go-log）

- 严重级别与解析：`0=trace`、`1=debug`、`2=info`、`3=warn`、`4=error`、`5=fatal`；`level_parse` 支持 `warning`、`panic`/`dpanic` 别名。
- `LogConfig` 与分级门控：`vmodule_parse` 解析 `klog --vmodule=pattern=level,...`（支持 `*` 通配），`effective_verbosity` 与 `should_emit` 同时核对严重级别与 `-v`/`logr.V(level)` 详细度。`logger_child` 支持 `logr.WithName` / `zap.Named` 层级命名（`/` 分隔）。
- 多格式编码与敏感信息脱敏：`encode_record` 支持 `0=JSON`（zap / logrus JSON）、`1=LOGFMT`（logrus TextFormatter）与 `2=KLOG`（`I`/`W`/`E` 头部格式）；当 `redact=true` 时对 `token`、`secret`、`password`、`authorization`、`cookie`、`apikey`/`api_key`、`private_key`、`credential` 键及值内的 `Bearer ...` / `K10...::...` 凭据统一替换为 `[REDACTED]`。
- 有界原子写入：`write_record` 在剩余缓冲不足时整条拒收并递增 `dropped_count`，绝不写入半截日志行。
