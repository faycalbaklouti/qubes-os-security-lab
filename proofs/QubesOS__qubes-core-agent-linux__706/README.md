# qubes-core-agent-linux#706, closed: larger vchan buffers in qvm-connect-tcp, measured end to end

Throughput of TCP connections between qubes rose by about 0-17 % with [the pull request](https://github.com/QubesOS/qubes-core-agent-linux/pull/706) on this machine. It was measured through the real `qvm-connect-tcp` -> `qubes.ConnectTCP` path. The PR description reports 2.0-2.6x from a socat + `qrexec-client-vm` harness on another machine, not from `qubes.ConnectTCP` end to end, as the PR itself says.

The author closed the pull request on 12 December 2026, unmerged, with [a comment](https://github.com/QubesOS/qubes-core-agent-linux/pull/706#issuecomment-7659115437) that gives this result.

## Result

The test ran on a bare-metal Qubes OS 4.3.2 host with the agent installed from built RPMs. With a high gntalloc limit (`2^30`, as in GUI qubes) the script passes `--buffer-size=262144`. With the limit at 1024 it keeps the default. The PR gives the memory cost as 129 instead of 33 grant pages per connection.

Throughput is the min, median and max in Mbit/s for 1 GiB transfers over 6 alternating rounds per direction.

| Check | Stock 4.3.48 | With #706 |
|---|---|---|
| calling qube sends | 9706 - 10496 - 11090 | 10080 - 10649 - 11803 |
| calling qube receives | 9098 - 10181 - 10450 | 10618 - 11914 - 12956 |
| `qrexec-client-vm` command line (limit `2^30`) | no `--buffer-size` | `--buffer-size=262144` |
| limit set to 1024 (headless qube) | - | no `--buffer-size`, transfer ok |
| sha256 of 256 MiB transfers (3 per direction) | match | match |

Raw logs:

- [`logs/throughput-abab.txt`](logs/throughput-abab.txt): the throughput rounds
- [`logs/integrity-stock.txt`](logs/integrity-stock.txt) and [`logs/integrity-pr706.txt`](logs/integrity-pr706.txt): integrity and buffer selection
- [`traces.md`](traces.md): the same traces as folded blocks, one per run

## How it was tested

Tested PR head: `dc20f23b89db381ca9677d59147cbdbb43975b05`. `network/qvm-connect-tcp` is identical in `main` and `release4.3`, so the commit was cherry-picked onto `v4.3.48` and built as `qubes-core-agent*-4.3.48-1.l4pr706.fc44` RPMs. `dnf upgrade` installed them into a template clone ([`logs/template-install.txt`](logs/template-install.txt)). The "before" client uses stock 4.3.48. `qubes-core-qrexec` is 4.3.15 everywhere.

Throughput (script [`logs/s706fast.sh`](logs/s706fast.sh)): one server qube and two client qubes ran at the same time. The clients used the stock template and the patched template, with 2 vCPUs and 800 MB each and no net qube. Each round runs the clients sequentially, alternating which goes first. The endpoints don't limit the rate. The sender runs `head -c 1G /dev/zero | socat`, the receiver `socat` into `/dev/null`, and the roles swap for the other direction.

Integrity and buffer selection (script [`logs/s706.sh`](logs/s706.sh)): Python endpoints compute sha256 on both sides, for 3 transfers of 256 MiB per direction. Then the limit is set to 1024 in the calling qube.

## Environment

The host is bare-metal Qubes OS 4.3.2 with 6 CPUs, Xen 4.19.6 and qube kernel 6.18.66-2 (dom0 boot_id `ef0697c8`). KSM was off, and nothing else ran on the host during the throughput rounds.

## Not covered

- Many concurrent connections were not run again here. The PR description reports a run with 25 at a time, on a nested system.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
