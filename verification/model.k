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
}
