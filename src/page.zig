const std = @import("std");

pub const page_size = 4096;

pub const PageMapping = struct {
    physical: *[page_size]u8,
    virtual: *[page_size]u8,
};

fn constructPageTable(maps: []PageMapping) !void {
}
