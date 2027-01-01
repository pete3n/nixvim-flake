const std = @import("std");

pub fn main() void {
    // A var, not a const: Zig keeps no storage for a constant known at
    // compile time, so a debugger would have no `answer` to show.
    var answer: i32 = 42;
    _ = &answer;
    std.debug.print("{d}\n", .{answer});
}
