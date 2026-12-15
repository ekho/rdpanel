#!/usr/bin/env bash
set -euo pipefail
case "$1" in
  panel) repo=bropines/rdpanel ;;
  server) repo=bropines/rustdesk-server ;;
  *) exit 2 ;;
esac
sha=$(jq -er --arg key "$1" '.[$key]' sources.lock.json)
[[ $sha =~ ^[0-9a-f]{40}$ ]]
git init -q "$1"
git -C "$1" fetch --no-tags --depth=1 "https://github.com/$repo.git" "$sha"
git -C "$1" checkout --detach "$sha"
if [[ $1 == server ]]; then
  test "$(git -C server rev-parse HEAD:libs/hbb_common)" = "$(jq -r .common sources.lock.json)"
  git -C server -c submodule.libs/hbb_common.url=https://github.com/rustdesk/hbb_common.git submodule update --init libs/hbb_common
else
  for patch in patches/*.patch; do git -C panel apply --index "../$patch"; done
fi
