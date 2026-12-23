# RD Panel for Linux ARM64

Independent AGPL-3.0 build of [RD Panel](https://github.com/bropines/rdpanel)
and [RustDesk Server](https://github.com/bropines/rustdesk-server). This repository
does not deploy to hosts. Each [release](https://github.com/ekho/rdpanel/releases)
identifies a tested image by digest. Use that reference in production.

## Check a release

Use GitHub CLI, jq and Docker. Select a release in GitHub and download its
release.json into an empty directory. Check provenance before pulling.

```sh
set -eu
image=$(jq -er .image release.json)
revision=$(jq -er .commit release.json)
gh attestation verify "oci://$image" -R ekho/rdpanel \
  --source-digest "$revision" --source-ref refs/heads/main \
  --signer-workflow ekho/rdpanel/.github/workflows/build.yml \
  --deny-self-hosted-runners
docker pull --platform linux/arm64 "$image"
```

The stable version tag contains the panel version and twelve characters of
the packaging commit. The latest tag moves. Tags beginning with build- are
staging references and can exist even if promotion failed.

## Source and changes

Check out the packaging commit in release.json. The two scripts below fetch
the exact commits in [sources.lock.json](sources.lock.json), including the
server submodule, and apply the [patches](patches) in order.

```sh
scripts/source.sh panel
scripts/source.sh server
```

The original November server pin was replaced with the December dependency
refresh. The official RustDesk commit in the lock is a tracking reference only.
Panel 0.35.17 ships matching OpenAPI types and
compares SQLite and PostgreSQL migration counts directly. Both have 32 migrations.
The dependency patch keeps the Go crypto update. SQLite 1.64.0 and the
shutdown fix for [#54](https://github.com/bropines/rdpanel/issues/54)
come from upstream. The About commit link points to the exact packaging source. Review and remove
a patch when upstream includes the corresponding change. Preserve LICENSE
and NOTICE. The original source trees include their own notices.

## Build and update

Follow [.github/workflows/build.yml](.github/workflows/build.yml) on clean
Linux runners. Build the three static musl executables as in the server job,
place them in panel/deploy/bin/arm64, then run scripts/image.sh and
scripts/smoke.sh on ARM64. The runtime uses s6 and stores state under /data.
Compiler updates and installation of system packages can change the bytes
of a rebuild. No bit-for-bit reproducibility guarantee is made.

Pushes to main run the same checks as pull requests. Publication requires all
tests, a healthy container before and after restart, and a Trivy report with
no fixable high or critical findings. Review scan.json for remaining findings.
Release assets include the source lock in release.json, scan.json and an SPDX
SBOM. Attestations bind the registry digest to the workflow and repository.

At 01:17 UTC the [update workflow](.github/workflows/updates.yml) checks
upstream revisions and base images, proposes a draft PR for changed inputs
and scans the latest released digest. Review differences, licensing, schema
changes and CI before merging. Changes to upstream source history require
manual review. Upstream code is tested without release credentials. Never
commit deployment configuration, production keys or database files.
