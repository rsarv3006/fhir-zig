.PHONY: run test clean fmt validate validate-bad validate-big validate-patient-bad build-json build-run

# Run the main application
run:
	zig build --zig-lib=../zig/lib run
	zig fmt src/r5/generated/fhir.zig && zig fmt src/r4/generated/fhir.zig

# Run all tests with full summary output
test:
	zig build test --summary all

# Clean build artifacts
clean:
	rm -rf zig-out zig-cache   

fmt:
	zig fmt src/r5/generated/fhir.zig && zig fmt src/r4/generated/fhir.zig

validate:
	zig build validate -- ./output/fhir/Bobbie849_Bernhard322_ed3a8a4e-5acf-17e4-c35c-7b28fdcfd6fb.json -version 4.0

validate-bad:
	zig build validate -- ./output/fhir/bad.json -version 4.0

validate-big:
	zig build validate -- ./synthea/output/all_patients.json -version 4.0

validate-patient:
	zig build validate -- ./output/fhir/patient.json -version 4.0

validate-patient-bad:
	zig build validate -- ./output/fhir/bad-patient.json -version 4.0

build-json:
	zig build --zig-lib=../zig/lib validate -- ./output/fhir/Bobbie849_Bernhard322_ed3a8a4e-5acf-17e4-c35c-7b28fdcfd6fb.json -version 4.0 -outfilePath ./output/validator-output/Bobbie849_Bernhard322_ed3a8a4e-5acf-17e4-c35c-7b28fdcfd6fb.json

build-run:
	/home/rjs/dev/zig/build/stage4/bin/zig build run
	/home/rjs/dev/zig/build/stage4/bin/zig fmt src/r5/generated/fhir.zig && /home/rjs/dev/zig/build/stage4/bin/zig fmt src/r4/generated/fhir.zig

build-validate-patient-bad:
	zig build --zig-lib=../zig/lib validate -- ./output/fhir/bad-patient.json -version 4.0 -outfilePath ./output/validator-output/bad-patient.json

validate-test:
	zig build --zig-lib=../zig/lib validate-test -- -manifest ./output/fhir-test-cases/validator/manifest.json

