---
title: "Troubleshooting"
description: "Fix a plugin that shows warp-cli or jq not found, a daemon that is not running, a frozen WARP, or a locked switch."
order: 6
section: "Reference"
---

Run the script in a terminal first. It prints what the menu would show:

```bash
bash "$HOME/Library/Application Support/SwiftBar/Plugins/warp.10s.sh"
```

## The menu says "warp-cli or jq not found on PATH"

The icon is an exclamation shield and the menu offers `Install Cloudflare WARP`. The script needs both `warp-cli` and `jq`. `warp-cli` comes with the Cloudflare WARP app. `jq` is built into macOS 15 and later; otherwise run `brew install jq`. The script adds `/usr/local/bin` and `/opt/homebrew/bin` to `PATH`, so a Homebrew install is found. If yours lives elsewhere, add it to the `export PATH=` line at the top of the script.

## The menu says "WARP daemon is not running"

`warp-cli --json status` returned nothing the script could read. After a reboot, the usual cause is that macOS did not start the daemon, because Cloudflare WARP is off under **System Settings → General → Login Items & Extensions → Allow in the Background**. The daemon is a launchd job set to run at load. Do one of these:

1. Choose `Open Login Items settings…` and switch **Cloudflare WARP** on.
2. Choose `Start daemon now (asks for admin password)`.

Reinstalling the WARP app appears to fix it only because it registers that background item again. You know it worked when the menu shows a status line instead.

## The menu says "WARP is frozen"

You, or the Freeze item, disabled the daemon. Choose `Unfreeze (asks for admin password)`. See [Freeze WARP](freeze.md). If the admin prompt is cancelled or the password is wrong, nothing changes and no error shows; run it again.

## Connect or Disconnect is missing and "Switch locked by your organization" shows

Your Zero Trust device profile locks the switch. The plugin cannot change it; ask your administrator.

## Disconnect turns into "Emergency pause" and WARP comes back on its own

Your organization sets an auto-connect time. After a manual disconnect, the daemon reconnects after that many minutes, and the menu shows `Org reconnects it in N min`. The `~` before the number means the plugin did not see you disconnect, so it counts from the first time it noticed. Freeze is the only item that stops the reconnect, with the policy consequences in [Freeze WARP](freeze.md).

## The menu bar shows "tailnet flapping"

The route for `100.64.0.0/10` changed 3 or more times in 5 minutes. See [Tailnet flapping](tailnet-flapping.md).

## The virtual network or split-tunnel list is missing

The virtual network switcher only appears when `warp-cli --json vnet` lists more than one network. The split-tunnel entries come from `warp-cli --json settings`. If your WARP version prints different JSON, the lists can be empty; I did not verify other versions.

## Report a problem

Open an issue at [github.com/Egoushka/warp-swiftbar/issues/new/choose](https://github.com/Egoushka/warp-swiftbar/issues/new/choose). Include:

- the plugin version (the `xbar.version` line in `warp.10s.sh`) and the SwiftBar version;
- your macOS version and `warp-cli --version`;
- the output of `bash warp.10s.sh` in a terminal;
- whether your WARP is consumer or Zero Trust.
