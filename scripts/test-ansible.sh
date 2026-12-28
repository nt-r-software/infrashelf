#!/usr/bin/env bash
# Build a disposable container and exercise the playbook in it. The host is not configured.
set -euo pipefail
cd "$(dirname "$0")/../ansible"

image=infrashelf-ansible-test
docker build -q -t "$image" ${DOCKER_BUILD_ARGS:-} . >/dev/null
docker run --rm --init --network none "$image" bash verify.sh
