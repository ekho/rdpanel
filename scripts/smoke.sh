#!/usr/bin/env bash
set -euo pipefail
name=rdpanel-test
trap 'docker rm -fv "$name" >/dev/null' EXIT
docker run -d --name "$name" --network none --memory 256m --health-interval 3s \
  -e RDPANEL_UPDATE_CHECK=false -e RDPANEL_CLIENT_DOWNLOADS_ENABLED=false rdpanel:tested
ready() {
  for i in {1..30}; do
    if [[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]]; then
      docker stats --no-stream "$name"
      docker exec "$name" sh -ec 'test -s /data/panel/panel.db && test -s /data/id_ed25519.pub'
      return
    fi
    sleep 2
  done
  echo 'Health check timed out' >&2
  exit 1
}
ready
key=$(docker exec "$name" sha256sum /data/id_ed25519.pub)
docker restart "$name"
ready
test "$key" = "$(docker exec "$name" sha256sum /data/id_ed25519.pub)"
