pub const isValidFhirBoolean = @import("is_valid_fhir_boolean.zig").isValidFhirBoolean;
pub const isValidFhirCanonical = @import("is_valid_fhir_canonical.zig").isValidFhirCanonical;
pub const isValidFhirId = @import("is_valid_fhir_id.zig").isValidFhirId;
pub const isValidFhirOid = @import("is_valid_fhir_oid.zig").isValidFhirOid;
pub const isValidFhirInteger = @import("is_valid_fhir_integer.zig").isValidFhirInteger;
pub const isValidFhirString = @import("is_valid_fhir_string.zig").isValidFhirString;
pub const isValidFhirUnsignedInteger = @import("is_valid_fhir_unsigned_integer.zig").isValidFhirUnsignedInteger;
pub const isValidFhirUri = @import("is_valid_fhir_uri.zig").isValidFhirUri;
pub const isValidFhirUrl = @import("is_valid_fhir_url.zig").isValidFhirUrl;
pub const isValidFhirUuid = @import("is_valid_fhir_uuid.zig").isValidFhirUuid;
pub const isValidFhirTime = @import("is_valid_fhir_time.zig").isValidFhirTime;
pub const isValidFhirBase64Binary = @import("is_valid_fhir_base64Binary.zig").isValidFhirBase64Binary;
pub const isValidFhirDate = @import("is_valid_fhir_date.zig").isValidFhirDate;
pub const isValidFhirDecimal = @import("is_valid_fhir_decimal.zig").isValidFhirDecimal;
pub const isValidFhirDatetime = @import("is_valid_fhir_datetime.zig").isValidFhirDatetime;
pub const isValidFhirInstant = @import("is_valid_fhir_instant.zig").isValidFhirInstant;

test {
    _ = @import("is_valid_fhir_boolean.zig");
    _ = @import("is_valid_fhir_canonical.zig");
    _ = @import("is_valid_fhir_id.zig");
    _ = @import("is_valid_fhir_oid.zig");
    _ = @import("is_valid_fhir_integer.zig");
    _ = @import("is_valid_fhir_string.zig");
    _ = @import("is_valid_fhir_unsigned_integer.zig");
    _ = @import("is_valid_fhir_uri.zig");
    _ = @import("is_valid_fhir_url.zig");
    _ = @import("is_valid_fhir_uuid.zig");
    _ = @import("is_valid_fhir_time.zig");
    _ = @import("is_valid_fhir_base64Binary.zig");
    _ = @import("is_valid_fhir_date.zig");
    _ = @import("is_valid_fhir_decimal.zig");
    _ = @import("is_valid_fhir_datetime.zig");
    _ = @import("is_valid_fhir_instant.zig");
}
