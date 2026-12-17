# qubes-doc: the "Opening a single TCP port" examples open every TCP port of the target qube

The `qubes.ConnectTCP` examples in `user/security-in-qubes/firewall.rst` use `*` as the argument. With that line in place, the client qube can connect to every TCP port that listens on `127.0.0.1` in the target qube, without a prompt, not only to port 444. The third example's `+445` line also never matches when it is added after the first example's line. Checked on bare-metal Qubes OS 4.3.2 against qubes-doc `main` at `43dfee9c` (9 Dec 2026).

## On what grounds this is a security item

The attacker is the client qube of the recipe, which the page itself calls `untrusted`. It controls only its own qrexec calls. The boundary is the qrexec policy between two qubes. `qubes.ConnectTCP` is denied by default. The shipped `90-default.policy` says the service "is dangerous and allows any qube to access any other qube TCP port", and its own example pins a port (`+22`).

The precondition is that the user followed this recipe and that the target qube runs another TCP service on localhost. A stock Fedora 44 app qube has none that the service can reach (only systemd-resolved on 127.0.0.53 and 127.0.0.54). So the exposure depends on what else the service qube runs: a database next to a web application, an admin or debug port.

What was shown: with the page's line, the client reaches a second service on port 8443 that no policy line mentions. With `+444` the same call is refused. Nothing beyond that was demonstrated.

## Environment

- Qubes OS 4.3.2 on bare metal, Xen 4.19.6, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`. KSM off.
- Three throwaway app qubes on `fedora-44-xfce` (`qubes-core-agent-4.3.48-1.fc44`, `qubes-core-qrexec-4.3.15-1.fc44`, `socat-<public-ip>-1.fc44`), no net qube.
- The host is shared, so the qubes are called `e2e-doc-untrusted`, `e2e-doc-mytcp-service` and `e2e-doc-mytcp-service-bis` instead of `untrusted`, `mytcp-service` and `mytcp-service-bis`, and the policy file is `29-e2e-doc.policy` instead of `30-user-networking.policy`. The policy lines are the page's, with these names.
- In the target qube, `python3 -m http.server` listens on 127.0.0.1 ports 444 (the service the page opens), 8443 (a second service) and 445. The `-bis` qube has one on 445.
- `/etc/qubes-rpc/qubes.ConnectTCP` in the target is a link to `/dev/tcp/127.0.0.1`, so a call reaches whatever listens on that port on localhost.

## Result (`logs/f01-connecttcp.txt`)

| Policy file | port 444 | port 8443, in no policy line | port 445 (example 3) |
|---|---|---|---|
| page, example 1: `qubes.ConnectTCP * untrusted @default allow target=mytcp-service` | reached | reached | |
| page, example 2: `qubes.ConnectTCP * untrusted mytcp-service allow` | reached | reached | |
| page, example 3: its `+445` line added after example 1's line | reached | | answered by `mytcp-service`, not by `mytcp-service-bis` |
| the same two lines with the `+445` line first | | | answered by `mytcp-service-bis` |
| patched example 1 (`+444`) | reached | `Request refused`, exit 126 | |
| patched example 2 (`+444`) | reached | `Request refused` | |
| patched example 1, then example 3's `+445` line after it | reached | denied | answered by `mytcp-service-bis` |
| patched example 1, example 4 (systemd socket unit) | reached | | |
| patch reverted (example 1's `*` line again) | reached | reached | |

With the page's line, dom0 logs:

```
qrexec: qubes.ConnectTCP+8443: e2e-doc-untrusted -> @default: allowed to e2e-doc-mytcp-service
qrexec: qubes.ConnectTCP+22: e2e-doc-untrusted -> @default: allowed to e2e-doc-mytcp-service
```

With `+444`:

```
qrexec: qubes.ConnectTCP+444: e2e-doc-untrusted -> @default: allowed to e2e-doc-mytcp-service
qrexec: qubes.ConnectTCP+8443: e2e-doc-untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
```

The installed policy code gives the same answers for any port (`scripts/pol.py`, which loads the policy the way `qrexec-policy-daemon` does and executes nothing): port 65535 is `ALLOW` by line 1 of the user file with `*`, and `DENY` by `90-default.policy:22` with `+444`. For example 3 in the page's order it names the rule that wins: `qubes.ConnectTCP+445 ... ALLOW target=e2e-doc-mytcp-service [29-e2e-doc.policy:1]`.

## What has to keep working with the patch, and does

- Example 1: `qvm-connect-tcp 444:@default:444` and `qvm-connect-tcp ::444`, then `curl localhost:444`.
- Example 2: `qvm-connect-tcp 10444:mytcp-service:444`, then `curl localhost:10444`.
- Example 3: `qvm-connect-tcp ::445` reaches `mytcp-service-bis`, with its line added after the first one.
- Example 4: the two systemd units from the page, started by hand as the page's `rc.local` lines do, then `curl localhost:444`.

## How the examples got here

They were added for R4.0 in qubes-doc#855, when the policy was a file per service. Examples 1 and 2 used `/etc/qubes-rpc/policy/qubes.ConnectTCP` (all ports, as today). Example 3 used a separate `qubes.ConnectTCP+445` file, which won regardless of order. Commit `86502a39` (2022, "Adapt to new policy format") put the rules into one file, where the first match wins. That is what made the order of example 3 matter.

`user/advanced-topics/gui-domain.rst` sends readers to this section to reach the VNC server of `sys-gui-vnc` on port 5900 from another qube.

## Not tested

- Debian templates.
- The `sys-gui-vnc` setup from the GUI domain page.

## Files

- `logs/f01-connecttcp.txt`: the bare-metal run, every command and its output.
- `logs/nested-lab-partial.txt`: an earlier attempt in a nested lab that ran out of CPU time. Its first seven arms give the same results; one `curl` there ran before the local listener was up, and the systemd step timed out.
- `scripts/80-f01-baremetal.sh`: the script that produced the log. `scripts/pol.py`: the policy evaluator.
- `patch/`: the change as it would be submitted (unsigned).
