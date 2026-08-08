#!/usr/bin/env bash
# Render the landing page and helper files that are published next to the
# archive (GitHub Pages serves dist/ as the site root).

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

COMPONENT="${REPO_COMPONENTS%% *}"

mkdir -p "$DIST_DIR"

render_template "$ROOT_DIR/site/index.html.in" "$DIST_DIR/index.html"
render_template "$ROOT_DIR/site/install.sh.in" "$DIST_DIR/install.sh"
chmod 0755 "$DIST_DIR/install.sh"

# Stable download URL for the configurator, used by install.sh and the docs.
latest="$(ls -1 "$DIST_DIR/pool/$COMPONENT"/pkghub-repo_*_all.deb 2>/dev/null | tail -n1 || true)"
if [ -n "$latest" ]; then
  cp -f "$latest" "$DIST_DIR/pkghub-repo-latest.deb"
  log "published $(basename "$latest") as pkghub-repo-latest.deb"
else
  warn "configurator package not found in the pool"
fi

# Jekyll would hide the dists/ and pool/ directories on GitHub Pages.
touch "$DIST_DIR/.nojekyll"

log "site rendered into $DIST_DIR"
