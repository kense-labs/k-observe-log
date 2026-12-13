import std;
import observe_log from "..";
import os;

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    let line = "{\"level\":\"i\",\"request_id\":1,\"message\":\"m\"}\n";
    for i in 91 { var l = observe_log::Log { limit: i, .. }; let a = observe_log::emit(l, "i", 1, "m"); let b = observe_log::emit(l, "i", 1, "m");
        law(i, i >= line.len, a, b == (i >= 2 * line.len) && l.data.len == min(2, i / line.len) * line.len); }

    var idx = 91;
    // 91..106 (16): level_parse & level_name.
    let lnames = ["trace", "debug", "info", "warn", "error", "fatal", "WARNING", "panic", "dpanic", "Info", "", "bad", "trace2", "err", "0", "debug "];
    let lwant = [0, 1, 2, 3, 4, 5, 3, 5, 5, 2, -1, -1, -1, -1, -1, -1];
    for i in 16 {
        let got = observe_log::level_parse(lnames[i]);
        let post = if lwant[i] >= 0 { observe_log::level_name(got) != "unknown" } else { got == -1 };
        law(idx, lwant[i] >= 0, got == lwant[i] && got >= 0, post); idx += 1;
    }

    // 107..122 (16): vmodule_parse & effective_verbosity.
    let specs = [
        "etcd=4,spegel*=2,*=1", "", "kube=0", "a*=10",
        "bad", "=1", "a=11", "a=-1", "a**=2", "a=x", "a b=1", "etcd=2,",
        "etcd=3,kube=1", "api*=5", "*=0", "a.b_c=2",
    ];
    let svalid = [true, true, true, true, false, false, false, false, false, false, false, false, true, true, true, true];
    for i in 16 {
        var c = observe_log::LogConfig { verbosity: 7, .. };
        let ok = observe_log::vmodule_parse(specs[i], c);
        let post = if i == 0 { observe_log::effective_verbosity(c, "etcd") == 4 && observe_log::effective_verbosity(c, "spegel-x") == 2 && observe_log::effective_verbosity(c, "z") == 1 }
            else if i == 1 { observe_log::effective_verbosity(c, "any") == 7 }
            else if !svalid[i] { c.vmodule_count == 0 }
            else { true };
        law(idx, svalid[i], ok, post); idx += 1;
    }

    // 123..154 (32): should_emit across severity x v_level x vmodule override.
    var vcfg = observe_log::LogConfig { min_level: 2, verbosity: 1, .. };
    assert(observe_log::vmodule_parse("etcd=3", vcfg));
    let sevs = [1, 2, 3, 4];
    let vlvls = [0, 1, 2, 4];
    for m in 2 { for si in 4 { for vi in 4 {
        let lname = if m == 0 { "etcd" } else { "kube" };
        let got = observe_log::should_emit(vcfg, lname, sevs[si], vlvls[vi]);
        let lim = if m == 0 { 3 } else { 1 };
        let want = sevs[si] >= 2 && vlvls[vi] <= lim;
        law(idx, want, got, true); idx += 1;
    } } }

    // 155..170 (16): logger_child chaining & validation.
    let parents = ["", "k3s", "k3s/agent", "k3s"];
    let children = ["etcd", "a/b", "", "bad name"];
    for pi in 4 { for ci in 4 {
        var out = str("");
        let ok = observe_log::logger_child(parents[pi], children[ci], out);
        let want = ci == 0;
        let post = if want { if pi == 0 { out[..] == "etcd" } else { ends_with(out, "/etcd") } } else { out.len == 0 };
        law(idx, want, ok, post); idx += 1;
    } }

    // 171..218 (48): encode_record across 3 formats x 2 redact x 4 keys x 2 values.
    let fkeys = ["node", "token", "Authorization", "password"];
    let fvals = ["plainval", "Bearer tok.secret123"];
    for fmt in 3 { for rd in 2 { for ki in 4 { for vi in 2 {
        let c = observe_log::LogConfig { min_level: 2, verbosity: 2, format: fmt, redact: rd == 1, .. };
        let f = [observe_log::Field { key: fkeys[ki], val: fvals[vi] }];
        var out = str("");
        let rc = observe_log::encode_record(c, "2026-12-13T00:00:00Z", "k3s", 2, 0, "hello", f, out);
        let should_mask = rd == 1 && (ki > 0 || vi == 1);
        let leaked = find(out, "plainval") >= 0 && ki > 0 && rd == 1;
        let leaked_b = find(out, "secret123") >= 0 && rd == 1;
        let has_redacted = find(out, "[REDACTED]") >= 0;
        let post = !leaked && !leaked_b && (has_redacted == should_mask) && ends_with(out, "\n");
        law(idx, true, rc == 1, post); idx += 1;
    } } } }

    // 219..250 (32): write_record bounded buffer admission, dropped accounting, closed rejection.
    let c0 = observe_log::LogConfig { min_level: 2, verbosity: 0, format: 0, redact: true, .. };
    var sample = str("");
    assert(observe_log::encode_record(c0, "2026-12-13T00:00:00Z", "k3s", 2, 0, "hi", [], sample) == 1);
    for closed_i in 2 { for lim_i in 4 { for sev_i in 4 {
        let sev = sev_i + 1; // 1=debug(filtered), 2=info, 3=warn, 4=error
        let need = sample.len + (if sev == 4 { 1 } else { 0 });
        let lim = if lim_i == 0 { 0 } else if lim_i == 1 { need - 1 } else if lim_i == 2 { need } else { need * 2 };
        var lg = observe_log::Log { limit: lim, closed: closed_i == 1, .. };
        var drop: i64 = 0;
        let rc = observe_log::write_record(lg, c0, "2026-12-13T00:00:00Z", "k3s", sev, 0, "hi", [], drop);
        var want_rc: i64 = 1;
        if closed_i == 1 { want_rc = -2; }
        else if sev < 2 { want_rc = 0; }
        else if lim < need { want_rc = -2; }
        let want_drop: i64 = if want_rc == -2 { 1 } else { 0 };
        let post = drop == want_drop && (if want_rc == 1 { lg.data.len == need } else { lg.data.len == 0 });
        law(idx, true, rc == want_rc, post); idx += 1;
    } } }
}
