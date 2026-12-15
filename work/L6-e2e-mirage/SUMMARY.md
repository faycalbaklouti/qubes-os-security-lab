# L6b: end-to-end proof for 5 MirageOS PRs

All 5 open MirageOS PRs in this lane are fully proven. Each one was built reproducibly at the base and at the exact PR head commit. Both builds then ran live as Xen PVH unikernels on bare-metal Qubes OS 4.3.2. The PR fixes the bug in every case, and normal traffic still works.

The test host was `perf2bm` with `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM was off (`ksm/run=0`). Proofs are published in `faycalbaklouti/qubes-os-security-lab`. A separate subagent reviewed each proof for clarity and saved its notes as `clarity.md` in the proof directory. Each PR body was updated in place with the full traces in `<details>` blocks, checked live, and logged in `ACTIONS.md`.

`mirage/qubes-mirage-firewall#241` and `#242` were not touched because lane Q owns them.

## Status

| PR | Status | Head SHA | Proof path & tracker permalink | Result |
|---|---|---|---|---|
| `robur-coop/qubes-miragevpn#25` | FULL | `f9fcab55ba44ec763a3b70de390ea266c4ad5835` (signed) | `/srv/qubes-lab/runs/completion-20261212/L6-e2e-mirage/proof/robur-coop__qubes-miragevpn__25/` and [tracker](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64c342320cd1c1fe7fb9baa9aecb1cc7d9723892/proofs/robur-coop__qubes-miragevpn__25/README.md) | Fragmented UDP over `tun0` went from 0/3 to 3/3 delivered |
| `reynir/qubes-mirage-ssh-agent#20` | FULL | `8fda120b1868131168acc32e71bce70971f9dd11` | `/srv/qubes-lab/runs/completion-20261212/L6-e2e-mirage/proof/reynir__qubes-mirage-ssh-agent__20/` and [tracker](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5502528e07eccaf338ab0ca81b5b145b940d3094/proofs/reynir__qubes-mirage-ssh-agent__20/README.md) | `qubes.SshAgent+` works; oversized frames and short headers no longer crash the agent |
| `mirage/shared-memory-ring#46` | FULL | `7b0bbbc2c1129284c507af2135be08cf0d712c35` | `/srv/qubes-lab/runs/completion-20261212/L6-e2e-mirage/proof/mirage__shared-memory-ring__46/` and [tracker](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/879db18236544e602e9d2f84774adcf4c06699a4/proofs/mirage__shared-memory-ring__46/README.md) | Hostile ring indices are rejected; the firewall stays up for other clients |
| `mirage/mirage-qubes#84` | FULL | `96213ff1b063ff7fd4ea479f401a58d60a31294c` | `/srv/qubes-lab/runs/completion-20261212/L6-e2e-mirage/proof/mirage__mirage-qubes__84/` and [tracker](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ad5303b74794808a82f53381900279584803b3f4/proofs/mirage__mirage-qubes__84/README.md) | Bad QubesDB, GUI and qrexec lengths are rejected; `read_line` loop fixed; firewall regression passes |
| `palainp/qubes-mirage-dnshole#13` | FULL | `7781c7e8106cf4845273c6a223ef83af19231aa3` (signed) | `/srv/qubes-lab/runs/completion-20261212/L6-e2e-mirage/proof/palainp__qubes-mirage-dnshole__13/` and [tracker](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8304babf38ca8d3bcb66486029d96d173a75d57b/proofs/palainp__qubes-mirage-dnshole__13/README.md) | Blocked names are sinkholed on reused ports; spoofed clients are dropped |

## Per-PR notes

### robur-coop/qubes-miragevpn#25

Base `102878042f10` (image `6277142f...`) was compared with signed head `f9fcab55ba44` (image `d984370d...`). The head commit updates `qubes-miragevpn.sha256` to match the reproducible Docker build. The test used a real OpenVPN 2.7.10 server qube. With `main`, 2500-byte (2 fragments) and 3500-byte (3 fragments) UDP replies over `tun0` arrived 0 of 3 times. With the PR, all 3 arrived intact. Ping, small UDP, DNS and HTTP behave the same as before.

### reynir/qubes-mirage-ssh-agent#20

Base `d25eb2a72bb8` (image `55e9580e...`) was compared with head `8fda120b1868` (image `8f50c6c1...`) on Qubes 4.3. On `main`, `qubes.SshAgent+` failed with `Wrong prefix`. On the PR, Ed25519 and RSA `ssh-add` work and `ssh-keygen -Y sign -U` verifies. A 25 MiB frame length crashed the unikernel with `Out of memory` on `main`. The PR returns `SSH agent frame length out of bounds` and keeps the loaded keys. A `user:id` header shorter than 24 bytes raised an uncaught `Invalid_argument` on `main` and exits cleanly with `rc=1` on the PR.

### mirage/shared-memory-ring#46

`qubes-mirage-firewall` `1c582c8` was built against the `shared-memory-ring` base `8278e6ea3b90` (image `a2be6be5...`) and against PR head `7b0bbbc2c112` (image `358b95db...`). Two cases were tested, each with an innocent client qube running next to the attacker. In the first, a hostile netfront set `req_prod=1 < req_cons=3` against `Ring.Rpc.Back`. In the second, a hostile netback set `rsp_prod=0xfffffff0` against `Ring.Rpc.Front`. On `main`, the firewall died both times with `Fatal error: allocation failure during minor GC`, which cut off the innocent client. On the PR, both bad indices were rejected with `Failure`. The innocent client's ping, DNS, UDP and HTTP stayed up.

### mirage/mirage-qubes#84

Two unikernels were built against `mirage-qubes` base `9196ab92e88a` and PR head `96213ff1b063`. One was a peer-test PVH unikernel (`c4aedfa5...` vs `d57d8f67...`). The other was `qubes-mirage-firewall` (`4c3e49ec...` vs `9ccf76e6...`). A `libvchan` peer qube sent bad input on three channels:

| Channel | Input | PR behavior |
|---|---|---|
| QubesDB | 64-byte key without NUL, lengths `-1` and 100 KB | rejected |
| GUI | raw `MSG_CLIPBOARD_DATA`, lengths `-5` and 20 MiB | rejected |
| qrexec | multi-line and 60 KB split lines | `Flow.read_line` no longer loops forever |
| qrexec | 80 KB unbroken line | capped |
| qrexec | lengths `-1` and 100 KB | rejected |

A full `qubes-mirage-firewall` ProxyVM regression run also passed.

### palainp/qubes-mirage-dnshole#13

Base `2ea93b74cb2d` (image `59ae6ee6...`) was compared with signed head `7781c7e8106c` (image `16df72c6...`).

`@palainp` left an inline review at `2026-12-12T10:05:33Z` on the earlier commit `880c609f` (`unikernel.ml` lines 327, 333 and 489). The review approved the client source-IP anti-spoofing check. It asked to keep the `(* TODO: do something when Memory_critical is returned *)` comment. It also objected to forwarding non-port-53 packets sent to `dns0`/`dns1` through NAT, instead of decoding or dropping them as `main` does.

Signed commit `7781c7e8` addresses that review. It puts the `TODO` comment back. It inspects or drops UDP and TCP to `dns0`/`dns1` on all ports, and only ICMP to the resolver IPs goes through NAT. It is formatted with `ocamlformat 0.27.0`, and `qubes-dnshole.sha256` now matches the reproducible Docker build. This lane did not post a reply, so the comment monitor can answer the review cleanly.

The live test used a blocklist root volume. A blocked name queried from reused UDP port `53111` resolved to `198.51.100.99` on `main`, which is a bypass. On the PR it resolved to the `127.0.0.1` sinkhole. Packets spoofed from `10.137.0.250` were processed on `main` and dropped at VIF ingress on the PR. DNS sinkholing on `:5353`, dropping of non-DNS UDP/TCP, and allowed DNS, ping and HTTP all passed the regression check.

## Housekeeping

No comments were posted and no mails were sent. All throwaway `e2e-l6-*` qubes and the `/var/lib/qubes/vm-kernels/e2e-l6-*` directories were removed from `perf2bm`. The AWS build scratch directories were cleaned up.
