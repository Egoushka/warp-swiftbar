#!/bin/bash
# Exercises `doctor`: the exit code follows the checks, and no planted secret reaches the report.
# A fake warp-cli stands in for the daemon, so no WARP client and no network are needed.
cd "$(dirname "$0")/.." || exit 1
fail=0 n=0
check() { # name, expected exit, expected substring, actual exit, actual output
  n=$((n + 1))
  if [[ "$4" != "$2" || "$5" != *"$3"* ]]; then echo "not ok $n - $1: exit $4, '$5'"; fail=1; else echo "ok $n - $1"; fi
}
refute() { # name, forbidden substring, actual output
  n=$((n + 1))
  if [[ "$3" == *"$2"* ]]; then echo "not ok $n - $1: found '$2' in the report"; fail=1; else echo "ok $n - $1"; fi
}
dir=$(mktemp -d "${TMPDIR:-/tmp}/warp-doctor.XXXXXX") || exit 1; trap 'rm -rf "$dir"' EXIT
mkdir -p "$dir/bin" "$dir/home" "$dir/cache"
chmod +x warp.10s.sh 2>/dev/null
script="$PWD/warp.10s.sh"
jq_dir=$(dirname "$(command -v jq)")

fake_warp() { # body of the fake warp-cli
  printf '#!/bin/bash\n%s\n' "$1" >"$dir/bin/warp-cli"; chmod +x "$dir/bin/warp-cli"
}
doctor() { # runs doctor with only the fake warp-cli, jq and the system tools on PATH
  HOME="$dir/home" PATH="$dir/bin:$jq_dir:/usr/bin:/bin" WARP_SWIFTBAR_OS=Darwin \
    SWIFTBAR_PLUGIN_CACHE_PATH="$dir/cache" bash "$script" doctor 2>&1
}

fake_warp 'case "$1" in --version) echo "warp-cli 2099.1";; --json) echo "{\"status\":\"Connected\"}";; esac'
out=$(doctor); rc=$?
check "all checks pass: exit 0" 0 "## Checks" $rc "$out"
for section in "## Tool" "## Platform" "## Configuration" "## Checks" "- version: 0.1.0"; do
  check "report has '$section'" 0 "$section" 0 "$out"
done
refute "a passing run lists no failure" "- fail" "$out"

# A failing check: the daemon gives no JSON.
fake_warp 'echo "WARP daemon is not running"; exit 1'
out=$(doctor); rc=$?
check "daemon down: exit 1" 1 "- fail WARP daemon" $rc "$out"

# A failing check: not macOS.
fake_warp 'echo "{\"status\":\"Connected\"}"'
out=$(HOME="$dir/home" PATH="$dir/bin:$jq_dir:/usr/bin:/bin" WARP_SWIFTBAR_OS=Linux SWIFTBAR_PLUGIN_CACHE_PATH="$dir/cache" bash "$script" doctor 2>&1); rc=$?
check "not macOS: exit 1" 1 "- fail macOS" $rc "$out"

# Planted secrets: in the environment, in the daemon's own error text and under the home folder.
fake_warp "echo 'error: https://admin:hunter2pass@vpn.corp.lab/x token=sekrit-token-value 100.64.12.34 192.168.1.50 10.9.8.7 AKIAFAKEFAKEFAKE1234 Bearer abcdef1234567890xyz $dir/home/.warp/state ghp_FAKEFAKEFAKEFAKE123456 host.tail1234.ts.net'; exit 1"
mkdir -p "$dir/home/.warp"; echo "password=in-a-config-file-4711" >"$dir/home/.warp/config"
out=$(GITHUB_TOKEN=ghp_PLANTEDPLANTEDPLANTED99 AWS_SECRET_ACCESS_KEY=planted/aws+secret/key/0123456789ABCD \
  WARP_SWIFTBAR_PROBE=planted-probe.corp.lab WARP_SWIFTBAR_SOCKS_PORT=planted-port-8765 doctor); rc=$?
check "planted secrets: report still prints" 1 "- fail WARP daemon" $rc "$out"
for secret in hunter2pass sekrit-token-value 100.64.12.34 192.168.1.50 10.9.8.7 AKIAFAKEFAKEFAKE1234 abcdef1234567890xyz \
  ghp_FAKEFAKEFAKEFAKE123456 host.tail1234.ts.net vpn.corp.lab ghp_PLANTEDPLANTEDPLANTED99 planted/aws+secret planted-probe planted-port-8765 \
  in-a-config-file-4711 "$dir/home"; do
  refute "no leak of $secret" "$secret" "$out"
done
check "home path shows as ~" 1 "~/.warp/state" 1 "$out"
check "set variables are named, not valued" 0 "- WARP_SWIFTBAR_PROBE: set" 0 "$out"
echo "1..$n"   # the landing counts the tests by these lines (TAP)
exit $fail
