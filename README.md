# fhir-zig

### Purpose: Building fhir definitions and a fhir validator in zig.

## NOTE: This project is maintained on [codeberg](https://codeberg.org/rsarv3006/fhir-zig)

Mirrored to Github for visibility.

## Project Status: WIP

[Kanban board on Codeberg](https://codeberg.org/rsarv3006/fhir-zig/projects/60386)

Currently the generated types are done and wired up for JSON serialization and deserialization.

## RoadMap

### Step 1: Codegen - (Mostly) Done

Step One is to build valid, robust and most importantly working Codegen of FHIR types in Zig. This addresses a large gap in the Zig ecosystem and it also a great learning Experience. Ensure compatibility with standard FHIR versions and the common IG versions as well.

Note: FHIR R4 & R5 supported.

### Step 2: Validator

This is where the rubber meets the metaphorical road. To address the common complaints with the de facto standard (java) fhir validator. This validator will be written in zig to take advantage of the lower level access to make it faster and less memory intensive. ....At least that's the plan. Step 2 is to just get a working validator
STREAMING VALIDATOR - absolute must, built from the ground up to stream

### Step 3: Validator Polish

Make sure the validator is on par w/ the standard benchmark and minimize memory usage.

## Installation

Fetch Fhir Zig:

```shell
zig fetch --save https://codeberg.org/rsarv3006/fhir-zig/archive/0.0.1.tar.gz
```

Add the following to your build.zig:

```zig
    const fhir_zig_dep = b.dependency("fhir_zig", .{
        .target = target,
        .optimize = optimize,
    });

    exe.root_module.addImport("fhir_zig", fhir_zig_dep.module("fhir_zig"));
```

### Toy Example

```zig
const std = @import("std");
const Io = std.Io;
const fhir_zig = @import("fhir_zig");

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();

    const name: fhir_zig.r4.generated.HumanName = .{
        .family = "Test",
        .given = &.{"Mc"},
    };
    const patient: fhir_zig.r4.generated.Patient = .{ .id = "123456", .name = &.{name}, .active = true };

    var writer: Io.Writer.Allocating = .init(allocator);
    defer writer.deinit();
    try std.json.Stringify.value(patient, .{ .whitespace = .indent_2, .emit_null_optional_fields = false }, &writer.writer);
    try writer.writer.flush();
    std.debug.print("{s}\n", .{writer.written()});
}
```

## Notes

### Emit Nulls

Zig stringify defaults to writing all fields even if they're null. If you don't like it then you can set the field in the options as below.

```zig
    try std.json.Stringify.value(resourcesParsed.value, .{ .whitespace = .indent_2, .emit_null_optional_fields = false }, writer);
```

## AI Policy

AI will NOT write any of the code for this project directly. Used for archictecture and spec discussion. Validation of all AI output is required. Do not PR AI Slop.

## Notes

Curl command for the r4 definitions

```sh
curl -o r4schemajson.zip https://hl7.org/fhir/R4/definitions.json.zip
curl -o r5schemajson.zip https://hl7.org/fhir/R5/definitions.json.zip
```
