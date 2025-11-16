const std = @import("std");

pub fn getList(alloc: std.mem.Allocator, req: *std.http.Server.Request) void {
    _ = alloc;
    return req.respond("List fetched!", .{}) catch |e| {
        std.debug.print("couldn't response: {}\n", .{e});
        return;
    };
}
