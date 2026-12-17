# Finding 01: firewall.rst "Opening a single TCP port" recipe opens every TCP port of the target qube

**Page:** `user/security-in-qubes/firewall.rst`, section "Opening a single TCP port to other network-isolated qube", examples 1 to 3 (qubes-doc `main` at `43dfee9c`, 2026-12-09).
**Tested on:** Qubes OS 4.3.2 private nested lab `u28` on aws4 (dom0 boot_id `621fb83e-456a-4082-86eb-0795952b0163`), `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-core-agent-4.3.48-1.fc44` / `qubes-core-agent-networking-4.3.48-1.fc44` / `socat-<public-ip>-1.fc44` in the qubes. Nested lab, KSM on at L0 (irrelevant here: no timing or memory claim).

## What the page says

The section is titled "Opening a single TCP port to other network-isolated qube". Example 1 tells the user to add

    qubes.ConnectTCP * untrusted @default allow target=mytcp-service

to `/etc/qubes/policy.d/30-user-networking.policy`, then run `qvm-connect-tcp 444:@default:444` in `untrusted`, and says "The service of `mytcp-service` running on port `444` is now accessible in `untrusted` as `localhost:444`". Example 2 uses `qubes.ConnectTCP * untrusted mytcp-service allow`. Example 3 says to "add the following" `+445` line to the same file to send port 445 to another qube.

## What happens on 4.3.2

The `*` argument matches every port. With the page's line, `untrusted` can open a TCP connection to **any** port of `mytcp-service`, without a prompt, including services that listen only on `127.0.0.1` there (the user never meant other qubes to reach them). Example 3's `+445` line, added below example 1's line as the page says, never matches: port 445 goes to `mytcp-service`, not to `mytcp-service-bis`.

| Policy in `30-user-networking.policy` | `untrusted` -> port 444 | `untrusted` -> port 8443 (second service in `mytcp-service`, bound to 127.0.0.1 only) |
|---|---|---|
| page as written (`*`) | `SERVICE-444 from mytcp-service` | `LOCAL-ONLY-8443 (bound to 127.0.0.1, not meant for other qubes) from mytcp-service` |
| argument pinned (`+444`, the fix) | `SERVICE-444 from mytcp-service` | `Request refused` (qrexec-client-vm rc=126) |
| page's line restored (fix reverted) | `SERVICE-444 from mytcp-service` | `LOCAL-ONLY-8443 ... from mytcp-service` |

Example 3, lines in the page's order: `qvm-connect-tcp ::445` then `curl localhost:445` -> `SERVICE-445 from mytcp-service` (wrong qube). With the `+445` line above the `*` line -> `SERVICE-445 from mytcp-service-bis`.

dom0's own qrexec log for the page's rule: `qrexec: qubes.ConnectTCP+22: untrusted -> @default: allowed to mytcp-service` and `qrexec: qubes.ConnectTCP+631: untrusted -> @default: allowed to mytcp-service` (nothing listened there, so the connections failed, but policy allowed them).

## Who is affected

Attacker: a compromised client qube (`untrusted` in the example). Victim: every TCP service in the target qube that the user did not mean to expose, in particular services bound to `localhost` only (local admin interfaces, databases, debug servers, CUPS, development servers). Configuration: opt-in; users who followed this official recipe. No user interaction (`allow`, no prompt). Boundary: qrexec policy between two qubes.

## Fix

Patch `patch/0001-firewall-limit-the-qubes.ConnectTCP-examples-to-the-.patch` (qubes-doc branch `u28-connecttcp-single-port`, commit `3bb5acfa`, author faycalbaklouti, unsigned): pin both rules to `+444`, like example 3 already pins `+445`, and add one sentence saying what the argument restricts. 4 insertions, 2 deletions in `firewall.rst`. Pinning also makes example 3 work in either line order. Sphinx 8.1.3 build of the branch: no new warnings (base and branch both have the same 2 pre-existing warning lines; `logs/sphinx-check.log`).

Must keep working (checked): the page's own flow `qvm-connect-tcp 444:@default:444` then `curl localhost:444` (ARM 2: `SERVICE-444 from mytcp-service`); raw call `qubes.ConnectTCP+444` (ARM 2: rc=0). Not run live: example 4 (systemd socket unit calling `qubes.ConnectTCP+444`); it calls the same `+444` argument the pinned rule allows (policy engine: `qubes.ConnectTCP+444 untrusted -> @default ALLOW`).

## Evidence

- `poc/L1-connecttcp.run.sh` (script as run, with the timeout preamble) and `poc/L1-connecttcp.txt` (verbatim output, live).
- `poc/pol-1.txt` (real qrexec policy engine, `qrexec.policy.parser.FilePolicy` on the live dom0 policy, same evaluator EXP-U7 used): example 1 allows +444, +22, +8443, +631; example 3 appended -> `+445 ... ALLOW target=mytcp-service [30-user-networking.policy:1]`; pinned form -> +22 and +8443 `DENY (denied by policy /etc/qubes/policy.d/90-default.policy:22)`.
- Evidence tier: live nested Qubes OS 4.3.2 run (three arms) plus real policy engine. Not run on bare metal (not needed: no hardware or timing dependence).

## Duplicate check

qubes-issues and qubes-doc searched for ConnectTCP (issues and PRs, open and closed): only #855 (the qubes-doc PR that added these examples, closed/merged) and unrelated ConnectTCP issues. No open qubes-doc PR touches these lines (checked all 50 open PRs' patches; #1733 and #1741 touch other parts of `firewall.rst`). Tracker checkout at `33d4c83`: no file mentions the page's names (`Opening a single TCP port`, `30-user-networking`, `mytcp-service`); the 84 files that mention `ConnectTCP` are about other components.
