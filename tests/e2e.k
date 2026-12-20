import std;
import observe_log from "..";
import os;

fn main() {
    var l = observe_log::Log { limit: 1024, .. }; var out: u8[>..] = []; assert(observe_log::emit(l, "info", 5, "a\nb") && observe_log::emit(l, "warn", 6, "c")); assert(!observe_log::flush(l, out, 0) && out.len == 0);
    assert(observe_log::close(l, out, clock_ns() + 1000000000)); assert(split(out, '\n').len == 3 && find(out, "\"request_id\":5") >= 0 && !observe_log::emit(l, "x", 1, ""));

    // Structured logging stack checks (logrus/logr/zap/klog/go-log + redaction).
    assert(observe_log::level_parse("warning") == 3 && observe_log::level_parse("dpanic") == 5 && observe_log::level_parse("nope") == -1);
    var cfg = observe_log::LogConfig { min_level: 2, verbosity: 0, format: 0, redact: true, .. };
    assert(observe_log::vmodule_parse("etcd=4,spegel*=2,*=1", cfg));
    assert(observe_log::effective_verbosity(cfg, "etcd") == 4);
    assert(observe_log::effective_verbosity(cfg, "spegel-p2p") == 2);
    assert(observe_log::effective_verbosity(cfg, "other") == 1);
    var child = str("");
    assert(observe_log::logger_child("k3s", "etcd", child) && child[..] == "k3s/etcd");
    let flds = [
        observe_log::Field { key: "node", val: "worker-1" },
        observe_log::Field { key: "token", val: "supersecret" },
        observe_log::Field { key: "header", val: "Bearer abcdef.0123456789abcdef" },
    ];
    for fmt in 3 {
        cfg.format = fmt;
        var enc = str("");
        assert(observe_log::encode_record(cfg, "2026-12-13T00:00:00Z", "etcd", 2, 3, "joined", flds, enc) == 1);
        assert(find(enc, "supersecret") < 0 && find(enc, "0123456789abcdef") < 0 && find(enc, "[REDACTED]") >= 0 && find(enc, "worker-1") >= 0);
    }
    var buf = observe_log::Log { limit: 80, .. };
    var dropped: i64 = 0;
    cfg.format = 0;
    assert(observe_log::write_record(buf, cfg, "2026-12-13T00:00:00Z", "etcd", 2, 0, "short", [], dropped) == 1 && dropped == 0);
    assert(observe_log::write_record(buf, cfg, "2026-12-13T00:00:00Z", "etcd", 2, 0, "too long for remaining buffer", flds, dropped) == -2 && dropped == 1);
    assert(observe_log::level_name(3) == "warn" && observe_log::level_name(4) == "error" && observe_log::level_name(5) == "fatal" && observe_log::level_name(99) == "unknown");
    var cfg2 = observe_log::LogConfig { min_level: 1, verbosity: 2, format: 2, redact: false, .. };
    assert(observe_log::effective_verbosity(cfg2, "any") == 2);
    for lv in [3, 4, 5] { var ke = str(""); assert(observe_log::encode_record(cfg2, "2026-12-13T00:00:00Z", "k", lv, 0, "m", [], ke) == 1); }
    cfg2.format = 1; var lfe = str("");
    assert(observe_log::encode_record(cfg2, "2026-12-13T00:00:00Z", "k", 3, 0, "m", [observe_log::Field { key: "msg", val: "hello world" }], lfe) == 1);
    print("E2E OK");
}
