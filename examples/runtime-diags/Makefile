.PHONY: all setup build test-all test-listBins test-binVersion test-envVars test-runtimeInfo test-diskSpace test-listTools clean

# Default target - run all tests
all: test-all

# Setup: copy runtime layer to vendor directory
setup:
	@echo "Setting up runtime layer..."
	@mkdir -p vendor/bash-lambda-runtime
	@cp -r ../../build/layer/* vendor/bash-lambda-runtime/
	@echo "✓ Runtime layer ready"

# Build with SAM
build:
	sam build

# Test all operations
test-all: build
	@echo "Testing all operations..."
	@sam local invoke RuntimeDiags -e events/listBins.json
	@sam local invoke RuntimeDiags -e events/binVersion.json
	@sam local invoke RuntimeDiags -e events/envVars.json
	@sam local invoke RuntimeDiags -e events/runtimeInfo.json
	@sam local invoke RuntimeDiags -e events/diskSpace.json
	@sam local invoke RuntimeDiags -e events/listTools.json

# Individual operation tests
test-listBins: build
	sam local invoke RuntimeDiags -e events/listBins.json

test-binVersion: build
	sam local invoke RuntimeDiags -e events/binVersion.json

test-envVars: build
	sam local invoke RuntimeDiags -e events/envVars.json

test-runtimeInfo: build
	sam local invoke RuntimeDiags -e events/runtimeInfo.json

test-diskSpace: build
	sam local invoke RuntimeDiags -e events/diskSpace.json

test-listTools: build
	sam local invoke RuntimeDiags -e events/listTools.json

# Test with Docker RIE directly (fast iteration)
test-rie-listBins:
	docker run --rm \
		-v `realpath ./vendor/bash-lambda-runtime`:/opt \
		-v `realpath ./src`:/var/task \
		public.ecr.aws/lambda/provided:al2023 \
		handler.sh '{"op": "listBins"}'

test-rie-runtimeInfo:
	docker run --rm \
		-v `realpath ./vendor/bash-lambda-runtime`:/opt \
		-v `realpath ./src`:/var/task \
		public.ecr.aws/lambda/provided:al2023 \
		handler.sh '{"op": "runtimeInfo"}'

# Clean SAM artifacts
clean:
	rm -rf .aws-sam
