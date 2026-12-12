# k-observe-log

K 语言的结构化日志库。**实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

将带级别、请求标识和消息的结构化事件写入有界 JSONL 缓冲；按截止时间刷新或关闭。

## 使用

```k
import observe_log from "kense-labs/k-observe-log@main";
```

[实际接口](observe_log.k) · [端到端调用示例](tests/e2e.k) · [有限域验证与反例](verification/README.md)

```sh
k run tests/e2e.k
k run verification/model.k
```

验证域为两个预置事件在 0..90 字节预算下逐条尝试提交；核对拒绝前后缓冲。 [原始设计](DESIGN.md)、[接口提案](API.md)与[验收规划](ACCEPTANCE.md)用于追踪后续工作，未覆盖的能力不计为已实现。
