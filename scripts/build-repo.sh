#!/usr/bin/env bash
# Generate the apt archive metadata (Packages/Release/InRelease) in dist/.
#
# The pool is expected to be populated by scripts/build-deb.sh.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

need apt-ftparchive
need gzip
need xz

COMPONENT="${REPO_COMPONENTS%% *}"
DIST_ROOT="$DIST_DIR/dists/$REPO_SUITE"

[ -d "$DIST_DIR/pool" ] || die "dist/pool is empty — run scripts/build-deb.sh first"

export_pubkey

log "indexing pool for architectures: $REPO_ARCHS"
rm -rf "$DIST_ROOT"
ALL_PACKAGES="$BUILD_DIR/Packages.all"
mkdir -p "$BUILD_DIR"
( cd "$DIST_DIR" && apt-ftparchive packages "pool/$COMPONENT" ) > "$ALL_PACKAGES"

# Split the index per architecture: an entry belongs to <arch> or to "all".
for arch in $REPO_ARCHS; do
  target="$DIST_ROOT/$COMPONENT/binary-$arch"
  mkdir -p "$target"
  awk -v RS='' -v ORS='\n\n' -v arch="$arch" '
    match($0, /(^|\n)Architecture: [^\n]+/) {
      a = substr($0, RSTART, RLENGTH)
      sub(/.*Architecture: /, "", a)
      if (a == arch || a == "all") print
    }' "$ALL_PACKAGES" > "$target/Packages"
  gzip -9nkf "$target/Packages"
  xz -9kf "$target/Packages"

  cat > "$target/Release" <<EOF
Archive: $REPO_SUITE
Origin: $REPO_ORIGIN
Label: $REPO_LABEL
Component: $COMPONENT
Architecture: $arch
EOF
  count=$(grep -c '^Package: ' "$target/Packages" || true)
  log "  binary-$arch: $count package(s)"
done

# Contents-less, single-component archive: one Release file for the suite.
valid_until="$(date -u -R -d "+${REPO_VALID_UNTIL_DAYS} days" 2>/dev/null || \
               date -u -R -v "+${REPO_VALID_UNTIL_DAYS}d")"

( cd "$DIST_DIR" && apt-ftparchive \
    -o "APT::FTPArchive::Release::Origin=$REPO_ORIGIN" \
    -o "APT::FTPArchive::Release::Label=$REPO_LABEL" \
    -o "APT::FTPArchive::Release::Suite=$REPO_SUITE" \
    -o "APT::FTPArchive::Release::Codename=$REPO_SUITE" \
    -o "APT::FTPArchive::Release::Components=$REPO_COMPONENTS" \
    -o "APT::FTPArchive::Release::Architectures=$REPO_ARCHS" \
    -o "APT::FTPArchive::Release::Description=$REPO_DESCRIPTION" \
    -o "APT::FTPArchive::Release::ValidUntil=$valid_until" \
    release "dists/$REPO_SUITE" ) > "$DIST_ROOT/Release"

if [ -n "${GPG_KEY_ID:-}" ]; then
  need gpg
  rm -f "$DIST_ROOT/Release.gpg" "$DIST_ROOT/InRelease"
  gpg --batch --yes --local-user "$GPG_KEY_ID" \
      --armor --detach-sign --output "$DIST_ROOT/Release.gpg" "$DIST_ROOT/Release"
  gpg --batch --yes --local-user "$GPG_KEY_ID" \
      --clearsign --output "$DIST_ROOT/InRelease" "$DIST_ROOT/Release"
  log "signed Release with $GPG_KEY_ID"
else
  warn "GPG_KEY_ID is not set — publishing an UNSIGNED archive ([trusted=yes])"
fi

log "archive ready: $DIST_DIR (${REPO_URL} ${REPO_SUITE} ${REPO_COMPONENTS})"
