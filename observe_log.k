namespace observe_log;

import std;
import os;
import json;

root struct Log { data: u8[>..<] = [], limit: i64, closed: bool = false }
inline fn emit(l: Log&, level: const u8[:], request: i64, message: const u8[:]) -> bool {
    if l.closed { return false; }
    var line = str("{\"level\":"); json::format_string(line, level); format(line, ",\"request_id\":", request, ",\"message\":"); json::format_string(line, message); line.append("}\n");
    if line.len > l.limit - l.data.len { return false; } l.data.append(line); return true;
}
inline fn flush(l: Log&, out: u8[>..]&, deadline: i64) -> bool {
    if l.closed || clock_ns() > deadline { return false; }
    out.append(l.data); l.data.resize(0); return true;
}
inline fn close(l: Log&, out: u8[>..]&, deadline: i64) -> bool {
    if !flush(l, out, deadline) { return false; } l.closed = true; return true;
}

// Structured logging stack covering logrus, logr, zap, klog/v2, and ipfs/go-log.
struct Field {
    key: u8[..64]  = "",
    val: u8[..256] = "",
}
struct VModule {
    pattern: u8[..64] = "",
    level:   i64      = 0,
}
// format: 0=JSON (zap/logrus JSON), 1=LOGFMT (logrus text), 2=KLOG (klog/v2).
struct LogConfig {
    min_level:     i64         = 2,
    verbosity:     i64         = 0,
    format:        i64         = 0,
    redact:        bool        = true,
    vmodule_count: i64         = 0,
    vmodules:      VModule[16] = [VModule { .. }; 16],
}
inline fn ascii_lower(c: u8) -> u8 {
    return if c >= 'A' && c <= 'Z' { c + 32 } else { c };
}
inline fn eq_ci(a: const u8[:], b: const u8[:]) -> bool {
    if a.len != b.len { return false; }
    for i in a.len { if ascii_lower(a[i]) != ascii_lower(b[i]) { return false; } }
    return true;
}
inline fn level_parse(name: const u8[:]) -> i64 {
    if eq_ci(name, "trace") { return 0; }
    if eq_ci(name, "debug") { return 1; }
    if eq_ci(name, "info") { return 2; }
    if eq_ci(name, "warn") || eq_ci(name, "warning") { return 3; }
    if eq_ci(name, "error") { return 4; }
    if eq_ci(name, "fatal") || eq_ci(name, "panic") || eq_ci(name, "dpanic") { return 5; }
    return -1;
}
inline fn level_name(lvl: i64) -> const u8[:] {
    if lvl == 0 { return "trace"; }
    if lvl == 1 { return "debug"; }
    if lvl == 2 { return "info"; }
    if lvl == 3 { return "warn"; }
    if lvl == 4 { return "error"; }
    if lvl == 5 { return "fatal"; }
    return "unknown";
}
inline fn klog_prefix(lvl: i64) -> u8 {
    if lvl <= 2 { return 'I'; }
    if lvl == 3 { return 'W'; }
    if lvl == 4 { return 'E'; }
    return 'F';
}
inline fn pattern_valid(p: const u8[:]) -> bool {
    if p.len == 0 || p.len > 64 { return false; }
    var stars = 0;
    for c in p {
        if c == '*' { stars += 1; if stars > 1 { return false; } continue; }
        if !((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.' || c == '/') { return false; }
    }
    return true;
}
fn pattern_match(pat: const u8[:], name: const u8[:]) -> bool {
    if pat == "*" { return true; }
    var star = -1;
    for i in pat.len { if pat[i] == '*' { star = i; break; } }
    if star < 0 { return pat == name; }
    let pre = pat[..star];
    let suf = pat[star + 1..];
    return name.len >= pre.len + suf.len && starts_with(name, pre) && ends_with(name, suf);
}
fn vmodule_parse(spec: const u8[:], cfg: LogConfig&) -> bool {
    if spec.len == 0 { cfg.vmodule_count = 0; return true; }
    var staged: VModule[16] = [VModule { .. }; 16];
    var count = 0;
    for item in split(spec, ',') {
        if count >= 16 { return false; }
        let pat, val, ok = split_once(item, '=');
        if !ok || !pattern_valid(pat) || val.len == 0 { return false; }
        let n, nok = parse_int(val);
        if !nok || n < 0 || n > 10 { return false; }
        staged[count] = VModule { pattern: pat, level: n };
        count += 1;
    }
    for i in count { cfg.vmodules[i] = staged[i]; }
    cfg.vmodule_count = count;
    return true;
}
fn effective_verbosity(cfg: const LogConfig&, logger_name: const u8[:]) -> i64 {
    for i in cfg.vmodule_count {
        if pattern_match(cfg.vmodules[i].pattern, logger_name) { return cfg.vmodules[i].level; }
    }
    return cfg.verbosity;
}
inline fn should_emit(cfg: const LogConfig&, logger_name: const u8[:], severity: i64, v_level: i64) -> bool {
    if severity < 0 || severity > 5 || v_level < 0 || v_level > 10 { return false; }
    if severity < cfg.min_level { return false; }
    return v_level <= effective_verbosity(cfg, logger_name);
}
inline fn logger_child(parent: const u8[:], name: const u8[:], out: u8[>..]&) -> bool {
    if out.len != 0 || name.len == 0 || name.len > 64 { return false; }
    for c in name { if c <= 32 || c == 127 || c == '/' { return false; } }
    if parent.len == 0 { out.append(name); return true; }
    if parent.len + 1 + name.len > 128 { return false; }
    out.append(parent); out.push('/'); out.append(name);
    return true;
}
inline fn is_sensitive_key(key: const u8[:]) -> bool {
    return eq_ci(key, "token") || eq_ci(key, "secret") || eq_ci(key, "password")
        || eq_ci(key, "authorization") || eq_ci(key, "cookie")
        || eq_ci(key, "apikey") || eq_ci(key, "api_key")
        || eq_ci(key, "private_key") || eq_ci(key, "credential");
}
fn redact_value(val: const u8[:], out: u8[>..]&) {
    if starts_with(val, "Bearer ") || starts_with(val, "bearer ") || (starts_with(val, "K10") && find(val, "::") >= 0) {
        out.append("[REDACTED]");
        return;
    }
    out.append(val);
}
inline fn safe_field_key(key: const u8[:]) -> bool {
    if key.len == 0 || key.len > 64 { return false; }
    for c in key {
        if !((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '-' || c == '.') { return false; }
    }
    return true;
}
fn logfmt_append(out: u8[>..]&, val: const u8[:]) {
    var quote = val.len == 0;
    for c in val { if c <= 32 || c == '"' || c == '=' || c == '\\' || c >= 127 { quote = true; break; } }
    if !quote { out.append(val); return; }
    json::format_string(out, val);
}
inline fn format_field_val(cfg: const LogConfig&, f: const Field&, out: u8[>..]&) {
    let masked = cfg.redact && is_sensitive_key(f.key);
    if masked { out.append("[REDACTED]"); return; }
    if cfg.redact { redact_value(f.val, out); } else { out.append(f.val); }
}
// Returns: 0=filtered, 1=encoded, -1=invalid.
inline fn encode_record(
    cfg:      const LogConfig&, ts: const u8[:], logger_name: const u8[:],
    severity: i64, v_level: i64, msg: const u8[:], fields: const Field[:],
    out:      u8[>..]&,
) -> i64 {
    if cfg.format < 0 || cfg.format > 2 || severity < 0 || severity > 5 || v_level < 0 || v_level > 10 || fields.len > 32 { return -1; }
    if ts.len == 0 || ts.len > 64 || logger_name.len > 128 { return -1; }
    for f in fields { if !safe_field_key(f.key) { return -1; } }
    if !should_emit(cfg, logger_name, severity, v_level) { return 0; }
    var line = str("");
    var clean_msg = str("");
    if cfg.redact { redact_value(msg, clean_msg); } else { clean_msg.append(msg); }
    if cfg.format == 0 {
        line.append("{\"ts\":"); json::format_string(line, ts);
        line.append(",\"level\":"); json::format_string(line, level_name(severity));
        if logger_name.len > 0 { line.append(",\"logger\":"); json::format_string(line, logger_name); }
        line.append(",\"msg\":"); json::format_string(line, clean_msg);
        for f in fields {
            line.push(','); json::format_string(line, f.key); line.push(':');
            var clean = str(""); format_field_val(cfg, f, clean);
            json::format_string(line, clean);
        }
        line.append("}\n");
    } else if cfg.format == 1 {
        line.append("time="); logfmt_append(line, ts);
        line.append(" level="); line.append(level_name(severity));
        if logger_name.len > 0 { line.append(" logger="); logfmt_append(line, logger_name); }
        line.append(" msg="); logfmt_append(line, clean_msg);
        for f in fields {
            line.push(' '); line.append(f.key); line.push('=');
            var clean = str(""); format_field_val(cfg, f, clean);
            logfmt_append(line, clean);
        }
        line.push('\n');
    } else {
        line.push(klog_prefix(severity)); line.push(' ');
        line.append(ts); line.append(" v="); format(line, v_level);
        if logger_name.len > 0 { line.push(' '); line.append(logger_name); }
        line.append("] "); json::format_string(line, clean_msg);
        for f in fields {
            line.push(' '); line.append(f.key); line.push('=');
            var clean = str(""); format_field_val(cfg, f, clean);
            json::format_string(line, clean);
        }
        line.push('\n');
    }
    out.append(line);
    return 1;
}
inline fn write_record(
    l:        Log&, cfg: const LogConfig&, ts: const u8[:], logger_name: const u8[:],
    severity: i64, v_level: i64, msg: const u8[:], fields: const Field[:],
    dropped:  i64&,
) -> i64 {
    if l.closed { dropped += 1; return -2; }
    var line = str("");
    let rc = encode_record(cfg, ts, logger_name, severity, v_level, msg, fields, line);
    if rc <= 0 { return rc; }
    if line.len > l.limit - l.data.len { dropped += 1; return -2; }
    l.data.append(line);
    return 1;
}
