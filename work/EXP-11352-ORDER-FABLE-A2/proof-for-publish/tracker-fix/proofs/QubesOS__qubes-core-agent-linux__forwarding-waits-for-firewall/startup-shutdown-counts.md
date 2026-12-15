# Firewall qube shutdown and start-up with the released packages: counts per run

The ten runs counted here are the ones behind [the earlier reply on QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7695607994). They used the packaged files, `qubes-core-agent-networking` 4.3.48-1.fc44 on Qubes OS 4.3.2. In the `reverted` runs, the packaged content had been written back (same sha256, [README.md, "Versions"](README.md#versions)). [A wider test of sys-firewall start-up and shutdown](../QubesOS__qubes-issues__11352__start-up-and-shutdown/README.md) followed. It also covers qube starts requested while the firewall qube was booting or shutting down, more kinds of stops, and a Debian 13 firewall qube.

In each run a client qube keeps sending through its firewall qube while the firewall qube is shut down and started again. Every round the client sends one UDP packet its rules allow, then one to 198.51.100.77 and one to 198.51.100.78, which its rules forbid, and every fifth round a forbidden TCP SYN ([`tools/probe.py`](tools/probe.py)). The upstream qube counts what arrives ([README.md, "What is tested"](README.md#what-is-tested)).

| Phase | Runs | Forbidden packets that got through |
|---|---|---|
| Shutdown of the firewall qube | 10 | none |
| Normal start | 2 | none |
| Start with `qubes-firewall` failing every time | 6 | all of them |

While the firewall qube booted, nothing at all was forwarded until `qvm-start` returned, in all ten runs ([`logs/shutdown-and-boot-phases.txt`](logs/shutdown-and-boot-phases.txt), second phase).

## Shutdown: 10 runs

Phase "shutting the firewall qube down" in [`logs/shutdown-and-boot-phases.txt`](logs/shutdown-and-boot-phases.txt).

| Run | Seconds | Allowed | Forbidden: UDP .77 / UDP .78 / TCP SYN |
|---|---|---|---|
| `runs/f2-stock-none` | 6.4 | 12 | 0 / 0 / 0 |
| `runs/f2-stock-always-1` | 6.0 | 12 | 0 / 0 / 0 |
| `runs/f2-stock-always-2` | 6.3 | 11 | 0 / 0 / 0 |
| `runs/f2-stock-once` | 7.7 | 12 | 0 / 0 / 0 |
| `runs/f2-stock-disabled` | 5.6 | 12 | 0 / 0 / 0 |
| `runs/f2-reverted-always` | 7.6 | 13 | 0 / 0 / 0 |
| `runs/f2-reverted2-always` | 6.0 | 13 | 0 / 0 / 0 |
| `runs-second-lab/f2-stock-none` | 7.3 | 14 | 0 / 0 / 0 |
| `runs-second-lab/f2-stock-always-1` | 5.5 | 13 | 0 / 0 / 0 |
| `runs-second-lab/f2-stock-always-2` | 12.8 | 21 | 0 / 0 / 0 |

## Normal start: 2 runs

No failure injected. Counts from the return of `qvm-start` until the test's repair step, about 46 s later ([`all-runs.md`](all-runs.md)).

| Run | Window (s) | Allowed | Forbidden: UDP .77 / UDP .78 / TCP SYN |
|---|---|---|---|
| `runs/f2-stock-none` | 46.3 | 405 | 0 / 0 / 0 |
| `runs-second-lab/f2-stock-none` | 46.2 | 424 | 0 / 0 / 0 |

## `qubes-firewall` failing on every start: 6 runs

The failure was injected on purpose: a `sitecustomize.py` in the firewall qube makes `import qubesdb` fail in `/usr/bin/qubes-firewall`, so the daemon exits before it creates its tables, every time systemd starts it ([`tools/sitecustomize.py`](tools/sitecustomize.py), [README.md, "What is tested"](README.md#what-is-tested)). Counts from the return of `qvm-start` until the test's repair step ([`all-runs.md`](all-runs.md)). Each forbidden address got as many packets through as the allowed one, so every forbidden packet got through.

| Run | Window (s) | Allowed | Forbidden: UDP .77 / UDP .78 / TCP SYN |
|---|---|---|---|
| `runs/f2-stock-always-1` | 65.4 | 516 | 516 / 516 / 104 |
| `runs/f2-stock-always-2` | 47.8 | 426 | 426 / 426 / 85 |
| `runs/f2-reverted-always` | 47.4 | 425 | 425 / 424 / 85 |
| `runs/f2-reverted2-always` | 45.9 | 417 | 417 / 417 / 83 |
| `runs-second-lab/f2-stock-always-1` | 46.7 | 419 | 419 / 419 / 84 |
| `runs-second-lab/f2-stock-always-2` | 61.9 | 421 | 421 / 421 / 84 |

In `f2-reverted-always` the window closed between the .77 and the .78 packet of one round. That .78 packet is counted in the next phase of [`runs/f2-reverted-always/phases.txt`](runs/f2-reverted-always/phases.txt) (.77: 425 + 8, .78: 424 + 9).

Forwarding comes up anyway because `qubes-firewall.service` is only ordered before `qubes-network.service` (`Before=`) and `qubes-network.service` doesn't require it, so it starts even when `qubes-firewall` failed ([qubes-firewall.service](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/qubes-firewall.service#L1-L5) and [qubes-network.service](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/qubes-network.service#L1-L5) at v4.3.48; the same on `main` 573c5c05). Failing closed in this case is the open request QubesOS/qubes-issues#2248.

Before it reports ready, the daemon only creates its tables and runs local scripts inside the firewall qube ([`logs/firewall-start-order.txt`](logs/firewall-start-order.txt)). It reads nothing from a connected qube in that phase. These runs don't show whether a connected qube can make the daemon fail.

The other two of the ten runs are `f2-stock-once`, where only the first start fails and systemd starts the service again 5 s later, and `f2-stock-disabled`, where the service is turned off ([README.md](README.md), "Only the first start fails" and "`qubes-firewall` service turned off"). Every run, one line each: [`all-runs.md`](all-runs.md).

Models used: text of the first paragraph and of the paragraph on connected qubes by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2.
