#!/usr/bin/env bash
# Build packages, archive metadata and the landing page in one go.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

"$ROOT_DIR/scripts/build-deb.sh"
"$ROOT_DIR/scripts/build-repo.sh"
"$ROOT_DIR/scripts/build-site.sh"
