//! Compatibility helpers for Zig 0.15, 0.16 and 0.17+/0.18.
//!
//! Zig 0.15/0.16 represent type introspection payloads as arrays of field/param
//! structs, while 0.17+ uses parallel field_names/field_types/field_attrs
//! arrays and `attrs` structs. A few builtins were also renamed:
//!   - `@intFromEnum` / `@enumFromInt` -> `@backingInt` / `@fromBackingInt`
//!   - `Fn.is_var_args` -> `Fn.attrs.varargs`
//!   - pointer `is_volatile` / `is_allowzero` -> `attrs.@"volatile"` / `attrs.@"allowzero"`

const std = @import("std");
const builtin = @import("builtin");

pub const is_zig_15 = builtin.zig_version.minor <= 15;

/// True on Zig 0.15 and 0.16, which share the older type introspection layout.
pub const is_zig_16 = builtin.zig_version.minor <= 16;

/// Returns an uppercase copy of a comptime string.
pub inline fn upper(comptime s: []const u8) []const u8 {
    return comptime blk: {
        @setEvalBranchQuota(100000);
        var buf: [s.len]u8 = undefined;
        for (s, 0..) |c, i| buf[i] = std.ascii.toUpper(c);
        const final = buf;
        break :blk &final;
    };
}

/// Returns the field names of a struct type.
pub inline fn structFieldNames(comptime T: type) []const [:0]const u8 {
    if (is_zig_16) {
        return comptime blk: {
            const fields = @typeInfo(T).@"struct".fields;
            var names: [fields.len][:0]const u8 = undefined;
            for (fields, 0..) |f, i| names[i] = f.name;
            const final = names;
            break :blk &final;
        };
    } else {
        return @typeInfo(T).@"struct".field_names;
    }
}

/// Returns the default value of the struct field at `index`, if any.
pub inline fn structFieldDefaultValue(comptime T: type, comptime index: usize, comptime FieldType: type) ?FieldType {
    if (is_zig_16) {
        return @typeInfo(T).@"struct".fields[index].defaultValue();
    } else {
        return @typeInfo(T).@"struct".field_attrs[index].defaultValue(FieldType);
    }
}

/// Returns the field types of a struct type, parallel to `structFieldNames`.
pub inline fn structFieldTypes(comptime T: type) []const type {
    if (is_zig_16) {
        return comptime blk: {
            const fields = @typeInfo(T).@"struct".fields;
            var types: [fields.len]type = undefined;
            for (fields, 0..) |f, i| types[i] = f.type;
            const final = types;
            break :blk &final;
        };
    } else {
        return @typeInfo(T).@"struct".field_types;
    }
}

/// Returns the field names of a tagged union type.
pub inline fn unionFieldNames(comptime T: type) []const [:0]const u8 {
    if (is_zig_16) {
        return comptime blk: {
            const fields = @typeInfo(T).@"union".fields;
            var names: [fields.len][:0]const u8 = undefined;
            for (fields, 0..) |f, i| names[i] = f.name;
            const final = names;
            break :blk &final;
        };
    } else {
        return @typeInfo(T).@"union".field_names;
    }
}

/// Returns the field types of a tagged union type, parallel to `unionFieldNames`.
pub inline fn unionFieldTypes(comptime T: type) []const type {
    if (is_zig_16) {
        return comptime blk: {
            const fields = @typeInfo(T).@"union".fields;
            var types: [fields.len]type = undefined;
            for (fields, 0..) |f, i| types[i] = f.type;
            const final = types;
            break :blk &final;
        };
    } else {
        return @typeInfo(T).@"union".field_types;
    }
}

/// Returns the field names of an enum type.
pub inline fn enumFieldNames(comptime T: type) []const [:0]const u8 {
    if (is_zig_16) {
        return comptime blk: {
            const fields = @typeInfo(T).@"enum".fields;
            var names: [fields.len][:0]const u8 = undefined;
            for (fields, 0..) |f, i| names[i] = f.name;
            const final = names;
            break :blk &final;
        };
    } else {
        return @typeInfo(T).@"enum".field_names;
    }
}

/// Returns the field values of an enum type, parallel to `enumFieldNames`.
pub inline fn enumFieldValues(comptime T: type) []const comptime_int {
    if (is_zig_16) {
        return comptime blk: {
            const fields = @typeInfo(T).@"enum".fields;
            var values: [fields.len]comptime_int = undefined;
            for (fields, 0..) |f, i| values[i] = f.value;
            const final = values;
            break :blk &final;
        };
    } else {
        return @typeInfo(T).@"enum".field_values;
    }
}

/// Returns true if the function type info describes a variadic function.
pub inline fn fnIsVarArgs(comptime fn_info: anytype) bool {
    return if (is_zig_16) fn_info.is_var_args else fn_info.attrs.varargs;
}

/// Returns the parameter types of a function type info, as `?type` values
/// (null represents an `anytype` or otherwise generic parameter).
pub inline fn fnParamTypes(comptime fn_info: anytype) []const ?type {
    if (is_zig_16) {
        return comptime blk: {
            var types: [fn_info.params.len]?type = undefined;
            for (fn_info.params, 0..) |p, i| types[i] = p.type;
            const final = types;
            break :blk &final;
        };
    } else {
        return fn_info.param_types;
    }
}

/// Returns the parameter type at the given index of a function type info.
pub inline fn fnParamType(comptime fn_info: anytype, comptime index: usize) ?type {
    return if (is_zig_16) fn_info.params[index].type else fn_info.param_types[index];
}

/// Returns the number of parameters of a function type info.
pub inline fn fnParamCount(comptime fn_info: anytype) usize {
    return if (is_zig_16) fn_info.params.len else fn_info.param_types.len;
}

/// Returns true if the container type info has a packed layout.
pub inline fn containerIsPacked(comptime info: anytype) bool {
    // Zig master renamed the `packed` layout to `bitpack`. Comparing the
    // tag name avoids writing an enum literal whose quoting differs across
    // Zig versions (and would be rewritten differently by each `zig fmt`).
    return comptime std.mem.eql(u8, @tagName(info.layout), "packed") or
        std.mem.eql(u8, @tagName(info.layout), "bitpack");
}

/// Returns true if the pointer type info is volatile.
pub inline fn ptrIsVolatile(comptime ptr: anytype) bool {
    return if (is_zig_16) ptr.is_volatile else ptr.attrs.@"volatile";
}

/// Returns true if the pointer type info allows zero.
pub inline fn ptrIsAllowzero(comptime ptr: anytype) bool {
    return if (is_zig_16) ptr.is_allowzero else ptr.attrs.@"allowzero";
}

/// Converts an enum value to its backing integer.
///
/// Implemented by matching declared fields instead of using `@intFromEnum`
/// / `@backingInt`: the builtin was renamed in 0.17, and each Zig version's
/// formatter rewrites the name differently.
pub inline fn enumToBacking(value: anytype) @typeInfo(@TypeOf(value)).@"enum".tag_type {
    const E = @TypeOf(value);
    inline for (comptime enumFieldNames(E), comptime enumFieldValues(E)) |field_name, field_value| {
        if (value == @field(E, field_name)) return field_value;
    }
    unreachable;
}

/// Converts a backing integer to an enum value.
///
/// `std.enums.fromInt` hides the `@enumFromInt` / `@fromBackingInt` rename
/// from each Zig version's formatter.
pub inline fn enumFromBacking(comptime E: type, value: anytype) E {
    const Backing = @typeInfo(E).@"enum".tag_type;
    const backing: Backing = @intCast(value);
    return std.enums.fromInt(E, backing) orelse unreachable;
}

/// Duplicates a slice into newly allocated memory, with a zero sentinel.
///
/// `Allocator.dupeZ` was removed after Zig 0.16.
pub fn dupeZ(allocator: std.mem.Allocator, comptime T: type, m: []const T) std.mem.Allocator.Error![:0]T {
    if (is_zig_16) {
        return allocator.dupeZ(T, m);
    }
    const result = try allocator.allocSentinel(T, m.len, 0);
    @memcpy(result, m);
    return result;
}

/// Returns an integer type with the given signedness and bit width.
///
/// Zig 0.15/0.16 expose `std.meta.Int`, 0.17+ replaced it with `@Int`, and
/// each compiler rejects the other version's spelling eagerly. `IntFittingRange`
/// is available in all supported versions and delegates to the correct builtin
/// internally.
pub inline fn intType(comptime signedness: std.builtin.Signedness, comptime bit_count: u16) type {
    if (bit_count == 0) {
        if (signedness == .signed) @compileError("signed integer cannot have bit width 0");
        return u0;
    }
    if (signedness == .signed) {
        const half: comptime_int = @as(comptime_int, 1) << (bit_count - 1);
        return std.math.IntFittingRange(-half, half - 1);
    } else {
        const full: comptime_int = @as(comptime_int, 1) << bit_count;
        return std.math.IntFittingRange(0, full - 1);
    }
}
