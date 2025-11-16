const std = @import("std");

const httpserver = @import("httpserver");
const h = @import("handlers/export.zig");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();

    var server: httpserver.Server = try .init(alloc);

    try server.route(.GET, "/ping", h.HandleRoot);
    try server.route(.GET, "/", h.GetList);

    try server.start("127.0.0.1", 8000);
}
