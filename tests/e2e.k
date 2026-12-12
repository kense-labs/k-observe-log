import std;
import observe_log from "..";
import os;

fn main() {
    var l = observe_log::Log { limit: 1024, .. }; var out: u8[>..] = []; assert(observe_log::emit(l, "info", 5, "a\nb") && observe_log::emit(l, "warn", 6, "c")); assert(!observe_log::flush(l, out, 0) && out.len == 0);
    assert(observe_log::close(l, out, clock_ns() + 1000000000)); assert(split(out, '\n').len == 3 && find(out, "\"request_id\":5") >= 0 && !observe_log::emit(l, "x", 1, ""));
    print("E2E OK");
}
