# QubesOS/qubes-core-agent-linux#706: larger vchan buffers in qvm-connect-tcp (live test)

**Result: the script change works as described, but the speed-up on this machine is small.** Installed from the
built RPMs on a bare-metal Qubes OS 4.3.2 host, `qvm-connect-tcp` passes `--buffer-size=262144` when the
qube's gntalloc limit is high (GUI qubes, `2^30`) and keeps the default at 1024; data arrived intact in every
transfer. Through the real `qvm-connect-tcp` -> `qubes.ConnectTCP` path, throughput rose by about 0-17 %, not
the 2.0-2.6x the PR description reports for its socat + `qrexec-client-vm` setup on another machine.

| 1 GiB transfers, 6 alternating rounds per direction (Mbit/s, min-median-max) | Stock 4.3.48 | With #706 |
|---|---|---|
| calling qube sends | 9706 - 10496 - 11090 | 10080 - 10649 - 11803 |
| calling qube receives | 9098 - 10181 - 10450 | 10618 - 11914 - 12956 |
| `qrexec-client-vm` command line (limit `2^30`) | no `--buffer-size` | `--buffer-size=262144` |
| limit set to 1024 (headless qube) | - | no `--buffer-size`, transfer ok |
| sha256 of 256 MiB transfers (3 per direction) | match | match |

## What was tested
- PR head tested: `dc20f23b89db381ca9677d59147cbdbb43975b05`. `network/qvm-connect-tcp` is identical in
  `main` and `release4.3`; the commit was cherry-picked onto `v4.3.48` and built as
  `qubes-core-agent*-4.3.48-1.l4pr706.fc44` RPMs, installed with `dnf upgrade` into a template clone
  (`logs/template-install.txt`). Stock 4.3.48 for the "before" client. `qubes-core-qrexec` 4.3.15 everywhere.
- Throughput (`logs/throughput-abab.txt`, script `logs/s706fast.sh`): one server qube and two client qubes
  (stock template and patched template, 2 vCPUs and 800 MB each, no NetVM) running at the same time; each
  round runs both clients one after the other, alternating which goes first. Endpoints are cheap
  (`head -c 1G /dev/zero | socat` into `socat` to `/dev/null`, and the reverse) so they don't limit the rate.
- Integrity and buffer selection (`logs/integrity-*.txt`, script `logs/s706.sh`): Python endpoints with sha256
  on both sides, 3 transfers of 256 MiB per direction, then the limit set to 1024 in the calling qube.
- Environment: bare-metal Qubes OS 4.3.2 (6 CPUs, Xen 4.19.6, VM kernel 6.18.66-2, KSM off, dom0 boot_id
  `ef0697c8`), nothing else running on the host during the throughput rounds.

## Not covered / open
- The PR's 2.0-2.6x figures came from a different machine and a socat + `qrexec-client-vm` harness, not
  `qubes.ConnectTCP` end to end (the PR says so). On this host, end to end, the gain is around 0-17 %. The
  description's numbers should either be reproduced end to end or replaced by these; the memory cost (129
  instead of 33 grant pages per connection) stays as described.
- Many concurrent connections were not re-run here (the PR's nested-lab run covers 25 at a time).
