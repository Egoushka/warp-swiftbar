---
title: "Quickstart"
description: "Install SwiftBar and the plugin script on a Mac with Cloudflare WARP, and see the WARP status in the menu bar."
order: 2
section: "Get started"
---

You install SwiftBar, put one script in its plugin folder, and see the WARP icon in the menu bar.

## Requirements

- macOS, with the Cloudflare WARP app installed. The app provides `warp-cli` and the daemon.
- [SwiftBar](https://swiftbar.app).
- `jq`. It is built into macOS 15 and later; otherwise run `brew install jq`.

## Install

Install SwiftBar, then download the script into its plugin folder and make it executable:

```bash
brew install --cask swiftbar
```

```bash
curl -fsSL https://raw.githubusercontent.com/Egoushka/warp-swiftbar/main/warp.10s.sh -o "$HOME/Library/Application Support/SwiftBar/Plugins/warp.10s.sh"
```

```bash
chmod +x "$HOME/Library/Application Support/SwiftBar/Plugins/warp.10s.sh"
```

Use your own plugin folder if you picked a different one when SwiftBar first started. The `10s` in the file name is the refresh interval: SwiftBar runs the script every 10 seconds. To change it, rename the file (for example `warp.30s.sh`).

## Run it once

1. Open SwiftBar (or choose Refresh All from its menu). A shield icon appears in the menu bar.
2. Click it. The first lines show the status, such as `Connected`, and the actions that apply.

You can also run the script in a terminal. It prints the menu as text, in SwiftBar's plugin format:

```bash
bash "$HOME/Library/Application Support/SwiftBar/Plugins/warp.10s.sh"
```

## How you know it worked

- The first output line is ` | sfimage=lock.shield.fill` when WARP is connected, `arrow.triangle.2.circlepath` while connecting, and `shield.slash` when disconnected.
- The menu has a `Disconnect` item (or `Connect`, when WARP is off).
- If the menu says `warp-cli or jq not found on PATH` or `WARP daemon is not running` instead, go to [Troubleshooting](troubleshooting.md).

## Next

Try the menu items listed in [Configuration and menu reference](configuration.md#menu-items).
