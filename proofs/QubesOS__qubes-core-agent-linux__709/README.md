# qubes-core-agent-linux#709, earlier head `594b7e6f`: no systemd reload from qubes-mount-dirs at boot

Both test boots of a qube requested one systemd reload with the stock agent. The unit that mounts the qube's private volume requested it. The journal of PID 1 shows `Reload requested from client ... ('systemctl') (unit qubes-mount-dirs.service)`. With head `594b7e6f` of the pull request, neither boot requested a reload, and the unit states, the mounts, the custom-persist flags and `/home` were the same. The test ran on bare-metal Qubes OS 4.3.2 with the agent installed from built RPMs.

[QubesOS/qubes-core-agent-linux#709](https://github.com/QubesOS/qubes-core-agent-linux/pull/709) is open on 18 December 2026. It was revised on 16 December 2026 to head `221408ce`, with the fix and a unit test in separate commits. The [record of that revision](../QubesOS__qubes-core-agent-linux__709-mount-dirs-v3/README.md), which the PR description links, says the revision keeps the tested `vm-systemd/mount-dirs.sh` change and rewrites only the unit test.

## Result

| Boot of a throwaway app qube | Stock 4.3.48 | With #709 |
|---|---|---|
| A: normal boot, reloads requested during boot | **1** | 0 |
| B: custom-persist on, only `/usr/local` persistent: reloads | **1** | 0 |
| `qubes-mount-dirs` result | active, success, exit 0 | active, success, exit 0 |
| Unit states | - | identical to stock in A and B |
| Mounts in A and B | as configured (below) | same |
| Writing to `~/` as user | works | works |

The unit states were compared with `systemctl list-units --all`, leaving out `dev-disk-by*` ([`logs/s709-unit-diff.txt`](logs/s709-unit-diff.txt)). In boot A, `/rw`, `/home` and `/usr/local` came from `/dev/xvdb`. In boot B, `/home` was not mounted, as configured.

Raw logs: [`logs/before-stock.txt`](logs/before-stock.txt) for the stock agent and [`logs/after-pr709.txt`](logs/after-pr709.txt) for the PR. [`traces.md`](traces.md) groups the same traces by run in folded blocks.

## How it was tested

Tested PR head: `594b7e6f0f964319c77fb28802acf3287ff936c4`. It was cherry-picked onto `v4.3.48` without conflicts. The 4.3 version of the script ends with the same `daemon-reload` line, which the PR replaces by `exit 0`. The result was built as `qubes-core-agent*-4.3.48-1.l4pr709.fc44` RPMs. `dnf upgrade` installed them into a template clone ([`logs/template-install.txt`](logs/template-install.txt)).

So the installed `vm-systemd/mount-dirs.sh` differs from the file at the PR head only by the lines that already differ between `main` and `release4.3` ([`backport-equivalence.txt`](backport-equivalence.txt)).

The test script is [`logs/s709.sh`](logs/s709.sh). It runs boot A, then turns custom-persist on with `custom-persist.usrlocal=/usr/local` and runs boot B.

## Environment

The host is bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and qube kernel 6.18.66-2 (dom0 boot_id `ef0697c8`). KSM was off, which matters only for the boot times below.

## Not covered

- Debian templates. Only Fedora 44 was run.
- The case the PR describes where a template drop-in is linked into `/rw`.
- Boot-time performance was not benchmarked. `systemd-analyze` gave one figure per boot: 4.93 s vs 5.03 s in A and 5.27 s vs 4.81 s in B, stock first. The PR claims no speed-up.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
