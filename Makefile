.PHONY: all test clean veryclean

BASH_LAMBDA_RUNTIME_VERSION := 1.0.0
CURL_VERSION := 8.5.0
JQ_VERSION := 1.7.1

BUILD_DIR := build
LAYER_DIR := build/layer
LAYER_ZIP := $(BUILD_DIR)/bash-lambda-runtime-$(BASH_LAMBDA_RUNTIME_VERSION).zip
TESTRESULT_DIR := build/test-results
TEST_DIR := test-sh

ALL_TESTS := test-log test-metrics

all: test $(LAYER_ZIP)

clean:
	@- rm $(LAYER_DIR)/bootstrap $(LAYER_ZIP) $(TESTRESULT_DIR)/*

veryclean:
	@- rm -rf $(LAYER_DIR)/* $(TESTRESULT_DIR)/*

test: $(addprefix $(TESTRESULT_DIR)/,$(addsuffix .tap,$(ALL_TESTS)))

$(TESTRESULT_DIR)/%.tap: $(TEST_DIR)/%.sh src-sh/bootstrap
	$^ | tee $@

$(LAYER_DIR)/bin/curl:
	@echo "Downloading curl..."
	mkdir -p $(LAYER_DIR)/bin
	curl -L https://github.com/moparisthebest/static-curl/releases/download/v$(CURL_VERSION)/curl-amd64 -o $@
	chmod +x $@

$(LAYER_DIR)/bin/jq:
	@echo "Downloading jq..."
	mkdir -p $(LAYER_DIR)/bin
	curl -L https://github.com/jqlang/jq/releases/download/jq-$(JQ_VERSION)/jq-linux-amd64 -o $@
	chmod +x $@
