# k-observe-log

K 语言的结构化日志库。**实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

将结构化事件写入有界缓冲并按截止时间刷新或关闭；新增面向 `logrus`、`logr`、`zap`、`klog/v2` 与 `ipfs/go-log` 的严重级别解析、`-v` 与 `--vmodule` 子系统详细度过滤、层级 logger 命名、JSON/logfmt/klog 三格式编码、敏感键及 `Bearer`/`K10` 凭据脱敏与满缓冲丢弃计数。未覆盖异步后台刷盘、文件轮转（另见 `k-fs-rotate`）或分布式日志采集。

## 使用

```k
import observe_log from "kense-labs/k-observe-log@main";
```

[实际接口](observe_log.k) · [端到端调用示例](tests/e2e.k) · [有限域验证与反例](verification/README.md)

```sh
k run tests/e2e.k
k run verification/model.k
```

验证域为保留原 91 项字节预算判据，新增 16 项级别解析、16 项 `vmodule` 解析与匹配、32 项严重度/详细度门控、16 项层级命名、48 项三格式编码与敏感脱敏及 32 项有界写入与丢弃计数判据，共 251 项。 [原始设计](DESIGN.md)、[接口提案](API.md)与[验收规划](ACCEPTANCE.md)用于追踪后续工作，未覆盖的能力不计为已实现。
