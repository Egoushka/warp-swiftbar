#!/bin/bash
# Prints the plugin's menu for made-up WARP states, so you can read it without a Mac or WARP.
# A stand-in warp-cli answers with the data below; nothing talks to a daemon or changes the network.
#   bash examples/preview.sh            all scenes
#   bash examples/preview.sh flapping   one scene: managed, paused, flapping, down, frozen
cd "$(dirname "$0")/.." || exit 1

# The plugin looks in these folders before anywhere else, so a real client there would answer instead.
if PATH=/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin command -v warp-cli >/dev/null; then
  echo "A real warp-cli is installed here. Run 'bash warp.10s.sh' to see your own menu." >&2
  exit 1
fi
command -v jq >/dev/null || { echo "preview needs jq" >&2; exit 1; }

dir=$(mktemp -d) || exit 1
trap 'rm -rf "$dir"' EXIT
mkdir -p "$dir/bin"
cat >"$dir/bin/warp-cli" <<'STUB'
#!/bin/bash
case "$*" in
  "--json status") [[ "$SCENE" == down ]] && exit 1
    if [[ "$SCENE" == paused ]]; then echo '{"status":"Disconnected","reason":"Manual Disconnection"}'
    else echo '{"status":"Connected"}'; fi ;;
  "--json settings") echo '{"settings":{"organization":"example-team","operation_mode":"WARP",
    "warp_tunnel_protocol":"MASQUE","auto_connect_after_min":15,"split_tunnel_mode":"Exclude",
    "split_tunnel_ips":[{"value":"192.0.2.0/24","description":"office printers"}],
    "split_tunnel_hosts":[{"host":"intranet.example.com"}]}}' ;;
  "--json vnet") echo '{"active_vnet_id":"a1","virtual_networks":[{"id":"a1","name":"default"},{"id":"b2","name":"staging"}]}' ;;
esac
STUB
chmod +x "$dir/bin/warp-cli"

# SwiftBar reads what follows "|" as styling and click actions. Keep it on the first line only.
# stderr is dropped: the script uses macOS options (pgrep -q) that Linux complains about.
menu() { PATH="$PATH:$dir/bin" bash warp.10s.sh 2>/dev/null | sed '2,$ s/ *| .*//'; }

for SCENE in ${1:-managed paused flapping down frozen}; do
  export SCENE SWIFTBAR_PLUGIN_CACHE_PATH="$dir/$SCENE" WARP_SWIFTBAR_FROZEN=0 WARP_SWIFTBAR_ROUTE_IFACE=utun3
  unset WARP_SWIFTBAR_NOW
  mkdir -p "$SWIFTBAR_PLUGIN_CACHE_PATH"
  echo "=== $SCENE"
  case "$SCENE" in
    paused) echo $(($(date +%s) - 300)) >"$SWIFTBAR_PLUGIN_CACHE_PATH/paused_at" ;;   # paused 5 minutes ago
    flapping)                                                                         # the route moves three times
      now=$(date +%s)
      for step in "40 utun3" "30 utun4" "20 utun3" "10 utun4"; do # seconds ago, interface
        read -r ago iface <<<"$step"
        WARP_SWIFTBAR_NOW=$((now - ago)) WARP_SWIFTBAR_ROUTE_IFACE=$iface bash warp.10s.sh flap-check
      done
      export WARP_SWIFTBAR_NOW=$now WARP_SWIFTBAR_ROUTE_IFACE=utun4 ;;
    frozen) export WARP_SWIFTBAR_FROZEN=1 ;;
    managed | down) ;;
    *) echo "unknown scene: $SCENE" >&2; exit 2 ;;
  esac
  menu
done
