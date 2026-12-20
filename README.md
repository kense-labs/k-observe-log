# k-observe-log

K0821 · 结构化日志 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

将结构化事件写入有界缓冲并按截止时间刷新或关闭；新增面向 logrus、logr、zap、klog/v2 与 ipfs/go-log 的严重级别解析、-v 与 --vmodule 子系统详细度过滤、层级 logger 命名、JSON/logfmt/klog 三格式编码、敏感键及 Bearer/K10 凭据脱敏与满缓冲丢弃计数。未覆盖异步后台刷盘、文件轮转（另见 k-fs-rotate）或分布式日志采集。

## 架构与安装

公开接口与实现位于 [`observe_log.k`](observe_log.k)。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import observe_log;`：

```sh
k add kense-labs/k-observe-log --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](observe_log.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：保留原 91 项字节预算判据，新增 16 项级别解析、16 项 vmodule 解析与匹配、32 项严重度/详细度门控、16 项层级命名、48 项三格式编码与敏感脱敏及 32 项有界写入与丢弃计数判据，共 251 项。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
