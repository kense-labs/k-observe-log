# 有限域契约验证

- 实现提交 `8005fb84c55778b40f396168aff41feca85c9450`，工具 `k v0.2.2-1-gad64ed9-dirty (runtime 2f7840622c2e)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为将带级别、请求标识和消息的结构化事件写入有界 JSONL 缓冲；按截止时间刷新或关闭。
- [独立判据及枚举](model.k) 生成 91 个观察值，期望为真的有 48 个，为假的有 43 个。
- 输入边界为两个预置事件在 0..90 字节预算下逐条尝试提交；核对拒绝前后缓冲。
- 契约文件 SHA-256 为 `3d1b2a98306f0da611d9d2a6b710225405a58890e3cc390e30fbb3c32a529662`。

## 结果

```text
states: 181 generated, 91 distinct, 0 left on queue, depth 2
actions (times enabled): Done=90 Evaluate=90
VERDICT: PASS
states: 183 generated, 92 distinct, 0 left on queue, depth 2
actions (times enabled): Done=91 Evaluate=91
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `    if line.len > l.limit - l.data.len { return false; } l.data.append(line); return true;` 改为 `    if line.len >= l.limit - l.data.len { return false; } l.data.append(line); return true;` 后，第 43 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
