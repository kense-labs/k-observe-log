# 有限域契约验证

- 实现提交 `437d3a4a6796c11bc525c45de7e59043bc796c24`，工具 `k v0.2.2-1-gad64ed9-dirty (runtime 2f7840622c2e)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为将结构化事件写入有界缓冲并按截止时间刷新或关闭；新增面向 logrus、logr、zap、klog/v2 与 ipfs/go-log 的严重级别解析、-v 与 --vmodule 子系统详细度过滤、层级 logger 命名、JSON/logfmt/klog 三格式编码、敏感键及 Bearer/K10 凭据脱敏与满缓冲丢弃计数。未覆盖异步后台刷盘、文件轮转（另见 k-fs-rotate）或分布式日志采集。
- [独立判据及枚举](model.k) 生成 251 个观察值，期望为真的有 165 个，为假的有 86 个。
- 输入边界为保留原 91 项字节预算判据，新增 16 项级别解析、16 项 vmodule 解析与匹配、32 项严重度/详细度门控、16 项层级命名、48 项三格式编码与敏感脱敏及 32 项有界写入与丢弃计数判据，共 251 项。
- 契约文件 SHA-256 为 `169fe10c1a8791245fec8888cd24af7094ad772c2ea17d9d7471ef699694c341`。

## 结果

```text
states: 501 generated, 251 distinct, 0 left on queue, depth 2
actions (times enabled): Done=250 Evaluate=250
VERDICT: PASS
states: 503 generated, 252 distinct, 0 left on queue, depth 2
actions (times enabled): Done=251 Evaluate=251
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `        let masked = cfg.redact && is_sensitive_key(f.key);` 改为 `        let masked = false && cfg.redact && is_sensitive_key(f.key);` 后，第 181 号观察值出现反例。预期 1，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
