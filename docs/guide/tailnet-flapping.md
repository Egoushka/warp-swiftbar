---
title: "Tailnet flapping"
description: "Detect when WARP and Tailscale fight over 100.64.0.0/10, read the red menu label, and check it from a terminal."
order: 4
section: "Guides"
---

WARP and Tailscale both want the address range `100.64.0.0/10`. When they fight, the network interface that carries that range keeps changing. The plugin logs each change and shows a red label when it happens often.

## How it decides

On every refresh the script asks `route -n get 100.100.100.100` which interface carries the route and appends a line to a log when the answer changes. The first sample is a baseline, not a change. A flap is 3 or more changes within 300 seconds (`FLAP_CHANGES` and `FLAP_WINDOW` in [warp.10s.sh](../../warp.10s.sh)). The log keeps the last 20 lines.

## What you see

- The menu-bar item shows `tailnet flapping` in red.
- The first menu line reads `Tailnet route is flapping (N changes in 5 min, now <interface>)`.
- A hint line says whether a userspace Tailscale node is listening on `127.0.0.1:1055`. If it is, the hint tells you to reach the tailnet through SOCKS on that address. If not, it says to start the node.

The fix the hint points at is a Tailscale node running in userspace mode with a SOCKS proxy on port 1055. This repository does not install or configure that node.

## Check from a terminal

`flap-check` is a dry run. It samples once and exits 1 when flapping:

```bash
bash warp.10s.sh flap-check
```

```text
stable: 0 route changes in 300s (now en0)
```

Run it several times while the route changes and you see `flapping: 3 route changes in 300s (now utun4)`. The interface names are examples. `test/flap.sh` runs the same logic against a fake clock and a fake route table; run `bash test/flap.sh` and expect `ok` on every line.

## Change the probe address or SOCKS port

Set `WARP_SWIFTBAR_PROBE` (default `100.100.100.100`) or `WARP_SWIFTBAR_SOCKS_PORT` (default `1055`) in the environment of SwiftBar's plugin process. See [Configuration and menu reference](configuration.md#environment-variables).
