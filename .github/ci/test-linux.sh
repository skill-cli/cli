#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
image=$(docker build --quiet \
  --file "$root/.github/ci/linux-tests.Dockerfile" \
  --build-arg "SWIFT_IMAGE=$1" \
  --build-arg "TEST_UID=$(id -u)" \
  --build-arg "TEST_GID=$(id -g)" \
  "$root/.github/ci")

docker run --rm --init --volume "$root:/workspace" \
  --env HOME=/tmp --env GIT_CONFIG_NOSYSTEM=1 --env GIT_CONFIG_GLOBAL=/dev/null \
  "$image" swift test --scratch-path .build/linux --jobs 2
