# warp-swiftbar

Notes for agents. The README is held to a fixed section layout by the readme check, so this file carries what is not user-facing.

## Landing

This repo lands directly through the landing service (`land = true` in the workspace `repos.toml`, chargehand `land serve`, D-274): `ws ship` hands the commit to the service, which merges it onto its own main, runs the check once on the merged tree, pushes GitHub (the saved copy) and answers with one verdict; no PR, no rebase turn. A change to a workflow, CODEOWNERS or a guard or secrets-policy path stays a PR (a second reader).
- Check: `bash -n warp.10s.sh`, then `test/doctor.sh`, `test/flap.sh` and `test/freeze.sh` (the fake daemon, clock and routes): about 2 s. The repo has no CI test workflow, so this is the only gate.
- After a landing GitHub sees an owner push to `main`: only `readme` runs (`release` is tag-only, `agent-checks` is pull-request-only). `land_gate` is `readme` for that reason. The menu-bar plugin itself needs a Mac, so a landing says nothing about SwiftBar behaviour.
