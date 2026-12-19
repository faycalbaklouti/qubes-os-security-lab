# qubes-doc: the "Opening a single TCP port" examples open every TCP port of the target qube

The firewall page's single-port recipe exposes every TCP port that listens on localhost in the target qube. Its policy line uses `*` as the qrexec argument, so the client qube can connect to any of them without a prompt, not only to port 444. The change pins the first two examples to `+444`, as the third example already pins `+445`. The recipe is "Opening a single TCP port to other network-isolated qube" in `user/security-in-qubes/firewall.rst`. It was checked on bare-metal Qubes OS 4.3.2, and every command and its output are in [`logs/connecttcp.txt`](logs/connecttcp.txt).

Pull request: [QubesOS/qubes-doc#1787](https://github.com/QubesOS/qubes-doc/pull/1787), opened on 14 December 2026 from this record and merged by hand on 19 December 2026. Its first commit had the tree `6b9b9420` tested here. A revision on 15 December replaced that commit, and the head is now `d7a88f06`. The revision has its own record, which the pull request now links: [QubesOS__qubes-doc__1787-connecttcp-one-port](../QubesOS__qubes-doc__1787-connecttcp-one-port/README.md).

## On what grounds this is a security item

The attacker is the client qube of the recipe, which the page itself calls `untrusted`. It controls only its own qrexec calls. The boundary is the qrexec policy in dom0: the user meant to open port 444, and the page's line opens every port that listens on localhost in `mytcp-service`. The shipped `90-default.policy` warns that `qubes.ConnectTCP` "is dangerous and allows any qube to access any other qube TCP port". It denies the service by default and pins a port (`+22`) in its own example, quoted at the top of `logs/connecttcp.txt`.

The precondition is that the user followed this recipe and that the target qube runs a second local service. A stock Fedora 44 app qube runs none that the service can reach: only systemd-resolved, on 127.0.0.53 and 127.0.0.54 (shown in the log). So the exposure depends on what else the service qube runs, for example a database or an admin port next to the service.

What was shown: with the page's line, a second service on port 8443, named in no policy line, answered `untrusted`. With `+444`, the same call was refused. Nothing beyond that was demonstrated.

## Result

In `mytcp-service`, `python3 -m http.server` listens on 127.0.0.1 ports 444, 8443 and 445. Port 444 is the service the page opens, and 8443 is a second service. In `mytcp-service-bis` it listens on 445.

| Policy line | port 8443 (in no policy line) | port 445 (example 3) |
|---|---|---|
| page, example 1 (`*`) | reached | |
| page, example 2 (`*`) | reached | |
| page, example 3's `+445` line added after example 1's | | wrong qube |
| changed example 1 (`+444`) | `Request refused` | |
| changed example 2 (`+444`) | `Request refused` | |
| changed example 1, then example 3's `+445` line | `Request refused` | right qube |
| change reverted (example 1's `*` line again) | reached | |

Port 444 was reached in every case. With the changed example 1, the systemd socket units of example 4 also reached port 444, and that case tested only port 444. On port 445, "wrong qube" means `mytcp-service` answered and "right qube" means `mytcp-service-bis` answered.

Port 8443 with the page's example 1, then with the changed example 1, and the policy decision dom0 logged for the second, from `logs/connecttcp.txt`:

```text
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[curl exit 0]
[...]
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
Request refused
[...]
curl: (52) Empty reply from server
[...]
--- dom0 journal since 2026-12-14 11:57:53 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
```

With the page's line, dom0 also allowed a call to port 22 (nothing listened there). With `+444`, dom0 refused 8443 and 22 with `denied by policy /etc/qubes/policy.d/90-default.policy:22`.

In the order of the page, example 3 never matched, because qrexec took the earlier `*` line. The examples were written for R4.0, where example 3 lived in its own `qubes.ConnectTCP+445` file. The conversion to the one-file policy format (commit `86502a39`, 2022) made the order matter.

## Setup

- Bare-metal Qubes OS 4.3.2: `qubes-core-qrexec-dom0-4.3.15`, `qubes-core-dom0-4.3.53`, Xen 4.19.6. KSM was off, and no result here is a timing or memory figure.
- Three throwaway app qubes on `fedora-44-xfce`, with `qubes-core-agent-4.3.48`, `qubes-core-qrexec-4.3.15` and `socat-1.8.1.3`. They have the page's names (`untrusted`, `mytcp-service`, `mytcp-service-bis`) and no net qube.
- The page's policy file, `/etc/qubes/policy.d/30-user-networking.policy`.
- qubes-doc `main` at `43dfee9c`.

## What has to keep working with the change, and does

- Example 1: `qvm-connect-tcp 444:@default:444` and `qvm-connect-tcp ::444`, then `curl localhost:444`.
- Example 2: `qvm-connect-tcp 10444:mytcp-service:444`, then `curl localhost:10444`.
- Example 3: `qvm-connect-tcp ::445` reaches `mytcp-service-bis`, with its line added after example 1's.
- Example 4: the page's two systemd units, started as its `rc.local` lines do, then `curl localhost:444`.

Sphinx 8.1.3 gave 0 warnings on `main` and with the change, treating warnings as errors as Read the Docs does (`logs/sphinx-build.txt`).

## Not tested

Debian templates, and the `sys-gui-vnc` setup that `user/advanced-topics/gui-domain.rst` sends to this section.

## Files

- [`logs/connecttcp.txt`](logs/connecttcp.txt): every command and its output. This is the run quoted in the first version of the pull request.
- [`logs/connecttcp-first-run.txt`](logs/connecttcp-first-run.txt): an earlier run of the same steps with the same results. Its dom0 journal excerpts also caught the previous step's last decisions, so the final script waits one second before each step.
- [`logs/sphinx-build.txt`](logs/sphinx-build.txt): the strict documentation build of `main` and of the change, built from an unsigned commit with the same tree (`6b9b9420`) as the pull request's first signed commit.
- [`scripts/30-connecttcp.sh`](scripts/30-connecttcp.sh): the steps, run in dom0. [`scripts/run-with-lock.sh`](scripts/run-with-lock.sh) and [`scripts/run-with-lock-2.sh`](scripts/run-with-lock-2.sh) ran it under the test host's shared lock (the first one also made the backups for the emergency restore check).
- [`patch/`](patch/): the change. The first signed commit of the pull request has the same tree.

Models used: tests by Claude Fable 5.2, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
