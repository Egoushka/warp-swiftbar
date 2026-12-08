#!/bin/bash
# <xbar.title>Cloudflare WARP</xbar.title>
# <xbar.version>v0.1.0</xbar.version>
# <xbar.author>Yehor Hrabovskyi</xbar.author>
# <xbar.author.github>Egoushka</xbar.author.github>
# <xbar.desc>Status and controls for the Cloudflare WARP / Zero Trust client, so you can quit its GUI.</xbar.desc>
# <xbar.dependencies>warp-cli,jq</xbar.dependencies>
# <xbar.abouturl>https://github.com/Egoushka/warp-swiftbar</xbar.abouturl>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>

export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:$PATH"

DAEMON_LABEL="com.cloudflare.1dot1dot1dot1.macos.warp.daemon"
DAEMON_PLIST="/Library/LaunchDaemons/$DAEMON_LABEL.plist"
CACHE="${SWIFTBAR_PLUGIN_CACHE_PATH:-${TMPDIR:-/tmp}/warp-swiftbar}"
PAUSED_AT="$CACHE/paused_at"
SELF="$0"
mkdir -p "$CACHE"

# Tailnet route watch. WARP and Tailscale both want 100.64.0.0/10; when they fight, the
# interface carrying that range keeps changing. Log each change, call it a flap when
# FLAP_CHANGES or more land within FLAP_WINDOW seconds.
ROUTE_LOG="$CACHE/tailnet_route"
TAILNET_PROBE="${WARP_SWIFTBAR_PROBE:-100.100.100.100}"
SOCKS_PORT="${WARP_SWIFTBAR_SOCKS_PORT:-1055}"
FLAP_WINDOW=300
FLAP_CHANGES=3

# Sets FLAP_COUNT, ROUTE_NOW. WARP_SWIFTBAR_ROUTE_IFACE and WARP_SWIFTBAR_NOW stand in for
# the route table and the clock, so the logic runs without the network.
flap_update() {
  local now last
  now="${WARP_SWIFTBAR_NOW:-$(date +%s)}"
  ROUTE_NOW="${WARP_SWIFTBAR_ROUTE_IFACE:-$(route -n get "$TAILNET_PROBE" 2>/dev/null | awk '/interface:/{print $2}')}"
  ROUTE_NOW="${ROUTE_NOW:-none}"
  if [[ ! -s "$ROUTE_LOG" ]]; then
    echo "0 $ROUTE_NOW" >"$ROUTE_LOG"   # baseline, not a change
  else
    last=$(tail -n 1 "$ROUTE_LOG" | cut -d' ' -f2)
    if [[ "$ROUTE_NOW" != "$last" ]]; then
      echo "$now $ROUTE_NOW" >>"$ROUTE_LOG"
      tail -n 20 "$ROUTE_LOG" >"$ROUTE_LOG.tmp" && mv "$ROUTE_LOG.tmp" "$ROUTE_LOG"
    fi
  fi
  FLAP_COUNT=$(awk -v c=$((now - FLAP_WINDOW)) '$1 >= c' "$ROUTE_LOG" | wc -l | tr -d ' ')
}
flapping() { (( FLAP_COUNT >= FLAP_CHANGES )); }

# Runs a shell command as root through the macOS admin prompt. WARP_SWIFTBAR_DRY_RUN prints it instead.
as_root() {
  if [[ -n "${WARP_SWIFTBAR_DRY_RUN:-}" ]]; then echo "$1"; return 0; fi
  osascript -e "do shell script \"$1\" with administrator privileges" >/dev/null 2>&1
}

# Frozen = launchd has the daemon job disabled (see the freeze action). WARP_SWIFTBAR_FROZEN=1|0 stands in for launchd.
frozen() {
  case "${WARP_SWIFTBAR_FROZEN:-}" in 1) return 0 ;; 0) return 1 ;; esac
  launchctl print-disabled system 2>/dev/null | grep -Eq "\"$DAEMON_LABEL\" => (disabled|true)"
}

# --- doctor: one paste-able markdown report for a bug report. Sends nothing anywhere. ---
# The version is the one in the header above, so a release tag and the file cannot disagree.
plugin_version() { sed -n 's#.*<xbar.version>v\{0,1\}\(.*\)</xbar.version>.*#\1#p' "$SELF" | head -n 1; }

# Whatever the report holds passes through here first: home path, credentials in URLs, token-shaped
# strings, private and tailnet addresses and non-public host names never reach the output.
redact() {
  local text="$1" tilde='~'
  if [[ -n "${HOME:-}" && "$HOME" != "/" ]]; then text=${text//"$HOME"/$tilde}; fi
  sed -E \
    -e 's#([A-Za-z][A-Za-z0-9+.-]*://)[^/@[:space:]]+@#\1***@#g' \
    -e 's#(Bearer|Basic|Token|bearer|basic|token)[[:space:]]+[A-Za-z0-9._~+/=-]{8,}#\1 ***#g' \
    -e 's#([A-Za-z0-9_-]*(token|secret|password|passwd|apikey|api_key|TOKEN|SECRET|PASSWORD|PASSWD|APIKEY|API_KEY)[A-Za-z0-9_-]*[=:][[:space:]]*)[^[:space:]]+#\1***#g' \
    -e 's#(^|[^A-Za-z0-9])(gh[pousr]_|github_pat_|glpat-|xox[abprs]-|sk-|pk_|sk_|rk_|AKIA|ASIA|AIza|eyJ)[A-Za-z0-9_.-]{8,}#\1***#g' \
    -e 's#[A-Za-z0-9_+=-]{32,}#***#g' \
    -e 's#(^|[^0-9.])(100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])|10|192\.168|172\.(1[6-9]|2[0-9]|3[01]))(\.[0-9]+)+#\1<private-address>#g' \
    -e 's#[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.(lab|ts\.net|local|internal|lan|corp|home\.arpa)([^A-Za-z0-9-]|$)#<private-host>\3#g' \
    <<<"$text"
}

DOCTOR_CHECKS=""; DOCTOR_FAILS=0
doctor_check() { # name, ok|fail, one line
  [[ "$2" == fail ]] && DOCTOR_FAILS=$((DOCTOR_FAILS + 1))
  DOCTOR_CHECKS+="- $2 $1: $3"$'\n'
}

doctor() {
  local os arch commit dir name state out first rc report
  os="${WARP_SWIFTBAR_OS:-$(uname -s)}"
  arch=$(uname -m)
  commit="n/a (single-file install, the version names the build)"
  dir=$(cd "$(dirname "$SELF")" 2>/dev/null && pwd)
  if [[ -n "$dir" ]] && git -C "$dir" ls-files --error-unmatch "$(basename "$SELF")" >/dev/null 2>&1; then
    commit=$(git -C "$dir" rev-parse --short HEAD 2>/dev/null || echo unknown)
  fi

  if [[ "$os" == Darwin ]]; then doctor_check "macOS" ok "$(sw_vers -productVersion 2>/dev/null || echo Darwin)"
  else doctor_check "macOS" fail "this plugin needs macOS, found $os"; fi
  if command -v jq >/dev/null; then doctor_check "jq on PATH" ok "$(jq --version 2>/dev/null)"
  else doctor_check "jq on PATH" fail "not found; macOS 15+ has it built in, otherwise: brew install jq"; fi
  if command -v warp-cli >/dev/null; then
    doctor_check "warp-cli on PATH" ok "$(warp-cli --version 2>/dev/null | head -n 1)"
    if frozen; then
      doctor_check "WARP daemon" fail "frozen (disabled in launchd); choose Unfreeze in the menu"
    else
      out=$(warp-cli --json status 2>&1); rc=$?
      if command -v jq >/dev/null && jq -e .status >/dev/null 2>&1 <<<"$out"; then
        doctor_check "WARP daemon" ok "answers, status $(jq -r .status <<<"$out")"
      else
        first=$(head -n 1 <<<"$out")
        doctor_check "WARP daemon" fail "no usable answer from warp-cli status (exit $rc): ${first:-no output}"
      fi
    fi
  else
    doctor_check "warp-cli on PATH" fail "not found; install the Cloudflare WARP client"
    doctor_check "WARP daemon" fail "skipped, warp-cli is missing"
  fi
  if [[ -d "$CACHE" && -w "$CACHE" ]]; then doctor_check "cache folder" ok "writable"
  else doctor_check "cache folder" fail "not writable"; fi
  if [[ -x "$SELF" ]]; then doctor_check "plugin file" ok "executable"
  else doctor_check "plugin file" fail "not executable; run chmod +x on it"; fi
  if flap_update 2>/dev/null; then
    if flapping; then doctor_check "tailnet route" fail "flapping, $FLAP_COUNT changes in ${FLAP_WINDOW}s (now $ROUTE_NOW)"
    else doctor_check "tailnet route" ok "stable, $FLAP_COUNT changes in ${FLAP_WINDOW}s (now $ROUTE_NOW)"; fi
  else doctor_check "tailnet route" fail "route log could not be read or written"; fi

  report=$(
    echo "## Tool"
    echo "- name: warp-swiftbar"
    echo "- version: $(plugin_version)"
    echo "- commit: $commit"
    echo
    echo "## Platform"
    echo "- os: $os $(sw_vers -productVersion 2>/dev/null)"
    echo "- arch: $arch"
    echo "- runtime: bash $BASH_VERSION"
    echo
    echo "## Configuration"
    echo "Names only, never values."
    for name in SWIFTBAR_PLUGIN_CACHE_PATH WARP_SWIFTBAR_PROBE WARP_SWIFTBAR_SOCKS_PORT WARP_SWIFTBAR_DRY_RUN \
                WARP_SWIFTBAR_FROZEN WARP_SWIFTBAR_ROUTE_IFACE WARP_SWIFTBAR_NOW WARP_SWIFTBAR_OS; do
      state=unset; [[ -n "${!name:-}" ]] && state=set
      echo "- $name: $state"
    done
    echo
    echo "## Checks"
    printf '%s' "$DOCTOR_CHECKS"
  )
  redact "$report"
  (( DOCTOR_FAILS == 0 ))
}

# --- actions (menu items call the script back with an argument) ---
case "$1" in
  version)    echo "warp-swiftbar $(plugin_version)"; exit 0 ;;
  doctor)     doctor; exit $? ;;
  connect)    warp-cli connect >/dev/null 2>&1; rm -f "$PAUSED_AT"; exit 0 ;;
  disconnect) warp-cli disconnect >/dev/null 2>&1; date +%s >"$PAUSED_AT"; exit 0 ;;
  vnet)       warp-cli vnet "$2" >/dev/null 2>&1; exit 0 ;;
  copy)       printf '%s' "$2" | pbcopy; exit 0 ;;
  freeze)
    # The org's auto-connect lives inside the daemon, and bootout alone is undone by a reboot or by
    # anything that loads the job again. Disabling the job blocks both, so nothing can reconnect WARP.
    as_root "launchctl disable system/$DAEMON_LABEL; launchctl bootout system/$DAEMON_LABEL"
    exit 0 ;;
  start-daemon|unfreeze)
    # The daemon plist is RunAtLoad+KeepAlive; if launchd didn't load it at boot,
    # macOS background-item approval is usually off. Load and start it as root.
    # enable is a no-op unless the job was frozen, and a disabled job refuses to load.
    as_root "launchctl enable system/$DAEMON_LABEL; launchctl bootstrap system '$DAEMON_PLIST' 2>/dev/null; launchctl kickstart -k system/$DAEMON_LABEL"
    exit 0 ;;
  quit-gui)   osascript -e 'quit app "Cloudflare WARP"' >/dev/null 2>&1; exit 0 ;;
  open-gui)   open -a "Cloudflare WARP"; exit 0 ;;
  login-items) open "x-apple.systempreferences:com.apple.LoginItems-Settings.extension"; exit 0 ;;
  flap-check)  # dry run: detection only, exit 1 when flapping
    flap_update
    if flapping; then echo "flapping: $FLAP_COUNT route changes in ${FLAP_WINDOW}s (now $ROUTE_NOW)"; exit 1; fi
    echo "stable: $FLAP_COUNT route changes in ${FLAP_WINDOW}s (now $ROUTE_NOW)"; exit 0 ;;
esac

flap_update
# Menu-bar line: icon, plus a red label while the tailnet route flaps.
head_line() { if flapping; then echo "tailnet flapping | sfimage=$1 color=red"; else echo " | sfimage=$1"; fi; }
flap_menu() {
  flapping || return 0
  echo "Tailnet route is flapping ($FLAP_COUNT changes in $((FLAP_WINDOW / 60)) min, now $ROUTE_NOW) | color=red"
  if nc -z 127.0.0.1 "$SOCKS_PORT" 2>/dev/null; then
    echo "Fallback: reach the tailnet through the userspace node, SOCKS 127.0.0.1:$SOCKS_PORT | size=11"
  else
    echo "Fallback: the userspace Tailscale node is not listening on 127.0.0.1:$SOCKS_PORT, start it | size=11"
  fi
  echo "---"
}

# SwiftBar treats "|" as the parameter separator.
clean() { tr '|' '/' ; }
# shellcheck disable=SC2016  # single quotes are literal SwiftBar quoting
item() { echo "$1 | bash='$SELF' param1=$2 ${3:+param2='$3'} terminal=false refresh=true"; }

if ! command -v warp-cli >/dev/null || ! command -v jq >/dev/null; then
  head_line exclamationmark.shield
  echo "---"
  flap_menu
  echo "warp-cli or jq not found on PATH"
  echo "Install Cloudflare WARP | href=https://developers.cloudflare.com/cloudflare-one/team-and-resources/devices/warp/download-warp/"
  exit 0
fi

if frozen; then
  head_line snowflake
  echo "---"
  flap_menu
  echo "WARP is frozen"
  echo "Daemon stopped and disabled: the org can't reconnect it, even after a reboot | size=11"
  item "Unfreeze (asks for admin password)" unfreeze
  exit 0
fi

status_json=$(warp-cli --json status 2>/dev/null)
if ! jq -e .status >/dev/null 2>&1 <<<"$status_json"; then
  head_line exclamationmark.shield
  echo "---"
  flap_menu
  echo "WARP daemon is not running"
  echo "Usually: Cloudflare WARP is off under Login Items → Allow in the Background | size=11"
  item "Start daemon now (asks for admin password)" start-daemon
  item "Open Login Items settings…" login-items
  exit 0
fi

status=$(jq -r .status <<<"$status_json")
reason=$(jq -r '.reason // empty' <<<"$status_json")
settings=$(warp-cli --json settings 2>/dev/null | jq '.settings')
s() { jq -r "$1 // empty" <<<"$settings"; }

case "$status" in
  Connected)  icon="lock.shield.fill"; rm -f "$PAUSED_AT" ;;
  Connecting) icon="arrow.triangle.2.circlepath" ;;
  *)          icon="shield.slash" ;;
esac
head_line "$icon"
echo "---"
flap_menu

echo "${status}${reason:+ — $reason}"

# The org's "auto connect" policy turns WARP back on N minutes after a manual disconnect.
auto_min=$(s .auto_connect_after_min)
if [[ "$status" == Disconnected && "${auto_min:-0}" -gt 0 ]]; then
  approx=""
  if [[ ! -f "$PAUSED_AT" ]]; then date +%s >"$PAUSED_AT"; approx="~"; fi
  left=$(( auto_min - ( $(date +%s) - $(cat "$PAUSED_AT") ) / 60 ))
  (( left < 0 )) && left=0
  echo "Org reconnects it in ${approx}${left} min | size=11"
fi

if [[ "$(s .switch_locked)" == true ]]; then
  echo "Switch locked by your organization | size=11"
elif [[ "$status" == Connected || "$status" == Connecting ]]; then
  if [[ "${auto_min:-0}" -gt 0 ]]; then
    # Under an auto-connect policy a disconnect is a timed pause, not an off switch.
    item "Emergency pause (reconnects in $auto_min min)" disconnect
  else
    item "Disconnect" disconnect
  fi
else
  item "Connect" connect
fi

echo "---"
org=$(s .organization)
[[ -n "$org" ]] && echo "Organization: $org | size=12"
echo "Mode: $(s .operation_mode)  ·  $(s .warp_tunnel_protocol) | size=12"

vnets=$(warp-cli --json vnet 2>/dev/null)
if [[ $(jq '.virtual_networks | length' <<<"$vnets" 2>/dev/null) -gt 1 ]]; then
  active=$(jq -r .active_vnet_id <<<"$vnets")
  echo "Virtual network"
  jq -r '.virtual_networks[] | "\(.id)\t\(.name)"' <<<"$vnets" | clean | while IFS=$'\t' read -r id name; do
    item "--$name" vnet "$id" | sed "s/refresh=true/refresh=true checked=$([[ $id == "$active" ]] && echo true || echo false)/"
  done
fi

mode=$(s .split_tunnel_mode)
echo "Split tunnel ($mode)"
jq -r '(.split_tunnel_ips // [])[], (.split_tunnel_hosts // [])[] | "\(.value // .address // .host)\t\(.description // "")"' <<<"$settings" \
  | clean | while IFS=$'\t' read -r value desc; do
    item "--$value${desc:+  ($desc)}" copy "$value"
  done

echo "---"
item "Freeze WARP (daemon off, the org can't reconnect it)" freeze
if pgrep -xq "Cloudflare WARP"; then
  item "Quit official WARP app (tunnel keeps running)" quit-gui
else
  item "Open official WARP app" open-gui
fi
echo "Refresh | refresh=true"
