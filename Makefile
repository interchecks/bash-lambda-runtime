.PHONY: deploy tf

tf:
	cd tf/env/visa-dev && terraform apply

deploy: dist/al2023-bash-lambda-runtime.zip dist/aws-cli-layer.zip dist/jq-cli-layer.zip
	aws s3 cp dist/al2023-lambda-layer.zip s3://ic-artifacts-dev/al2023-bash-lambda-runtime.zip
	aws s3 cp dist/aws-cli-layer.zip s3://ic-artifacts-dev/aws-cli-layer.zip
	aws s3 cp dist/jq-cli-layer.zip s3://ic-artifacts-dev/jq-cli-layer.zip

dist/runtime/bootstrap: src/bootstrap.sh
	cp -v src/bootstrap.sh dist/runtime/bootstrap
	chmod +x dist/runtime/bootstrap
	
dist/al2023-bash-lambda-runtime.zip: dist/runtime/bootstrap
	cd dist/runtime && zip ../al2023-lambda-layer.zip bootstrap

dist/aws-cli-layer.zip: src/aws-cli-layer.zip
	cp -v src/aws-cli-layer.zip dist/aws-cli-layer.zip

dist/jq-cli-layer.zip: src/jq-cli-layer.zip
	cp -v src/jq-cli-layer.zip dist/jq-cli-layer.zip
