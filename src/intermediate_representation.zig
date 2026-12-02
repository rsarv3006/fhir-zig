const std = @import("std");

const ir = @import("ir.zig");
const utils = @import("utils.zig");
const schemaErrata = @import("schema_errata.zig");

const boxedFields = std.StaticStringMap(void).initComptime(.{
    .{ "Identifier.assigner", {} },
    .{ "Bundle.issues", {} },
});

const STRUCTUREDEFINITION_FHIR_TYPE_URL = "http://hl7.org/fhir/StructureDefinition/structuredefinition-fhir-type";
const STRUCTUREDEFINITION_REGEX_URL = "http://hl7.org/fhir/StructureDefinition/regex";

pub fn buildIntermediateRepresentationFromBundles(
    arena: std.mem.Allocator,
    bundles: []const std.json.Parsed(std.json.Value),
) !std.ArrayList(ir.FhirType) {
    var fhir_types_arr = try std.ArrayList(ir.FhirType).initCapacity(arena, 3000);

    for (bundles) |bundle| {
        const built_types = try buildFromBundle(arena, bundle);
        try fhir_types_arr.appendSlice(arena, built_types.items);
    }

    var proccessed_count: usize = 0;

    while (proccessed_count < fhir_types_arr.items.len) {
        std.debug.print("processing for backbone elements... {d}\n", .{proccessed_count});
        const end = fhir_types_arr.items.len;
        for (fhir_types_arr.items[proccessed_count..end], proccessed_count..) |_, index| {
            try parseBackbonelementsFromFhirTypes(arena, &fhir_types_arr, index);
        }
        proccessed_count = end;
    }

    // oneOf handling
    var resource_names = try std.ArrayList([]const u8).initCapacity(arena, 150);
    for (fhir_types_arr.items) |t| {
        switch (t) {
            .structure => |s| if (s.is_resource) try resource_names.append(arena, s.name),
            else => {},
        }
    }
    try fhir_types_arr.append(arena, .{ .oneOf = .{ .name = "Resource", .refs = try resource_names.toOwnedSlice(arena) } });

    try attachElementFieldsForPrimitivesFields(arena, &fhir_types_arr);

    return fhir_types_arr;
}

fn buildFromBundle(arena: std.mem.Allocator, bundle: std.json.Parsed(std.json.Value)) !std.ArrayList(ir.FhirType) {
    std.log.debug("Building IR from bundle...\n", .{});

    const obj = switch (bundle.value) {
        .object => |o| o,
        else => return ir.FhirIntermediateRepresentationError.InvalidFormat,
    };

    const entryArrayValue = obj.get("entry") orelse
        return ir.FhirIntermediateRepresentationError.MissingEntryJsonValue;
    // TODO: If we fail ^ we need to attempt to assume that we've been passed a structured definitions file and parse accordingly

    const entryArray = switch (entryArrayValue) {
        .array => |a| a,
        else => return ir.FhirIntermediateRepresentationError.BundleEntryNotAnArray,
    };

    var fhirTypesArr = try std.ArrayList(ir.FhirType).initCapacity(arena, 1000);

    for (entryArray.items) |entry| {
        const fhirType = parseEntryFromBundle(arena, entry) catch |err| {
            const debugId = utils.extractDebugId(arena, entry);
            std.debug.print("Failed to parse entry {s}: {s}\n", .{ debugId, @errorName(err) });
            continue;
        };
        if (fhirType) |t| try fhirTypesArr.append(arena, t);
    }

    return fhirTypesArr;
}

fn parseEntryFromBundle(arena: std.mem.Allocator, entry: std.json.Value) !?ir.FhirType {
    const entryObj = switch (entry) {
        .object => |o| o,
        else => return ir.FhirIntermediateRepresentationError.InvalidFormat,
    };
    const resourceValue = entryObj.get("resource") orelse return ir.FhirIntermediateRepresentationError.NoResourceObjOnEntry;

    const resource = switch (resourceValue) {
        .object => |o| o,
        else => return ir.FhirIntermediateRepresentationError.EntryResourceNotAnObject,
    };

    var fhirType: ?ir.FhirType = null;

    const id = try utils.getStr(resource, "id");

    const resourceType = try utils.getStr(resource, "resourceType");

    const description = utils.getStr(resource, "description") catch "";

    if (std.mem.eql(u8, resourceType, "StructureDefinition")) {
        const kind = try utils.getStr(resource, "kind");
        if (std.mem.eql(u8, kind, "primitive-type")) {
            const snapshot = try utils.getObj(resource, "snapshot");
            const element_array = try utils.getArr(snapshot, "element");

            const value_path = try std.fmt.allocPrint(arena, "{s}.value", .{id});
            var did_find_value_element = false;
            for (element_array.items) |element_item| {
                const element_obj = switch (element_item) {
                    .object => |o| o,
                    else => continue,
                };
                const element_path = try utils.getStr(element_obj, "path");
                if (std.mem.eql(u8, value_path, element_path)) {
                    did_find_value_element = true;
                    const element_type = try utils.getArr(element_obj, "type");
                    if (element_type.items.len != 1) {
                        std.log.err("{s} primitive element type length is not 1, found: {}", .{ id, element_type.items.len });
                        return error.ElementTypeLengthMismatch;
                    }

                    const first_type = switch (element_type.items[0]) {
                        .object => |o| o,
                        else => continue,
                    };

                    const extension = try utils.getArr(first_type, "extension");

                    var fhir_type_primitive_type: []const u8 = "";
                    var pattern: []const u8 = "";
                    for (extension.items) |ext_item| {
                        const ext_obj = switch (ext_item) {
                            .object => |o| o,
                            else => continue,
                        };

                        // TODO: This is brittle and needs to be fixed
                        const url = try utils.getStr(ext_obj, "url");
                        var extension_value = utils.getStr(ext_obj, "valueUrl") catch "";

                        if (extension_value.len == 0) {
                            extension_value = try utils.getStr(ext_obj, "valueString");
                        }

                        if (std.mem.eql(u8, STRUCTUREDEFINITION_FHIR_TYPE_URL, url)) {
                            fhir_type_primitive_type = extension_value;
                        } else if (std.mem.eql(u8, STRUCTUREDEFINITION_REGEX_URL, url)) {
                            pattern = extension_value;
                        }
                    }

                    fhirType = .{
                        .primitive = .{
                            .name = id,
                            .type = fhir_type_primitive_type,
                            .pattern = pattern,
                        },
                    };
                    return fhirType;
                }
            }
            if (!did_find_value_element) {
                return error.PrimitiveTypeDidNotContainAValueElement;
            }
        }

        // handle regular resources
        const isResource = std.mem.eql(u8, kind, "resource");
        const isAbstract = utils.getBool(resource, "abstract") catch false;
        if (isAbstract and isResource) return null;

        const base_type_name = try utils.getStr(resource, "type");

        const snapshotObj = try utils.getObj(resource, "snapshot");
        const elementsArr = try utils.getArr(snapshotObj, "element");
        const resource_version = try utils.getStr(resource, "version");

        var fields = try std.ArrayList(ir.FhirField).initCapacity(arena, elementsArr.items.len);
        for (elementsArr.items) |element| {
            const elementObj = switch (element) {
                .object => |o| o,
                else => return error.ElementIsNotAnObject,
            };
            const path = try utils.getStr(elementObj, "path");

            if (std.mem.eql(u8, path, base_type_name)) continue;

            // TODO: slice refinement base element already covers the field; phase-3: capture for discriminator validation
            if (elementObj.get("sliceName") != null) continue;

            const field = try parseFhirFieldFromSnapshotElement(arena, base_type_name, elementObj, path, resource_version);
            try fields.append(arena, field);
        }

        fhirType = .{ .structure = .{ .name = id, .fields = fields, .is_resource = isResource, .description = description } };
    }

    return fhirType;
}

fn parseFhirFieldFromSnapshotElement(
    arena: std.mem.Allocator,
    top_level_id: []const u8,
    element: std.json.ObjectMap,
    path: []const u8,
    resource_version: []const u8,
) !ir.FhirField {
    var id = stripTopLevelPrefix(path, top_level_id);
    const min_signed = try utils.getInt(element, "min");
    const max_str = try utils.getStr(element, "max");
    const definition = try utils.getStr(element, "definition");
    const base_obj = try utils.getObj(element, "base");
    const base_path = try utils.getStr(base_obj, "path");

    var is_slice = false;
    var max: ?u32 = null;

    if (std.mem.eql(u8, max_str, "*")) {
        is_slice = true;
    } else {
        const parsed_max = try std.fmt.parseUnsigned(u32, max_str, 10);
        max = parsed_max;
        is_slice = parsed_max > 1;
    }

    const min: u32 = @intCast(min_signed);

    const is_optional = if (min == 0) true else false;

    var field_type: ir.FieldType = .{ .primitive = "unknown" };

    if (std.mem.containsAtLeast(u8, id, 1, "[x]")) {
        if (std.mem.find(u8, id, "[")) |idSplitIdx| {
            id = id[0..idSplitIdx];
            const type_array = try utils.getArr(element, "type");
            var choices = try std.ArrayList(ir.ChoiceOption).initCapacity(arena, type_array.items.len);

            for (type_array.items) |type_array_item| {
                switch (type_array_item) {
                    .object => |typeObj| {
                        const code_string = utils.getStr(typeObj, "code") catch continue;
                        const suffix = try utils.capitalizeFirstLetter(arena, code_string);
                        const type_ref = try resolveFieldTypeFromTypeObject(typeObj);
                        try choices.append(arena, .{ .suffix = suffix, .typeRef = type_ref });
                    },
                    else => {},
                }
            }

            var itr = element.iterator();
            while (itr.next()) |entry| {
                if (std.mem.startsWith(u8, entry.key_ptr.*, "defaultValue") and min >= 1) {
                    std.log.err("Default Value detected on a choice: {s}", .{top_level_id});
                    return error.UnsupportedChoiceDefault;
                }
            }

            field_type = .{ .choice = try choices.toOwnedSlice(arena) };
        }
    } else if (element.get("contentReference")) |contentRef| {
        switch (contentRef) {
            .string => |content_reference_string| {
                const cleanedRefStr = cleanRef(content_reference_string);

                const struct_name = try contentReferenceStringToRefStructName(arena, cleanedRefStr);

                field_type = .{ .ref = struct_name };
            },
            else => {},
        }
    } else if (element.get("type")) |element_type_value| {
        switch (element_type_value) {
            .array => |type_array| {
                if (type_array.items.len == 1) {
                    const first_type_value = type_array.items[0];
                    switch (first_type_value) {
                        .object => |first_type| {
                            field_type = try resolveFieldTypeFromTypeObject(first_type);
                        },
                        else => {},
                    }
                }
            },
            else => {},
        }
    }

    field_type = try schemaErrata.lookUpErrata(arena, field_type, resource_version, base_path);

    const composite_key = try std.fmt.allocPrint(arena, "{s}.{s}", .{ top_level_id, id });
    const needs_box = boxedFields.has(composite_key);

    return ir.FhirField{
        .name = id,
        .type_ref = field_type,
        .is_optional = is_optional,
        .is_slice = is_slice,
        .description = definition,
        .is_boxed = needs_box,
        .min = min,
        .max = max,
    };
}

fn resolveFieldTypeFromTypeObject(typeObj: std.json.ObjectMap) !ir.FieldType {
    const codeString = try utils.getStr(typeObj, "code");

    if (std.mem.startsWith(u8, codeString, "http://hl7.org/fhirpath/System.")) {
        if (typeObj.get("extension")) |extension| {
            if (try attemptToRetrieveValueUrlFromExtension(extension)) |valueStr| {
                return .{ .primitive = valueStr };
            }
        }
        return error.TypeObjHasNoExtension;
    }

    if (utils.fhirPrimitiveZigTypeMap.has(codeString)) {
        return .{ .primitive = codeString };
    }

    return .{ .ref = codeString };
}

fn stripTopLevelPrefix(path: []const u8, topLevelId: []const u8) []const u8 {
    if (std.mem.startsWith(u8, path, topLevelId) and path.len > topLevelId.len and path[topLevelId.len] == '.') {
        return path[topLevelId.len + 1 ..];
    }
    return path;
}

fn attemptToRetrieveValueUrlFromExtension(extensionValue: std.json.Value) !?[]const u8 {
    const extensionArray = switch (extensionValue) {
        .array => |a| a,
        else => return error.ExtensionIsNotAnArray,
    };

    for (extensionArray.items) |extension| {
        const obj = switch (extension) {
            .object => |o| o,
            else => continue,
        };

        const url = utils.getStr(obj, "url") catch continue;

        if (std.mem.eql(u8, "http://hl7.org/fhir/StructureDefinition/structuredefinition-fhir-type", url)) {
            const valueUrl = utils.getStr(obj, "valueUrl") catch continue;
            return valueUrl;
        }
    }

    std.debug.print("value url not on extension, GFL\n", .{});
    return null;
}

fn parseBackbonelementsFromFhirTypes(
    arena: std.mem.Allocator,
    // Pointer to the fhirTypesArr that we're collecting all the fhir types into
    fhirTypesArr: *std.ArrayList(ir.FhirType),
    fhirTypeIdx: usize,
) !void {
    const fhirType = fhirTypesArr.items[fhirTypeIdx];
    if (doesFhirTypeHaveBackboneElement(fhirType)) {
        switch (fhirType) {
            .structure => |fhirStruct| {
                var fields = try std.ArrayList(ir.FhirField).initCapacity(arena, fhirStruct.fields.items.len);
                //
                // DOD style crosswalk to index ref the fhirTypes
                var fhirTypesLookup = try std.ArrayList([]const u8).initCapacity(arena, 5);
                var fhirTypes = try std.ArrayList(ir.FhirType).initCapacity(arena, 5);

                for (fhirStruct.fields.items) |field| {
                    if (std.mem.containsAtLeast(u8, field.name, 1, ".")) {
                        for (fhirTypesLookup.items, 0..) |typeLookup, i| {
                            if (std.mem.startsWith(u8, field.name, typeLookup)) {
                                var fhirTypeToUpdate = fhirTypes.items[i];

                                var updatedField = field;
                                updatedField.name = field.name[typeLookup.len + 1 ..];

                                try fhirTypeToUpdate.structure.fields.append(arena, updatedField);
                                fhirTypes.items[i] = fhirTypeToUpdate;

                                break;
                            }
                        }
                    } else if (isFieldBackboneElement(field)) {
                        var modField = field;
                        try fhirTypesLookup.append(arena, modField.name);
                        const newName = try buildBackboneElementStructName(arena, fhirStruct.name, modField.name);
                        modField.type_ref = .{ .ref = newName };
                        try fields.append(arena, modField);
                        const newFhirType: ir.FhirType_Structure = .{
                            .name = newName,
                            .description = modField.description,
                            .is_resource = false,
                            .fields = try std.ArrayList(ir.FhirField).initCapacity(arena, 5),
                        };
                        try fhirTypes.append(arena, .{ .structure = newFhirType });
                    } else {
                        try fields.append(arena, field);
                    }
                }

                var modFhirStruct = fhirStruct;
                modFhirStruct.fields = fields;
                fhirTypesArr.items[fhirTypeIdx] = .{ .structure = modFhirStruct };

                try fhirTypesArr.appendSlice(arena, try fhirTypes.toOwnedSlice(arena));
            },
            else => {},
        }
    }
}

fn doesFhirTypeHaveBackboneElement(fhirType: ir.FhirType) bool {
    switch (fhirType) {
        .structure => |fhirStruct| {
            for (fhirStruct.fields.items) |field| {
                switch (field.type_ref) {
                    .ref => |r| {
                        if (std.mem.eql(u8, r, "BackboneElement") or std.mem.eql(u8, r, "Element")) {
                            return true;
                        }
                    },
                    else => {},
                }
            }
        },
        // TODO: Can anything else have BackboneElements?
        else => {},
    }

    return false;
}

fn isFieldBackboneElement(fhirType: ir.FhirField) bool {
    switch (fhirType.type_ref) {
        .ref => |r| {
            if (std.mem.eql(u8, r, "BackboneElement") or std.mem.eql(u8, r, "Element")) {
                return true;
            }
        },
        else => {},
    }

    return false;
}

fn buildBackboneElementStructName(arena: std.mem.Allocator, topLevelName: []const u8, elementName: []const u8) ![]const u8 {
    const tln = try utils.capitalizeFirstLetter(arena, topLevelName);
    const en = try utils.capitalizeFirstLetter(arena, elementName);

    const parts = &[_][]const u8{ tln, "_", en };
    return try std.mem.concat(arena, u8, parts);
}

fn cleanRef(ref: []const u8) []const u8 {
    const prefix = "#";
    if (std.mem.startsWith(u8, ref, prefix)) {
        return ref[prefix.len..];
    } else {
        return ref;
    }
}

fn contentReferenceStringToRefStructName(arena: std.mem.Allocator, contentRefStr: []const u8) ![]const u8 {
    var copy = try arena.dupe(u8, contentRefStr);
    for (contentRefStr, 0..) |_, idx| {
        const thing = contentRefStr[idx];
        if (thing == '.') {
            copy[idx] = '_';
            if (idx + 1 >= contentRefStr.len) return error.MalformedContentReference;
            copy[idx + 1] = std.ascii.toUpper(contentRefStr[idx + 1]);
        }
    }
    return copy;
}

fn attachElementFieldsForPrimitivesFields(
    arena: std.mem.Allocator,
    fhir_types_arr: *std.ArrayList(ir.FhirType),
) !void {
    for (fhir_types_arr.items, 0..) |fhir_type, idx| {
        switch (fhir_type) {
            .structure => |fhir_struct| {
                var did_add_fields = false;
                var fields = try std.ArrayList(ir.FhirField).initCapacity(arena, 5);

                const is_self_ref = std.mem.eql(u8, fhir_struct.name, "Element");
                for (fhir_struct.fields.items) |field| {
                    if (field.type_ref == .primitive) {
                        const parts = &[_][]const u8{ "_", field.name };

                        const field_name: []const u8 = try std.mem.concat(arena, u8, parts);

                        const newField: ir.FhirField = .{
                            .name = field_name,
                            .description = field.description,
                            .type_ref = .{ .ref = "Element" },
                            .is_optional = true,
                            .is_slice = field.is_slice,
                            .is_boxed = is_self_ref,
                            .max = field.max,
                            .min = field.min,
                        };
                        try fields.append(arena, field);
                        try fields.append(arena, newField);
                        did_add_fields = true;
                    } else {
                        try fields.append(arena, field);
                    }
                }

                if (did_add_fields) {
                    var copiedFhirStruct = fhir_struct;
                    copiedFhirStruct.fields = fields;

                    fhir_types_arr.items[idx] = .{ .structure = copiedFhirStruct };
                }
            },
            else => {},
        }
    }
}
