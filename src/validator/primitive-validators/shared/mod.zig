pub const isValidFhirBoolean = @import("is_valid_fhir_boolean.zig").isValidFhirBoolean;
pub const isValidFhirCanonical = @import("is_valid_fhir_canonical.zig").isValidFhirCanonical;
pub const isValidFhirId = @import("is_valid_fhir_id.zig").isValidFhirId;

test {
    _ = @import("is_valid_fhir_boolean.zig");
    _ = @import("is_valid_fhir_canonical.zig");
    _ = @import("is_valid_fhir_id.zig");
}
