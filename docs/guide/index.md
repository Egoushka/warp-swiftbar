---
title: "warp-swiftbar"
description: "A SwiftBar menu-bar plugin that shows and controls the Cloudflare WARP client, so you can quit the WARP app and keep the tunnel."
order: 1
section: "Get started"
---

warp-swiftbar is one shell script, [warp.10s.sh](../../warp.10s.sh), that [SwiftBar](https://swiftbar.app) runs every 10 seconds and draws as a menu-bar item. It talks to the WARP daemon through `warp-cli`, the same way the official app does.

## What it shows and does

- A status icon: connected, connecting, disconnected, or daemon down.
- Connect and disconnect. The item is hidden when your organization locks the switch.
- A countdown to your organization's auto-reconnect after a manual disconnect.
- The organization, the mode, the tunnel protocol, and a switcher for virtual networks.
- The split-tunnel list. Click an entry to copy it.
- A red "tailnet flapping" label when the network interface that carries `100.64.0.0/10` changes 3 or more times in 5 minutes ([Tailnet flapping](tailnet-flapping.md)).
- Freeze: stop and disable the WARP daemon so nothing can reconnect it ([Freeze WARP](freeze.md)).
- When the daemon is not running after a reboot: start it, or open Login Items.

## Who it is for

You use the Cloudflare WARP client (consumer or Zero Trust) on a Mac, and you would rather quit Cloudflare's app window and control the tunnel from the menu bar.

## What it is not

- It does not override Zero Trust policy. Auto-reconnect timers, locked switches, split-tunnel lists and mode come from your organization's device profile. The plugin shows them; your administrator changes them.
- It is not a WARP client. It needs the Cloudflare WARP app installed, because the daemon and `warp-cli` come with it.
- It runs on macOS only. It uses `launchctl`, `osascript`, `pbcopy` and `route`.

> [!WARNING]
> Freeze switches off the daemon that enforces your organization's policy. While frozen, that policy is not applied on this Mac. Use it only on a machine where that is yours to decide.

## Where it stands

Version 0.1.0 (the `xbar.version` line in the script). It is a single file, published with checksums on the [releases page](https://github.com/Egoushka/warp-swiftbar/releases); you can also download the script from the repository ([Quickstart](quickstart.md)). The test scripts, `test/flap.sh`, `test/freeze.sh` and `test/doctor.sh`, run without the network, an admin prompt or a daemon. I could not run the plugin against a live WARP client while writing these docs, so every menu behaviour below comes from reading the script and from those tests.

## Where to go next

- [Quickstart](quickstart.md)
- [Freeze WARP](freeze.md) and [Tailnet flapping](tailnet-flapping.md)
- [Configuration and menu reference](configuration.md)
- [Troubleshooting](troubleshooting.md)

## Report a problem

Open an issue at [github.com/Egoushka/warp-swiftbar/issues/new/choose](https://github.com/Egoushka/warp-swiftbar/issues/new/choose). Include:

- the plugin version (the `xbar.version` line in `warp.10s.sh`) and the SwiftBar version;
- your macOS version and the WARP app version (`warp-cli --version`);
- what the menu shows, and the output of `bash warp.10s.sh` run in a terminal;
- whether your WARP is consumer or Zero Trust.
