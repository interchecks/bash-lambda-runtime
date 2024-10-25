# Makefile for local script execution. `make` was chosen becase it's available everywhere, and is fitting with the theme
# of a shell-based AWS runtime.
#
# Usage: make [target]
#
# make bin: create all the archives needed to deploy the AWS layers and lambda
# make deploy: deploy archives to `ic-artifacts-dev`
# make tf: run `terraform apply`
# make clean: remove all built files
#
.PHONY: deploy tf bin clean

BINARIES=dist/runtime/bootstrap dist/al2023-bash-lambda-runtime.zip dist/aws-cli-layer.zip dist/jq-cli-layer.zip dist/al2023-bash-runtime-info-lambda.zip

tf:
	cd tf/env/visa-dev && terraform apply

clean:
	rm dist/al2023-lambda-layer.zip
	rm dist/aws-cli-layer.zip
	rm dist/jq-cli-layer.zip
	rm dist/al2023-bash-runtime-info-lambda.zip

deploy: $(BINARIES)
	aws s3 cp dist/al2023-bash-lambda-runtime.zip s3://ic-artifacts-dev/al2023-bash-lambda-runtime.zip
	aws s3 cp dist/aws-cli-layer.zip s3://ic-artifacts-dev/aws-cli-layer.zip
	aws s3 cp dist/jq-cli-layer.zip s3://ic-artifacts-dev/jq-cli-layer.zip
	aws s3 cp dist/al2023-bash-runtime-info-lambda.zip s3://ic-artifacts-dev/al2023-bash-runtime-info-lambda.zip

bin: $(BINARIES)

dist/runtime/bootstrap: src/bootstrap.sh
	cp -pv src/bootstrap.sh $@
	chmod +x $@
	
dist/al2023-bash-lambda-runtime.zip: dist/runtime/bootstrap
	cd dist/runtime && zip ../../$@ bootstrap

dist/aws-cli-layer.zip: src/aws-cli-layer.zip
	cp -pv src/aws-cli-layer.zip $@

dist/jq-cli-layer.zip: src/jq-cli-layer.zip
	cp -pv src/jq-cli-layer.zip $@

dist/al2023-bash-runtime-info-lambda.zip: src-lambda/handler.sh
	cd src-lambda && zip ../$@ handler.sh
