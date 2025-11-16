const std = @import("std");
const m = @import("http/maps.zig");

pub const Server = struct {
    alloc: std.mem.Allocator,
    routes: m.methodMap,

    pub fn init(alloc: std.mem.Allocator) !Server {
        return .{ .alloc = alloc, .routes = m.methodMap.init(alloc) };
    }

    pub fn start(self: *Server, host: []const u8, port: u16) !void {
        const addr = try std.net.Address.parseIp(host, port);
        var server = try addr.listen(.{ .reuse_address = true });
        defer server.deinit();

        std.debug.print("🚀 @ http://localhost:8000/\n", .{});

        while (true) {
            const conn = try server.accept();
            self.handle_connection(conn) catch |err| switch (err) {
                else => {
                    std.debug.print("server crashed: {}", .{err});
                    return;
                },
            };
        }
    }

    pub fn addRoute(self: *Server, method: std.http.Method, path: []const u8, handler: m.RouteFn) !void {
        var routes_map = self.routes.getPtr(method);
        if (routes_map == null) {
            try self.routes.put(method, m.routeMap.init(self.alloc));
            routes_map = self.routes.getPtr(method).?;
        }

        const owned_slice = try self.alloc.dupe(u8, path);
        try routes_map.?.put(owned_slice, handler);
    }

    pub fn deinit(self: *Server) void {
        var it = self.routes.iterator();
        while (it.next()) |map| {
            map.value_ptr.deinit();
        }
        self.routes.deinit();
    }

    pub fn handle_connection(self: *Server, connection: std.net.Server.Connection) !void {
        defer connection.stream.close();

        var recv_buffer: [8 * 1024]u8 = undefined;
        var send_buffer: [8 * 1024]u8 = undefined;
        var conn_reader = connection.stream.reader(&recv_buffer);
        var conn_writer = connection.stream.writer(&send_buffer);

        var server = std.http.Server.init(conn_reader.interface(), &conn_writer.interface);

        var req = try server.receiveHead();

        const path = req.head.target;
        const method = req.head.method;
        std.debug.print("{s} {s}\n", .{ @tagName(method), path });

        const route_tuple = self.routes.get(method);

        if (route_tuple) |rt| {
            const handler = rt.get(path);

            if (handler) |h| {
                h(self.alloc, &req);
                return;
            }
        }

        try handle_no_match(server.out, &req);
    }
};

fn handle_no_match(w: *std.Io.Writer, req: *std.http.Server.Request) !void {
    const method = req.head.method;

    const needs_content_length = (method == .POST or method == .PUT or method == .PATCH);
    const has_content_length = req.head.content_length != null or req.head.transfer_encoding != .none;

    if (needs_content_length and !has_content_length) {
        const response = "HTTP/1.1 411 Length Required\r\nContent-Length: 48\r\nConnection: close\r\n\r\nContent-Length header missing";
        try w.print(response, .{});
        try w.flush();
        return;
    }

    try req.respond("No such route!", .{ .status = .not_found });
}
