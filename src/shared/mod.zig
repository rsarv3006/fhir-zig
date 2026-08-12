const parse_union_mod = @import("parse_resource_union.zig");
const stringify_union_mod = @import("stringify_resource_union.zig");
const parse_struct_mod = @import("parse_fhir_struct.zig");
const stringify_struct_mod = @import("stringify_fhir_struct.zig");
const decimal_mod = @import("decimal.zig");

pub const parseResourceUnion = parse_union_mod.parseResourceUnion;
pub const parseResourceUnionFromValue = parse_union_mod.parseResourceUnionFromValue;
pub const stringifyResourceUnion = stringify_union_mod.stringifyResourceUnion;
pub const parseFhirStruct = parse_struct_mod.parseFhirStruct;
pub const parseFhirStructFromValue = parse_struct_mod.parseFhirStructFromValue;
pub const stringifyFhirStruct = stringify_struct_mod.stringifyFhirStruct;
pub const Decimal = decimal_mod.Decimal;
