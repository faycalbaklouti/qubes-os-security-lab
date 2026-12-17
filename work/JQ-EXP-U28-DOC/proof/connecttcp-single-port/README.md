# qubes-doc: the "Opening a single TCP port" examples open every TCP port of the target qube

The firewall page's recipe for opening one TCP port between two network-isolated qubes (`user/security-in-qubes/firewall.rst`, "Opening a single TCP port to other network-isolated qube") uses `*` as the qrexec argument. With that policy line, the client qube can connect, without a prompt, to every TCP port listening on localhost in the target qube, not only to port 444. The pull request pins the first two examples to `+444`, as the third example already pins `+445`.

## On what grounds this is a security item

The attacker is the client qube of the recipe, which the page itself calls `untrusted`. It controls only its own qrexec calls. The boundary is the qrexec policy in dom0: the user meant to open port 444, and the page's line opens every port that listens on localhost in `mytcp-service`. The shipped `90-default.policy` warns that `qubes.ConnectTCP` "is dangerous and allows any qube to access any other qube TCP port", denies it by default, and pins a port (`+22`) in its own example (quoted at the top of `logs/connecttcp.txt`).

The precondition is that the user followed this recipe and that the target qube runs a second local service. A stock Fedora 44 app qube runs none that the service can reach: only systemd-resolved, on 127.0.0.53 and 127.0.0.54 (shown in the log). So the exposure depends on what else the service qube runs, for example a database or an admin port next to the service.

What was shown: with the page's line, a second service on port 8443, named in no policy line, answered `untrusted`. With `+444`, the same call was refused. Nothing beyond that was demonstrated.

## Result

Bare-metal Qubes OS 4.3.2: `qubes-core-qrexec-dom0-4.3.15`, `qubes-core-dom0-4.3.53`, Xen 4.19.6, KSM off. Three throwaway app qubes on `fedora-44-xfce` (`qubes-core-agent-4.3.48`, `qubes-core-qrexec-4.3.15`, `socat-<public-ip>`) with the page's names (`untrusted`, `mytcp-service`, `mytcp-service-bis`), no net qube, and the page's policy file `/etc/qubes/policy.d/30-user-networking.policy`. qubes-doc `main` at `43dfee9c`. In `mytcp-service`, `python3 -m http.server` listens on 127.0.0.1 ports 444 (the service the page opens), 8443 (a second service) and 445; in `mytcp-service-bis`, on 445.

| Policy line | port 444 | port 8443 (in no policy line) | port 445 (example 3) |
|---|---|---|---|
| page, example 1 (`*`) | reached | reached | |
| page, example 2 (`*`) | reached | reached | |
| page, example 3's `+445` line added after example 1's | reached | | answered by `mytcp-service`, not `mytcp-service-bis` |
| changed example 1 (`+444`) | reached | `Request refused` | |
| changed example 2 (`+444`) | reached | `Request refused` | |
| changed example 1, then example 3's `+445` line | reached | `Request refused` | answered by `mytcp-service-bis` |
| changed example 1, example 4 (systemd socket units) | reached | | |
| change reverted (example 1's `*` line again) | reached | reached | |

With the page's line, dom0 also allowed a call to port 22 (nothing listened there). With `+444`, dom0 refused 8443 and 22 with `denied by policy /etc/qubes/policy.d/90-default.policy:22`.

Example 3's line never matched in the page's order because qrexec uses the first matching line, and the `*` line comes first. The examples were written for R4.0, where example 3 lived in its own `qubes.ConnectTCP+445` file; the conversion to the one-file policy format (commit `86502a39`, 2022) made the order matter.

## What has to keep working with the change, and does

- Example 1: `qvm-connect-tcp 444:@default:444` and `qvm-connect-tcp ::444`, then `curl localhost:444`.
- Example 2: `qvm-connect-tcp 10444:mytcp-service:444`, then `curl localhost:10444`.
- Example 3: `qvm-connect-tcp ::445` reaches `mytcp-service-bis`, with its line added after example 1's.
- Example 4: the page's two systemd units, started as its `rc.local` lines do, then `curl localhost:444`.

The documentation builds with Sphinx 8.1.3 and warnings as errors, as Read the Docs builds this repository, with 0 warnings on `main` and with the change (`logs/sphinx-build.txt`).

## Not tested

Debian templates, and the `sys-gui-vnc` setup that `user/advanced-topics/gui-domain.rst` sends to this section.

## Files

- `logs/connecttcp.txt`: every command and its output; this is the run quoted in the pull request.
- `logs/connecttcp-first-run.txt`: an earlier run of the same steps with the same results. Its dom0 journal excerpts also caught the previous step's last decisions, so the final script waits one second before each step.
- `logs/sphinx-build.txt`: the strict documentation build of `main` and of the change, built from an unsigned commit with the same tree (`6b9b9420`) as the pull request's signed commit.
- `scripts/30-connecttcp.sh`: the steps, run in dom0. `scripts/run-with-lock.sh` and `scripts/run-with-lock-2.sh` ran it under the test host's shared lock (the first one also made the backups for the emergency restore check).
- `patch/`: the change (the pull request's signed commit has the same tree).
