#!/usr/bin/env bash
# Scan the saved candidate, or an immutable public registry reference.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 4 https://github.com/aquasecurity/trivy/releases/download/v0.77.0/trivy_0.77.0_Linux-64bit.tar.gz -o "$tmp/trivy.tgz"
echo "c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6  $tmp/trivy.tgz" | sha256sum -c -
tar -C "$tmp" -xzf "$tmp/trivy.tgz" trivy
if [[ $# == 0 ]]; then
  target=(--input image.tar)
else
  [[ $1 =~ ^ghcr.io/ekho/rdpanel@sha256:[a-f0-9]{64}$ ]]
  target=(--image-src remote --platform linux/arm64 "$1")
fi
"$tmp/trivy" image --format spdx-json -o sbom.spdx.json "${target[@]}"
"$tmp/trivy" image --scanners vuln --format json -o scan.json "${target[@]}"
jq -e '.Metadata.OS != null and (.Results|length > 0)' scan.json
jq -r '.Results[].Vulnerabilities[]? | select(.Severity=="HIGH" or .Severity=="CRITICAL") | [.VulnerabilityID,.PkgName,.InstalledVersion,.FixedVersion] | @tsv' scan.json
jq -e '[.Results[].Vulnerabilities[]? | select((.Severity=="HIGH" or .Severity=="CRITICAL") and (.FixedVersion // "") != "")] | length == 0' scan.json
