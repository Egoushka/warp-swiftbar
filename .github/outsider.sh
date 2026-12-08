#!/usr/bin/env bash
# Clean-install check: installs warp-swiftbar the way README says, from the latest published release, as a
# stranger would (fresh HOME, empty folder, bare PATH, nothing from this checkout), then runs it once and
# runs `warp.10s.sh doctor`. Exit 0 only when all of it worked. A missing release is a failure, not a skip.
# Optional: GH_TOKEN lifts the GitHub API rate limit. macOS only (the plugin is for SwiftBar).
set -euo pipefail

repo=Egoushka/warp-swiftbar
name=warp-swiftbar

if [[ -z "${OUTSIDER_CLEAN:-}" ]]; then
  self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
  work=$(mktemp -d)
  mkdir -p "$work/home" "$work/cwd" "$work/tmp"
  cd "$work/cwd"
  exec env -i HOME="$work/home" TMPDIR="$work/tmp" PATH=/usr/bin:/bin:/usr/sbin:/sbin \
    OUTSIDER_CLEAN=1 OUTSIDER_WORK="$work" ${GH_TOKEN:+GH_TOKEN="$GH_TOKEN"} \
    ${WARP_SWIFTBAR_OS:+WARP_SWIFTBAR_OS="$WARP_SWIFTBAR_OS"} bash "$self"
fi
trap 'rm -rf "$OUTSIDER_WORK"' EXIT

step() { printf '\n== %s\n' "$*"; }
die() { printf 'OUTSIDER-FAIL: %s\n' "$*" >&2; exit 1; }

os="${WARP_SWIFTBAR_OS:-$(uname -s)}"
[[ "$os" == Darwin ]] || die "$name is a macOS SwiftBar plugin; run this check on macOS (outsider.yml uses a macOS runner), found $os"
command -v curl >/dev/null || die "curl is not on the bare PATH"

step "latest release of $repo"
auth=(); [[ -n "${GH_TOKEN:-}" ]] && auth=(-H "Authorization: Bearer $GH_TOKEN")
api=$(curl -sS ${auth[@]+"${auth[@]}"} -w '\n%{http_code}' "https://api.github.com/repos/$repo/releases/latest") || die "cannot reach api.github.com"
code=${api##*$'\n'}; body=${api%$'\n'*}
case "$code" in
  200) ;;
  404) die "$repo has no published release yet: nothing a stranger could install" ;;
  403|429) die "GitHub API rate limit (HTTP $code); set GH_TOKEN and run again" ;;
  *) die "release lookup answered HTTP $code" ;;
esac
tag=$(sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' <<<"$body" | head -n 1)
[[ -n "$tag" ]] || die "the release answer has no tag_name"
echo "latest: $tag"

step "download and verify the release asset (the README install)"
asset="$name-$tag.tar.gz"
base="https://github.com/$repo/releases/download/$tag"
mkdir -p "$HOME/dl"
curl -fsSL "$base/$asset" -o "$HOME/dl/$asset" || die "release $tag has no asset $asset"
curl -fsSL "$base/$asset.sha256" -o "$HOME/dl/$asset.sha256" || die "release $tag has no checksum $asset.sha256"
if command -v shasum >/dev/null; then (cd "$HOME/dl" && shasum -a 256 -c "$asset.sha256")
elif command -v sha256sum >/dev/null; then (cd "$HOME/dl" && sha256sum -c "$asset.sha256")
else die "no shasum or sha256sum to verify the download"; fi

plugins="$HOME/Library/Application Support/SwiftBar/Plugins"
mkdir -p "$plugins"
tar -xzf "$HOME/dl/$asset" -C "$plugins" --strip-components=1
chmod +x "$plugins/warp.10s.sh"
[[ -f "$plugins/warp.10s.sh" ]] || die "the archive holds no warp.10s.sh"

step "version matches the tag"
got=$("$plugins/warp.10s.sh" version)
echo "$got"
[[ "$got" == "$name ${tag#v}" ]] || die "version prints '$got', the release is $tag"

# Cloudflare's client cannot be installed on a runner (system extension, enrolment), so when none is
# on the machine a stand-in answers the three warp-cli calls the plugin makes.
if ! command -v warp-cli >/dev/null; then
  step "no warp-cli here: using a stand-in that answers status, settings and vnet"
  mkdir -p "$HOME/bin"
  cat >"$HOME/bin/warp-cli" <<'STUB'
#!/bin/bash
case "$*" in
  --version) echo "warp-cli stand-in" ;;
  "--json status") echo '{"status":"Connected"}' ;;
  "--json settings") echo '{"settings":{"operation_mode":"WARP","warp_tunnel_protocol":"WireGuard","split_tunnel_mode":"Exclude"}}' ;;
  "--json vnet") echo '{"virtual_networks":[],"active_vnet_id":""}' ;;
  *) exit 0 ;;
esac
STUB
  chmod +x "$HOME/bin/warp-cli"
  export PATH="$HOME/bin:$PATH"
fi

step "first run, as SwiftBar runs it"
export SWIFTBAR_PLUGIN_CACHE_PATH="$HOME/cache"
menu=$("$plugins/warp.10s.sh") || die "the plugin exited non-zero on its first run"
echo "$menu"
grep -q 'sfimage=lock.shield.fill' <<<"$menu" || die "the menu has no connected icon line"
grep -q '^Connected' <<<"$menu" || die "the menu does not show the status"

step "doctor"
"$plugins/warp.10s.sh" doctor || die "doctor reported a failing check"

echo
echo "OUTSIDER-OK: $name $tag installs and runs from the published release"
