namespace observe_log;

import std;
import os;
import json;

root struct Log { data: u8[>..<] = [], limit: i64, closed: bool = false }
fn emit(l: Log&, level: const u8[:], request: i64, message: const u8[:]) -> bool {
    if l.closed { return false; }
    var line = str("{\"level\":"); json::format_string(line, level); format(line, ",\"request_id\":", request, ",\"message\":"); json::format_string(line, message); line.append("}\n");
    if line.len > l.limit - l.data.len { return false; } l.data.append(line); return true;
}
fn flush(l: Log&, out: u8[>..]&, deadline: i64) -> bool {
    if l.closed || clock_ns() > deadline { return false; }
    out.append(l.data); l.data.resize(0); return true;
}
fn close(l: Log&, out: u8[>..]&, deadline: i64) -> bool {
    if !flush(l, out, deadline) { return false; } l.closed = true; return true;
}
