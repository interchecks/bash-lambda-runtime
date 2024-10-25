#!/bin/bash

# Build AWS CLI layer archive.
#
ls -r /var/dist

unzip /var/dist/awscli-exe-linux-x86_64.zip > /dev/null
./aws/install -b /opt/bin -i /opt/lib
cd /opt || exit 1
zip -ry /var/dist/aws-cli-layer.zip .
