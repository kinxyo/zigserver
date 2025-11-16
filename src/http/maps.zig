const std = @import("std");

pub const RouteFn = *const fn (std.mem.Allocator, *std.http.Server.Request) void;
pub const routeMap = std.StringHashMap(RouteFn);

const MethodContext = struct {
    pub fn hash(self: @This(), method: std.http.Method) u64 {
        _ = self;
        return std.hash_map.hashString(@tagName(method));
    }

    pub fn eql(self: @This(), a: std.http.Method, b: std.http.Method) bool {
        _ = self;
        return a == b;
    }
};

pub const methodMap = std.HashMap(std.http.Method, routeMap, MethodContext, std.hash_map.default_max_load_percentage);
