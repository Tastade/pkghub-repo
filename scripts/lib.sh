#!/usr/bin/env bash
# Shared helpers for the PkgHub build scripts.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${PKGHUB_DIST_DIR:-$ROOT_DIR/dist}"
BUILD_DIR="${PKGHUB_BUILD_DIR:-$ROOT_DIR/.build}"

# shellcheck source=../repo.conf
source "$ROOT_DIR/repo.conf"

log()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

need() {
  command -v "$1" >/dev/null 2>&1 || die "required tool not found: $1"
}

# render_template <src> <dst> — expands @KEY@ placeholders.
render_template() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  sed \
    -e "s|@REPO_NAME@|${REPO_NAME}|g" \
    -e "s|@REPO_LABEL@|${REPO_LABEL}|g" \
    -e "s|@REPO_DESCRIPTION@|${REPO_DESCRIPTION}|g" \
    -e "s|@REPO_MAINTAINER@|${REPO_MAINTAINER}|g" \
    -e "s|@REPO_HOMEPAGE@|${REPO_HOMEPAGE}|g" \
    -e "s|@REPO_URL@|${REPO_URL}|g" \
    -e "s|@REPO_SUITE@|${REPO_SUITE}|g" \
    -e "s|@REPO_COMPONENTS@|${REPO_COMPONENTS}|g" \
    -e "s|@VERSION@|${CONFIGURATOR_VERSION}|g" \
    -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
    -e "s|@SIGNED_BY@|${SIGNED_BY_OPTION}|g" \
    "$src" > "$dst"
}

# The apt source option depends on whether the archive is signed.
if [ -n "${GPG_KEY_ID:-}" ]; then
  SIGNED_BY_OPTION="[signed-by=${TERMUX_PREFIX}/share/pkghub/pkghub-archive-keyring.gpg]"
else
  SIGNED_BY_OPTION="[trusted=yes]"
fi
export SIGNED_BY_OPTION

# Export the archive public key so it can be shipped inside the configurator
# package and published next to the archive.
export_pubkey() {
  [ -n "${GPG_KEY_ID:-}" ] || return 0
  need gpg
  mkdir -p "$DIST_DIR"
  gpg --batch --yes --export "$GPG_KEY_ID" > "$DIST_DIR/pkghub-archive-keyring.gpg"
  gpg --batch --yes --armor --export "$GPG_KEY_ID" > "$DIST_DIR/pkghub.asc"
  log "exported archive key $GPG_KEY_ID"
}
