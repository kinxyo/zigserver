const std = @import("std");

pub fn handle_root(alloc: std.mem.Allocator, req: *std.http.Server.Request) void {
    const str = createJson(alloc) catch |e| {
        std.debug.print("couldn't create json: {}\n", .{e});
        return;
    };
    defer alloc.free(str);

    req.respond(str, .{}) catch |e| {
        std.debug.print("server couldn't respond for some reason: {}\n", .{e});
        return;
    };
}

fn createJson(alloc: std.mem.Allocator) ![]const u8 {
    var obj: std.json.ObjectMap = .init(alloc);
    defer obj.deinit();

    try obj.put("Status", .{ .string = "Healthy!" });
    try obj.put("Message", .{ .string = "Yeah" });

    const json: std.json.Value = .{ .object = obj };

    return try std.json.Stringify.valueAlloc(alloc, json, .{ .whitespace = .indent_2 });
}
