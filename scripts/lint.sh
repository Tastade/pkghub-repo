#!/usr/bin/env bash
# Syntax-check every shell script, including the *.in templates.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

status=0
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

rendered=()

check() {
  local file="$1" shell="$2"
  if ! "$shell" -n "$file"; then
    warn "syntax error in $file"
    status=1
  fi
}

for f in "$ROOT_DIR"/scripts/*.sh; do
  check "$f" bash
done

# Templates are rendered first: placeholders are not valid shell on their own.
while IFS= read -r -d '' src; do
  case "$src" in *.html.in|*control.in) continue ;; esac
  out="$tmp/$(echo "${src#"$ROOT_DIR/"}" | tr '/' '_')"
  out="${out%.in}"
  render_template "$src" "$out"
  check "$out" sh
  # The env file is sourced data, not a script — nothing to shellcheck there.
  case "$src" in *.env.in) continue ;; esac
  rendered+=("$out")
done < <(find "$ROOT_DIR/packages" "$ROOT_DIR/site" -name '*.in' -print0)

if command -v shellcheck >/dev/null 2>&1; then
  log "running shellcheck"
  shellcheck -S warning -e SC1090,SC1091,SC2034 \
    "$ROOT_DIR"/scripts/*.sh "${rendered[@]}" || status=1
else
  warn "shellcheck not installed — syntax check only"
fi

[ "$status" -eq 0 ] && log "lint passed"
exit "$status"
