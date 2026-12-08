---
title: "Configuration and menu reference"
description: "Every menu item, script argument, environment variable and file the warp-swiftbar plugin uses."
order: 5
section: "Reference"
---

The plugin has no config file. Its behaviour comes from `warp-cli`, your organization's device profile and the environment variables below.

## Menu items

| Item | Shown when | Does |
|---|---|---|
| Status line | always | the `warp-cli --json status` status, plus the reason when there is one |
| Org reconnects it in N min | disconnected and the org sets an auto-connect time | counts down from the disconnect; `~` marks an estimate |
| Switch locked by your organization | the profile locks the switch | replaces the connect and disconnect items |
| Disconnect | connected or connecting, no auto-connect time | `warp-cli disconnect` |
| Emergency pause (reconnects in N min) | connected, auto-connect time set | the same disconnect, as a timed pause |
| Connect | disconnected | `warp-cli connect` |
| Organization, Mode | always (organization only when set) | read-only |
| Virtual network | more than one virtual network | `warp-cli vnet <id>`; the active one is checked |
| Split tunnel (mode) | always | each entry copies its value |
| Freeze WARP | WARP is running | [Freeze WARP](freeze.md) |
| Quit official WARP app / Open official WARP app | depends on whether `Cloudflare WARP` is running | quits or opens the GUI; the tunnel keeps running |
| Refresh | always | reruns the script |

## Script arguments

SwiftBar calls the script back with these when you click a menu item. You can run them in a terminal too.

| Argument | Does |
|---|---|
| `connect` | `warp-cli connect`, and clears the saved disconnect time |
| `disconnect` | `warp-cli disconnect`, and saves the time for the countdown |
| `vnet <id>` | `warp-cli vnet <id>` |
| `copy <text>` | copies the text with `pbcopy` |
| `freeze` | disable and boot out the daemon, as root |
| `unfreeze`, `start-daemon` | enable, bootstrap and kickstart the daemon, as root |
| `quit-gui`, `open-gui` | quit or open the `Cloudflare WARP` app |
| `login-items` | open the Login Items settings pane |
| `flap-check` | dry run of flap detection, exit 1 when flapping |

## Environment variables

| Variable | Default | Meaning |
|---|---|---|
| `SWIFTBAR_PLUGIN_CACHE_PATH` | set by SwiftBar; else `${TMPDIR:-/tmp}/warp-swiftbar` | where the script keeps `paused_at` and the `tailnet_route` log |
| `WARP_SWIFTBAR_PROBE` | `100.100.100.100` | the address whose route interface is watched |
| `WARP_SWIFTBAR_SOCKS_PORT` | `1055` | the local port checked for the userspace Tailscale node |
| `WARP_SWIFTBAR_DRY_RUN` | unset | when set, root commands are printed instead of run |
| `WARP_SWIFTBAR_FROZEN` | unset | `1` or `0` stands in for launchd's frozen state (tests) |
| `WARP_SWIFTBAR_NOW`, `WARP_SWIFTBAR_ROUTE_IFACE` | unset | a fixed clock and route interface (tests) |

The script sets `PATH` to `/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin` plus your own, so `warp-cli` and `jq` are found from SwiftBar.

## Fixed values

| Name | Value |
|---|---|
| Daemon label | `com.cloudflare.1dot1dot1dot1.macos.warp.daemon` |
| Daemon plist | `/Library/LaunchDaemons/com.cloudflare.1dot1dot1dot1.macos.warp.daemon.plist` |
| Flap window | 300 seconds |
| Flap threshold | 3 changes |

To change the flap window or threshold, edit `FLAP_WINDOW` and `FLAP_CHANGES` at the top of the script. They are not environment variables.
