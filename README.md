<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/banner-dark.svg">
  <img alt="warp-swiftbar: A SwiftBar menu-bar plugin that shows the Cloudflare WARP client's state and controls it, so you can quit the WARP app and keep the tunnel." src=".github/readme/banner-light.svg" width="100%">
</picture>

<p>
  <a href="LICENSE"><img alt="Licence: MIT" src="https://img.shields.io/badge/licence-MIT-5f5a51"></a>
</p>

A SwiftBar menu-bar plugin that shows the Cloudflare WARP client's state and controls it, so you can quit the WARP app and keep the tunnel.

One shell script, `warp.10s.sh`, that [SwiftBar](https://swiftbar.app) (a free macOS app that turns a script's output
into a menu-bar item) runs every 10 seconds. It asks the WARP daemon through `warp-cli`, the command-line client that
ships with Cloudflare's app. It works with the consumer client and with Zero Trust, Cloudflare's managed setup for
organizations.

## What you can do from the menu bar

- **Run WARP with its window closed.** Connect, disconnect, switch the virtual network (a named private network your
  organization defines) and copy a split-tunnel entry (an address or host that the tunnel treats differently).
  `Quit official WARP app` closes Cloudflare's app and leaves the tunnel up
  ([menu reference](docs/guide/configuration.md#menu-items)).
- **See WARP and Tailscale start fighting.** Both use the address range `100.64.0.0/10`. When the interface carrying it
  changes 3 times in 5 minutes, the icon gets a red `tailnet flapping` label and the menu says whether your fallback,
  a userspace Tailscale node with a SOCKS proxy on port 1055, is listening
  ([Tailnet flapping](docs/guide/tailnet-flapping.md)).
- **Know what your organization's profile will do next.** A countdown shows when auto-connect brings the tunnel back
  after you disconnect, and the menu says when your organization has locked the switch.
- **Bring back a dead daemon, or keep it off.** After a reboot, start it or open Login Items from the menu
  ([Troubleshooting](docs/guide/troubleshooting.md)). `Freeze WARP` stops and disables it so nothing reconnects it,
  through an admin prompt ([Freeze WARP](docs/guide/freeze.md)). While frozen, your organization's policy is not applied
  on that Mac, so freeze only a machine where that is yours to decide.
- **Drive it from your own tools.** The menu items are script arguments: `warp.10s.sh connect`, `disconnect` and
  `vnet <id>` fit a hotkey launcher or another script, and `flap-check` exits 1 when flapping, so a monitor that calls
  it repeatedly can alert you ([script arguments](docs/guide/configuration.md#script-arguments)).
- **Report a bug without pasting your network.** `warp.10s.sh doctor` prints a report with your home path,
  token-shaped strings, private addresses and private host names masked, and sends nothing. The masking works on
  patterns, so read the report before you post it; [test/doctor.sh](test/doctor.sh) plants secrets and checks that none
  come through.

## Read every menu before you install

[examples/preview.sh](examples/preview.sh) runs the real script against a stand-in `warp-cli` with made-up data. It
needs bash and `jq`, no Mac and no WARP, and it stops if a real `warp-cli` is installed. Its scenes are `managed`,
`paused`, `flapping`, `down` and `frozen`.

```sh
git clone --depth 1 https://github.com/Egoushka/warp-swiftbar && cd warp-swiftbar
bash examples/preview.sh flapping
```

The route moves three times, then the menu is drawn. SwiftBar turns the text after `|` into the icon and colour:

```text
=== flapping
stable: 0 route changes in 300s (now utun3)
stable: 1 route changes in 300s (now utun4)
stable: 2 route changes in 300s (now utun3)
flapping: 3 route changes in 300s (now utun4)
tailnet flapping | sfimage=lock.shield.fill color=red
---
Tailnet route is flapping (3 changes in 5 min, now utun4)
Fallback: the userspace Tailscale node is not listening on 127.0.0.1:1055, start it
---
Connected
Emergency pause (reconnects in 15 min)
---
Organization: example-team
Mode: WARP  ·  MASQUE
Virtual network
--default
--staging
Split tunnel (Exclude)
--192.0.2.0/24  (office printers)
--intranet.example.com
---
Freeze WARP (daemon off, the org can't reconnect it)
Open official WARP app
Refresh
```

`bash examples/preview.sh paused` shows the countdown, `Org reconnects it in 10 min`. The tests use the same stand-ins:
`bash test/flap.sh`, `bash test/freeze.sh` and `bash test/doctor.sh`.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/demo-dark.svg">
  <img alt="Terminal recording: version, flap tests, flap-check: a real run" src=".github/readme/demo-light.svg">
</picture>

<sub>A real run of the plugin's own checks on Linux, recorded by the README kit from <a href="test/flap.sh">test/flap.sh</a> and the script's <code>flap-check</code> command. The menu bar itself needs a Mac.</sub>

## Quickstart

On a Mac you need the Cloudflare WARP app, [SwiftBar](https://swiftbar.app) and `jq` (built into macOS 15 and later,
otherwise `brew install jq`). Install SwiftBar with Homebrew:

```text
brew install --cask swiftbar
```

Then download the release, check it and copy the script into SwiftBar's plugin folder:

```sh
mkdir warp-swiftbar-install && cd warp-swiftbar-install
release=https://github.com/Egoushka/warp-swiftbar/releases/download/v0.1.0
curl -fsSLO "$release/warp-swiftbar-v0.1.0.tar.gz"
curl -fsSLO "$release/warp-swiftbar-v0.1.0.tar.gz.sha256"
shasum -a 256 -c warp-swiftbar-v0.1.0.tar.gz.sha256
tar -xzf warp-swiftbar-v0.1.0.tar.gz
plugins="$HOME/Library/Application Support/SwiftBar/Plugins"
mkdir -p "$plugins"
cp warp-swiftbar-v0.1.0/warp.10s.sh "$plugins/"
chmod +x "$plugins/warp.10s.sh"
"$plugins/warp.10s.sh" version
```

The last two lines of output are:

```text
warp-swiftbar-v0.1.0.tar.gz: OK
warp-swiftbar 0.1.0
```

Choose Refresh All in SwiftBar and the shield icon appears. If you picked another plugin folder, copy the script there.
Newer versions are on the [releases page](https://github.com/Egoushka/warp-swiftbar/releases), and
[UPGRADING.md](UPGRADING.md) says how versions work.

## What it does

| Part | What you get |
|---|---|
| Status icon | Connected, connecting, disconnected, daemon down or frozen |
| Switch | Connect and disconnect, hidden when your organization locks it |
| Countdown | Time until auto-connect brings the tunnel back |
| Details | Organization, mode, tunnel protocol, virtual-network switcher, split-tunnel list |
| Flap label | Red warning when the route for the Tailscale range keeps moving |
| Recovery | Start a stopped daemon, open Login Items, freeze and unfreeze |
| Terminal | `version`, `doctor`, `flap-check` and the menu actions |

## How it works

SwiftBar reads the refresh interval from the file name and runs the script. Each run asks `warp-cli --json` for status,
settings and virtual networks, asks `route -n get 100.100.100.100` which interface carries the Tailscale range, and
prints the menu as text. A click runs the same script with an argument. The only state is two small files in SwiftBar's
cache folder: when you disconnected, and the last route changes. Anything that needs root goes through the macOS admin
prompt.

## What it does not do

- It does not replace the WARP client. It needs the app, its daemon and `warp-cli` installed.
- It does not override Zero Trust policy. Auto-connect timers, locked switches, split-tunnel lists and mode come from
  your organization's device profile. `Freeze` switches off the daemon that enforces them; the profile itself stays as
  your administrator set it.
- It does not install or configure the userspace Tailscale node it points you to.
- It shows nothing when you cancel the admin prompt or type a wrong password; run the item again.
- It runs on macOS only, under SwiftBar. The preview and tests run elsewhere because they fake the daemon, the clock
  and the routes.

## Where it is going

The first two rows work now. Each `Idea` is a limit the guide states today; none is scheduled.

| | State | Source |
|---|---|---|
| Release archive with checksums, installed and run by a scheduled macOS job against a stand-in `warp-cli` | Works today | [releases](https://github.com/Egoushka/warp-swiftbar/releases), [outsider.sh](.github/outsider.sh) |
| Your own probe address and SOCKS port, by environment variable | Works today | [environment variables](docs/guide/configuration.md#environment-variables) |
| Flap window and threshold as settings instead of edits to the script | Idea | [fixed values](docs/guide/configuration.md#fixed-values) |
| An error in the menu when the admin prompt fails | Idea | [Freeze WARP](docs/guide/freeze.md#try-it-without-a-prompt) |
| The network and split-tunnel lists checked against more WARP versions | Idea | [Troubleshooting](docs/guide/troubleshooting.md#the-virtual-network-or-split-tunnel-list-is-missing) |
| Setting up the userspace Tailscale fallback for you | Idea | [Tailnet flapping](docs/guide/tailnet-flapping.md#what-you-see) |

Want one of these, or something else? [Open an idea](https://github.com/Egoushka/warp-swiftbar/issues/new/choose).

## Docs

The guide is in [docs/guide](docs/guide/index.md):
[configuration](docs/guide/configuration.md), [freeze](docs/guide/freeze.md),
[tailnet flapping](docs/guide/tailnet-flapping.md), [troubleshooting](docs/guide/troubleshooting.md).

## Help and feedback

- A question, or something you built: [Discussions](https://github.com/Egoushka/warp-swiftbar/discussions).
- Something broken or an idea: [open an issue](https://github.com/Egoushka/warp-swiftbar/issues/new/choose). For a bug,
  paste the output of `warp.10s.sh doctor`.
- A security problem: [SECURITY.md](.github/SECURITY.md), not a public issue.

## Licence

MIT, see [LICENSE](LICENSE).
