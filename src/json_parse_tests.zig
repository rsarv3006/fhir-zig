const std = @import("std");
const testing = std.testing;
const fhir = @import("root.zig");
const shared = @import("shared/parse_resource_union.zig");

test "Bundle parses a single Patient entry via Resource.jsonParseFromValue" {
    const json_text =
        \\{
        \\  "resourceType": "Bundle",
        \\  "type": "collection",
        \\  "entry": [
        \\    {
        \\      "resource": {
        \\        "resourceType": "Patient",
        \\        "id": "example",
        \\        "active": true
        \\      }
        \\    }
        \\  ]
        \\}
    ;

    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const alloc = arena.allocator();

    const parsed = try std.json.parseFromSlice(
        fhir.r4.generated.Bundle,
        alloc,
        json_text,
        .{},
    );
    defer parsed.deinit();

    const bundle = parsed.value;

    try testing.expect(bundle.entry != null);
    try testing.expectEqual(@as(usize, 1), bundle.entry.?.len);

    const entry = bundle.entry.?[0];
    try testing.expect(entry.resource != null);

    const resource = entry.resource.?;
    try testing.expect(resource == .Patient);

    const patient = resource.Patient;
    try testing.expectEqualStrings("example", patient.id.?);
    try testing.expectEqual(true, patient.active.?);
}

test "parseResourceUnion returns error.UnexpectedToken for unrecognized resourceType" {
    const json_text =
        \\{
        \\  "resourceType": "NotARealResource",
        \\  "id": "whatever"
        \\}
    ;

    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const alloc = arena.allocator();

    var scanner = std.json.Scanner.initCompleteInput(alloc, json_text);
    defer scanner.deinit();

    const result = shared.parseResourceUnion(
        fhir.r4.generated.Resource,
        alloc,
        &scanner,
        .{},
    );

    try testing.expectError(error.UnexpectedToken, result);
}

test "parseResourceUnion returns error.MissingField when resourceType key is absent" {
    const json_text =
        \\{
        \\  "id": "whatever"
        \\}
    ;

    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const alloc = arena.allocator();

    var scanner = std.json.Scanner.initCompleteInput(alloc, json_text);
    defer scanner.deinit();

    const result = shared.parseResourceUnion(
        fhir.r4.generated.Resource,
        alloc,
        &scanner,
        .{},
    );

    try testing.expectError(error.MissingField, result);
}

test "parseResourceUnion returns error.MissingField when resourceType is not a string" {
    const json_text =
        \\{
        \\  "resourceType": 42,
        \\  "id": "whatever"
        \\}
    ;

    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const alloc = arena.allocator();

    var scanner = std.json.Scanner.initCompleteInput(alloc, json_text);
    defer scanner.deinit();

    const result = shared.parseResourceUnion(
        fhir.r4.generated.Resource,
        alloc,
        &scanner,
        .{},
    );

    try testing.expectError(error.MissingField, result);
}

test "Resource round-trips Patient through parse and stringify" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const json_text =
        \\{
        \\  "resourceType": "Patient",
        \\  "id": "example",
        \\  "active": true
        \\}
    ;

    const parsed = try std.json.parseFromSliceLeaky(
        fhir.r4.generated.Resource,
        allocator,
        json_text,
        .{},
    );

    try testing.expect(parsed == .Patient);

    var out: std.Io.Writer.Allocating = .init(allocator);
    try std.json.Stringify.value(parsed, .{}, &out.writer);

    const reparsed = try std.json.parseFromSliceLeaky(
        fhir.r4.generated.Resource,
        allocator,
        out.written(),
        .{},
    );

    try testing.expect(reparsed == .Patient);
    try testing.expectEqualStrings("example", reparsed.Patient.id.?);
    try testing.expectEqual(true, reparsed.Patient.active.?);
}

test "stringifyResourceUnion emits resourceType for the active variant" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();

    const patient = fhir.r4.generated.Patient{ .id = "example", .active = true };
    const resource = fhir.r4.generated.Resource{ .Patient = patient };

    var out: std.Io.Writer.Allocating = .init(arena.allocator());
    try std.json.Stringify.value(resource, .{}, &out.writer);

    try testing.expect(std.mem.indexOf(u8, out.written(), "\"resourceType\":\"Patient\"") != null);
}

test "Patient's deceased choice field survives when nested inside a Bundle" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const json_text =
        \\{
        \\  "resourceType": "Bundle",
        \\  "type": "collection",
        \\  "entry": [
        \\    {
        \\      "resource": {
        \\        "resourceType": "Patient",
        \\        "id": "example",
        \\        "deceasedBoolean": true
        \\      }
        \\    }
        \\  ]
        \\}
    ;

    const bundle = try std.json.parseFromSliceLeaky(
        fhir.r4.generated.Bundle,
        allocator,
        json_text,
        .{},
    );

    const resource = bundle.entry.?[0].resource.?;
    try testing.expect(resource == .Patient);
    try testing.expect(resource.Patient.deceased != null);
    try testing.expect(resource.Patient.deceased.? == .Boolean);
    try testing.expectEqual(true, resource.Patient.deceased.?.Boolean);
}

test "Patient parses deceasedBoolean choice variant" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const json_text =
        \\{
        \\  "resourceType": "Patient",
        \\  "id": "example",
        \\  "deceasedBoolean": true
        \\}
    ;

    const patient = try std.json.parseFromSliceLeaky(
        fhir.r4.generated.Patient,
        allocator,
        json_text,
        .{},
    );

    try testing.expect(patient.deceased != null);
    try testing.expect(patient.deceased.? == .Boolean);
    try testing.expectEqual(true, patient.deceased.?.Boolean);
}

test "Patient parses deceasedDateTime choice variant" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const json_text =
        \\{
        \\  "resourceType": "Patient",
        \\  "id": "example",
        \\  "deceasedDateTime": "2024-01-01"
        \\}
    ;

    const patient = try std.json.parseFromSliceLeaky(
        fhir.r4.generated.Patient,
        allocator,
        json_text,
        .{},
    );

    try testing.expect(patient.deceased != null);
    try testing.expect(patient.deceased.? == .DateTime);
    try testing.expectEqualStrings("2024-01-01", patient.deceased.?.DateTime);
}

test "Patient leaves deceased null when neither choice key present" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const json_text =
        \\{
        \\  "resourceType": "Patient",
        \\  "id": "example"
        \\}
    ;

    const patient = try std.json.parseFromSliceLeaky(
        fhir.r4.generated.Patient,
        allocator,
        json_text,
        .{},
    );

    try testing.expect(patient.deceased == null);
}

test "Bundle<Patient> full round-trip: parse then stringify preserves choice fields" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const json_text =
        \\{
        \\  "resourceType": "Bundle",
        \\  "type": "collection",
        \\  "entry": [
        \\    {
        \\      "resource": {
        \\        "resourceType": "Patient",
        \\        "id": "example",
        \\        "active": true,
        \\        "deceasedBoolean": true,
        \\        "multipleBirthInteger": 2
        \\      }
        \\    }
        \\  ]
        \\}
    ;

    // --- Parse ---
    const bundle = try std.json.parseFromSliceLeaky(
        fhir.r4.generated.Bundle,
        allocator,
        json_text,
        .{},
    );

    const resource = bundle.entry.?[0].resource.?;
    try testing.expect(resource == .Patient);

    const patient = resource.Patient;
    try testing.expectEqualStrings("example", patient.id.?);
    try testing.expectEqual(true, patient.active.?);
    try testing.expect(patient.deceased.? == .Boolean);
    try testing.expectEqual(true, patient.deceased.?.Boolean);
    try testing.expect(patient.multipleBirth.? == .Integer);
    try testing.expectEqual(@as(i32, 2), patient.multipleBirth.?.Integer);

    // --- Stringify back out ---
    var out: std.Io.Writer.Allocating = .init(allocator);
    try std.json.Stringify.value(bundle, .{}, &out.writer);

    const written = out.written();

    // Spot-check the fields that matter most: choice fields under their suffixed keys
    try testing.expect(std.mem.indexOf(u8, written, "\"resourceType\":\"Patient\"") != null);
    try testing.expect(std.mem.indexOf(u8, written, "\"deceasedBoolean\":true") != null);
    try testing.expect(std.mem.indexOf(u8, written, "\"multipleBirthInteger\":2") != null);

    // Confirm the bare (unsuffixed) field names never appear — proves suffixing, not field-name-as-is
    try testing.expect(std.mem.indexOf(u8, written, "\"deceased\":") == null);
    try testing.expect(std.mem.indexOf(u8, written, "\"multipleBirth\":") == null);

    // --- Full round-trip: reparse the stringified output, confirm it matches the original ---
    const reparsed_bundle = try std.json.parseFromSliceLeaky(
        fhir.r4.generated.Bundle,
        allocator,
        written,
        .{},
    );

    const reparsed_resource = reparsed_bundle.entry.?[0].resource.?;
    try testing.expect(reparsed_resource == .Patient);

    const reparsed_patient = reparsed_resource.Patient;
    try testing.expectEqualStrings("example", reparsed_patient.id.?);
    try testing.expectEqual(true, reparsed_patient.active.?);
    try testing.expect(reparsed_patient.deceased.? == .Boolean);
    try testing.expectEqual(true, reparsed_patient.deceased.?.Boolean);
    try testing.expect(reparsed_patient.multipleBirth.? == .Integer);
    try testing.expectEqual(@as(i32, 2), reparsed_patient.multipleBirth.?.Integer);
}
