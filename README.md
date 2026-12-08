# warp-swiftbar

A [SwiftBar](https://swiftbar.app) menu-bar plugin for the Cloudflare WARP client (consumer or Zero Trust),
so you can quit Cloudflare's GUI and keep the tunnel.

It talks to the WARP daemon through `warp-cli`, the same way the official app does.

Docs: <https://hrabovskyi.online/projects/warp-swiftbar/docs/>

- Status icon: connected, connecting, disconnected, daemon down
- Connect / disconnect (hidden when your org locks the switch)
- Countdown to your org's auto-reconnect after a manual disconnect
- Organization, mode, tunnel protocol, virtual-network switcher
- Split-tunnel list (click an entry to copy it)
- Red "tailnet flapping" label when the interface carrying `100.64.0.0/10` changes 3 or more times in 5 minutes
  (WARP and Tailscale fighting over the range), with a hint to use the userspace Tailscale node on SOCKS `127.0.0.1:1055`.
  `bash warp.10s.sh flap-check` is a dry run; `test/flap.sh` tests it without the network
- Freeze: stops and disables the WARP daemon (admin prompt), so nothing can reconnect it, the org's auto-connect
  included, even after a reboot. The menu then shows "WARP is frozen" with Unfreeze.
  `test/freeze.sh` tests it without an admin prompt or a daemon
- When the daemon isn't running after a reboot: start it (admin prompt) or open Login Items

## Install

```bash
brew install --cask swiftbar
```

```bash
tag=$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/Egoushka/warp-swiftbar/releases/latest); tag=${tag##*/}
```

```bash
mkdir -p "$HOME/Library/Application Support/SwiftBar/Plugins" && curl -fsSL "https://github.com/Egoushka/warp-swiftbar/releases/download/$tag/warp-swiftbar-$tag.tar.gz" | tar -xz -C "$HOME/Library/Application Support/SwiftBar/Plugins" --strip-components=1
```

```bash
chmod +x "$HOME/Library/Application Support/SwiftBar/Plugins/warp.10s.sh"
```

Use your own plugin folder if you picked a different one in SwiftBar. Needs `jq` (built into macOS 15+, otherwise `brew install jq`).
The `10s` in the file name is the refresh interval. The release also has a `.sha256` file next to the archive.

First run: SwiftBar picks the plugin up on its next refresh and shows the status icon. From a terminal:

```bash
"$HOME/Library/Application Support/SwiftBar/Plugins/warp.10s.sh" version
```

Something not working? `warp.10s.sh doctor` prints a redacted, paste-able report (version, macOS, checks). It sends nothing anywhere. Paste it into a bug report.

## Daemon missing after a reboot?

The daemon is a launchd job with `RunAtLoad`. If macOS doesn't start it at boot, check
**System Settings → General → Login Items & Extensions → Allow in the Background → Cloudflare WARP**.
Reinstalling the app "fixes" it only because it re-registers that background item.

## What it can't do

It can't override Zero Trust policy: auto-reconnect timers, locked switches, split-tunnel lists and mode
come from your organization's device profile. The plugin shows them; your admin changes them.
Freeze doesn't change any of that: it switches off the daemon that enforces it, so while frozen your
organization's policy is not applied on this Mac. Use it only on a machine where that is yours to decide.

## License

MIT
