const parse_union_mod = @import("parse_resource_union.zig");
const stringify_union_mod = @import("stringify_resource_union.zig");
const parse_struct_mod = @import("parse_fhir_struct.zig");

pub const parseResourceUnion = parse_union_mod.parseResourceUnion;
pub const stringifyResourceUnion = stringify_union_mod.stringifyResourceUnion;
pub const parseFhirStruct = parse_struct_mod.parseFhirStruct;
pub const parseFhirStructFromValue = parse_struct_mod.parseFhirStructFromValue;
