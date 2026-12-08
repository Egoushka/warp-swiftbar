---
title: "Freeze WARP"
description: "Stop and disable the WARP daemon so nothing, including your organization's auto-connect, can reconnect it, and undo it."
order: 3
section: "Guides"
---

Freeze stops the WARP daemon and tells launchd (the macOS service manager) to keep it disabled. The tunnel stays off after a reboot until you unfreeze.

> [!WARNING]
> The daemon is what enforces your organization's device profile. While frozen, that policy is not applied on this Mac. Use Freeze only on a machine where that is yours to decide.

## Freeze

1. Click the menu-bar item.
2. Choose `Freeze WARP (daemon off, the org can't reconnect it)`.
3. Enter your admin password in the macOS prompt.

The script runs `launchctl disable system/com.cloudflare.1dot1dot1dot1.macos.warp.daemon` and then `launchctl bootout` for the same job, as root, through an `osascript` admin prompt. Disabling matters because a bootout alone is undone by a reboot, or by anything that loads the job again (the comment at the `freeze` case in [warp.10s.sh](../../warp.10s.sh)).

You know it worked when the menu shows a snowflake icon and the line `WARP is frozen`.

## Unfreeze

Choose `Unfreeze (asks for admin password)`. The script enables the job, bootstraps `/Library/LaunchDaemons/com.cloudflare.1dot1dot1dot1.macos.warp.daemon.plist`, and runs `launchctl kickstart -k`. The `Start daemon now` item that appears when the daemon is down after a reboot runs the same steps.

You know it worked when the status icon returns to a connected or disconnected shield.

## Try it without a prompt

`test/freeze.sh` runs freeze, unfreeze and start-daemon with `WARP_SWIFTBAR_DRY_RUN=1`, which prints the root command instead of running it:

```bash
WARP_SWIFTBAR_DRY_RUN=1 bash warp.10s.sh freeze
bash test/freeze.sh
```

If you cancel the admin prompt, nothing changes, and the script does not report an error (its output is discarded).
