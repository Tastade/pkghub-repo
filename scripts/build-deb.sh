#!/usr/bin/env bash
# Build every package in packages/ into dist/pool/<component>/.
#
# Usage: scripts/build-deb.sh [package ...]

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

need dpkg-deb

COMPONENT="${REPO_COMPONENTS%% *}"
POOL_DIR="$DIST_DIR/pool/$COMPONENT"
KEY_FILE="$DIST_DIR/pkghub-archive-keyring.gpg"

build_one() {
  local pkg_dir="$1"
  local name stage payload version
  name="$(basename "$pkg_dir")"
  stage="$BUILD_DIR/$name"
  payload="$stage$TERMUX_PREFIX"

  rm -rf "$stage"
  mkdir -p "$stage/DEBIAN" "$payload"

  # Payload: every file under files/ is copied, *.in files are rendered.
  if [ -d "$pkg_dir/files" ]; then
    while IFS= read -r -d '' src; do
      local rel="${src#"$pkg_dir/files/"}"
      if [[ "$rel" == *.in ]]; then
        render_template "$src" "$payload/${rel%.in}"
      else
        mkdir -p "$(dirname "$payload/$rel")"
        cp -a "$src" "$payload/$rel"
      fi
    done < <(find "$pkg_dir/files" -type f -print0)
  fi

  # The configurator carries the archive key so apt can verify the mirror.
  if [ "$name" = "pkghub-repo" ] && [ -s "$KEY_FILE" ]; then
    install -Dm644 "$KEY_FILE" "$payload/share/pkghub/pkghub-archive-keyring.gpg"
  fi

  chmod 0755 "$payload"/bin/* 2>/dev/null || true

  render_template "$pkg_dir/control.in" "$stage/DEBIAN/control"
  local script
  for script in preinst postinst prerm postrm; do
    [ -f "$pkg_dir/$script.in" ] || continue
    render_template "$pkg_dir/$script.in" "$stage/DEBIAN/$script"
    chmod 0755 "$stage/DEBIAN/$script"
  done

  # Installed-Size is expected by apt tooling and package browsers.
  local size
  size="$(du -sk "$payload" | cut -f1)"
  printf 'Installed-Size: %s\n' "$size" >> "$stage/DEBIAN/control"

  version="$(awk '/^Version:/ {print $2}' "$stage/DEBIAN/control")"
  local arch
  arch="$(awk '/^Architecture:/ {print $2}' "$stage/DEBIAN/control")"

  mkdir -p "$POOL_DIR"
  local out="$POOL_DIR/${name}_${version}_${arch}.deb"
  rm -f "$POOL_DIR/${name}"_*_"${arch}.deb"
  dpkg-deb --root-owner-group -Zxz -b "$stage" "$out" >/dev/null
  log "built $(basename "$out") ($(du -h "$out" | cut -f1))"
}

main() {
  mkdir -p "$BUILD_DIR" "$POOL_DIR"
  export_pubkey
  local targets=()
  if [ "$#" -gt 0 ]; then
    for p in "$@"; do targets+=("$ROOT_DIR/packages/$p"); done
  else
    for p in "$ROOT_DIR"/packages/*/; do targets+=("${p%/}"); done
  fi
  for t in "${targets[@]}"; do
    [ -f "$t/control.in" ] || die "no control.in in $t"
    build_one "$t"
  done
}

main "$@"
