<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/banner-dark.svg">
  <img alt="warp-swiftbar: A SwiftBar menu-bar plugin that shows the Cloudflare WARP client's state and controls it, so you can quit the WARP app and keep the tunnel." src=".github/readme/banner-light.svg" width="100%">
</picture>

<p>
  <a href="LICENSE"><img alt="Licence: MIT" src="https://img.shields.io/badge/licence-MIT-5f5a51"></a>
</p>

A SwiftBar menu-bar plugin that shows the Cloudflare WARP client's state and controls it, so you can quit the WARP app and keep the tunnel.

This plugin is one shell
script, `warp.10s.sh`, that [SwiftBar](https://swiftbar.app) runs every 10 seconds. It talks to the WARP daemon
through `warp-cli`, the same way the official app does, and draws the result as a menu-bar item.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/demo-dark.svg">
  <img alt="Terminal recording: the flap tests and the flap-check dry run, recorded from this repo" src=".github/readme/demo-light.svg">
</picture>

<sub>A real run of the plugin's own checks on Linux, recorded by the README kit from <a href="test/flap.sh">test/flap.sh</a> and the script's <code>flap-check</code> command. The menu bar itself needs a Mac.</sub>

## Quickstart

This runs the plugin's tests on any machine with bash and git, without a Mac, WARP or SwiftBar. The tests put a fake
`warp-cli` and a fake clock in place of the daemon and the network.

```sh
git clone --depth 1 https://github.com/Egoushka/warp-swiftbar && cd warp-swiftbar
bash warp.10s.sh version
bash test/flap.sh
bash test/freeze.sh
bash warp.10s.sh flap-check
```

Each test prints `ok` or `FAIL` per case and exits non-zero on a failure. `test/doctor.sh` also needs `jq`.

### Use it in the menu bar

This part needs a Mac with SwiftBar and the Cloudflare WARP client (consumer or Zero Trust), so it is not part of the
checked quickstart above.

```text
brew install --cask swiftbar
git clone https://github.com/Egoushka/warp-swiftbar
cp warp-swiftbar/warp.10s.sh "$HOME/Library/Application Support/SwiftBar/Plugins/"
chmod +x "$HOME/Library/Application Support/SwiftBar/Plugins/warp.10s.sh"
```

Use your own plugin folder if you picked a different one in SwiftBar. The plugin needs `warp-cli` and `jq` (`jq` is
built into macOS 15 and later, otherwise `brew install jq`). SwiftBar picks the file up on its next refresh; the `10s`
in the file name is the refresh interval. Run `warp.10s.sh doctor` for a redacted report you can paste into a bug
report; it sends nothing anywhere. No release archive is published yet, so installing from a clone is the way.

## What it does

- Shows the connection as a status icon: connected, connecting, disconnected, daemon down.
- Connects and disconnects. The item is hidden when your organization locks the switch.
- Counts down to your organization's auto-reconnect after a manual disconnect.
- Shows the organization, mode, tunnel protocol and a virtual-network switcher, and the split-tunnel list (click an
  entry to copy it).
- Shows a red "tailnet flapping" label when the interface that carries the Tailscale address range changes 3 or more
  times in 5 minutes, which is WARP and Tailscale fighting over the range. `bash warp.10s.sh flap-check` is a dry run;
  `test/flap.sh` tests it without the network ([Tailnet flapping](docs/guide/tailnet-flapping.md)).
- Freezes WARP: stops and disables the daemon (admin prompt) so nothing can reconnect it, even after a reboot.
  `test/freeze.sh` tests it without an admin prompt or a daemon ([Freeze WARP](docs/guide/freeze.md)).
- When the daemon is not running after a reboot, offers to start it (admin prompt) or open Login Items
  ([Troubleshooting](docs/guide/troubleshooting.md)).

## What it does not do

- It does not override Zero Trust policy. Auto-reconnect timers, locked switches, split-tunnel lists and mode come from
  your organization's device profile; the plugin shows them and your admin changes them.
- Freeze does not change that either: it switches off the daemon that enforces the policy, so while frozen your
  organization's policy is not applied on that Mac. Use it only on a machine where that is yours to decide.
- It does not replace the WARP client. It needs the client and its daemon installed.
- It runs only on macOS under SwiftBar. The tests run elsewhere because they fake the daemon, the clock and the routes.

## Docs

The guide is in [docs/guide](docs/guide/index.md) and on <https://hrabovskyi.online/projects/warp-swiftbar/docs/>:
[configuration](docs/guide/configuration.md), [freeze](docs/guide/freeze.md),
[tailnet flapping](docs/guide/tailnet-flapping.md), [troubleshooting](docs/guide/troubleshooting.md).

## Help and feedback

- A question, or something you built: [Discussions](https://github.com/Egoushka/warp-swiftbar/discussions).
- Something broken or an idea: [open an issue](https://github.com/Egoushka/warp-swiftbar/issues/new/choose). For a bug,
  paste the output of `warp.10s.sh doctor`.
- A security problem: [SECURITY.md](.github/SECURITY.md), not a public issue.

## Licence

MIT, see [LICENSE](LICENSE).
