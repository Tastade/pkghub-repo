#!/usr/bin/env bash
# End-to-end check of the produced archive: build it, point a throw-away apt
# instance at file://dist and make sure the packages resolve and are trusted.
#
# The host architecture is added to the archive so that the local apt (running
# on a normal Linux box, not on Termux) accepts the index.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

need apt-get
need dpkg-deb

HOST_ARCH="$(dpkg --print-architecture)"
export PKGHUB_ARCHS="$REPO_ARCHS $HOST_ARCH"
export PKGHUB_REPO_URL="file://$DIST_DIR"

"$ROOT_DIR/scripts/build-all.sh"

root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT
mkdir -p "$root/etc/apt/preferences.d" "$root/var/lib/apt/lists/partial" \
         "$root/var/cache/apt/archives/partial" "$root/var/lib/dpkg"
: > "$root/var/lib/dpkg/status"

if [ -s "$DIST_DIR/pkghub-archive-keyring.gpg" ]; then
  opts="[signed-by=$DIST_DIR/pkghub-archive-keyring.gpg]"
else
  opts="[trusted=yes]"
fi
printf 'deb %s file://%s %s %s\n' "$opts" "$DIST_DIR" "$REPO_SUITE" \
  "${REPO_COMPONENTS%% *}" > "$root/etc/apt/sources.list"

apt_opts=(
  -o "Dir::Etc::sourcelist=$root/etc/apt/sources.list"
  -o "Dir::Etc::sourceparts=-"
  -o "Dir::Etc::preferencesparts=$root/etc/apt/preferences.d"
  -o "Dir::State::lists=$root/var/lib/apt/lists"
  -o "Dir::State::status=$root/var/lib/dpkg/status"
  -o "Dir::Cache=$root/var/cache/apt"
  -o "APT::Get::List-Cleanup=0"
  -o "APT::Architecture=$HOST_ARCH"
)

log "apt-get update against the local archive"
apt-get "${apt_opts[@]}" update

for pkg in pkghub-repo hello-pkghub; do
  log "resolving $pkg"
  policy="$(apt-cache "${apt_opts[@]}" policy "$pkg")"
  sed 's/^/    /' <<< "$policy"
  grep -q "Candidate: [0-9]" <<< "$policy" ||
    die "$pkg is not installable from the archive"
done

log "inspecting the configurator payload"
deb="$(ls -1 "$DIST_DIR/pool/${REPO_COMPONENTS%% *}"/pkghub-repo_*_all.deb | tail -n1)"
contents="$(dpkg-deb -c "$deb")"
awk '{print "    " $NF}' <<< "$contents"
grep -q "${TERMUX_PREFIX#/}/bin/pkghub" <<< "$contents" ||
  die "pkghub helper missing from the package"
dpkg-deb -I "$deb" postinst >/dev/null || die "postinst missing"

log "checking the rendered apt source line"
dpkg-deb --fsys-tarfile "$deb" | tar -xO ".${TERMUX_PREFIX}/share/pkghub/pkghub.env" |
  sed 's/^/    /'

log "all local checks passed"
