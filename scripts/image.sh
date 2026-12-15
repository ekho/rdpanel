#!/usr/bin/env bash
set -euo pipefail
version=$(jq -r .version sources.lock.json)
server=$(jq -r .server sources.lock.json)
revision=$(git rev-parse HEAD)
export DOCKER_BUILDKIT=1
cd panel
sed -i '1{/^# syntax=/d;}' deploy/Dockerfile
docker build --platform linux/arm64 --file deploy/Dockerfile --tag rdpanel:tested \
  --build-arg "ALPINE_VERSION=3.24@$(jq -r .alpine ../sources.lock.json)" \
  --build-arg "GO_IMAGE=golang:1.27-alpine@$(jq -r .golang ../sources.lock.json)" \
  --build-arg "NODE_IMAGE=node:22-alpine@$(jq -r .node ../sources.lock.json)" \
  --build-arg "VERSION=$version-ekho.${revision:0:12}" --build-arg "COMMIT=$revision" \
  --build-arg "DATE=$(git show -s --format=%cI HEAD)" --build-arg "HBB_REF=$server" \
  --label "org.opencontainers.image.source=https://github.com/ekho/rdpanel" \
  --label "org.opencontainers.image.revision=$revision" \
  --label "io.github.bropines.rdpanel.ref=$(git rev-parse HEAD)" .
