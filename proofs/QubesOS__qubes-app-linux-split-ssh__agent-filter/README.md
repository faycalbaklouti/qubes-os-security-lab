# split-ssh: a filter for qubes.SshAgent stops clients from changing the vault's agent

With the current package, any client qube of a split-ssh vault can send any request to the vault's agent. The service connects the client straight to the vault's `ssh-agent` through `socat`. In the stock run, one client qube removed all keys, locked the agent, added its own key and loaded a PKCS#11 module in the vault. Three patches replace `socat` with a small filter that forwards only key listing, signing and the `session-bind@openssh.com` extension. With the filter, all four requests were refused, and real `ssh` logins with the vault's three keys kept working. The runs were on Qubes OS 4.3.2 on physical hardware, and the logs are [`logs/live-main.log`](logs/live-main.log) and [`logs/live-filter.log`](logs/live-filter.log).

This is hardening. No key leaves the vault, and split-ssh makes no promise of isolation between the clients of one agent. The filter was offered as a [comment on QubesOS/qubes-issues#1962](https://github.com/QubesOS/qubes-issues/issues/1962#issuecomment-7649654888) on 12 December 2026, not as a pull request.

## Result

Client A sends the requests. Client B checks that logins still work. Stock is upstream main at `b7082e9`.

### What both builds do the same

| Test | Result with both builds |
|---|---|
| T1 B lists the vault keys | 3 keys |
| T2/T3 B real `ssh` login, ed25519 / RSA | LOGIN-OK |
| T4 B login to `target` with the destination-constrained key | LOGIN-OK |
| T5 same key, login to `other` | refused |
| T6 `scp` 100 kB and compare hashes | same hash |
| T7 8 parallel logins | 8/8 |
| T12 vault-side `split-ssh reload/add/list` | work |

### T8: A adds its own key

| Build | What happened |
|---|---|
| Stock | `Identity added`, and B sees A's key. |
| Filter | `agent refused operation`, and B sees 3 keys. |

### T9: A loads a PKCS#11 module that is in the vault

A ran `ssh-add -s /usr/lib64/pkcs11/libsofthsm2.so`.

| Build | What happened |
|---|---|
| Stock | `Card added`, B sees the token key, and `ssh-pkcs11-helper` runs in the vault. |
| Filter | `agent refused operation`, and no helper runs. |

### T10: A removes all keys, then B logs in

| Build | What happened |
|---|---|
| Stock | `ssh-add -D` prints `All identities removed.`, and B gets Permission denied. |
| Filter | `Failed to remove all identities.`, and B logs in: LOGIN-OK. |

### T11: A locks the agent, then B logs in

| Build | What happened |
|---|---|
| Stock | `ssh-add -x` prints `Agent locked.`, and B gets Permission denied. |
| Filter | `Failed to lock agent`, and B logs in: LOGIN-OK. |

With the filter, the vault journal has one line for each refused request, `split-SSH: refused request type 17/19/20/22/9`, and no tracebacks.

### What each patch is for

[`logs/live-ab-stock-vs-filter.log`](logs/live-ab-stock-vs-filter.log) used the same qubes, with only the vault's `/etc/qubes-rpc/qubes.SshAgent` swapped.

- AB1: a filter without the `session-bind` extension, which is patch 1 alone, refuses the destination-constrained key everywhere, even for `target`. Patch 2 keeps such keys usable, and T5 shows that the filter still enforces the constraint.
- AB2: 20 simultaneous logins from one client, alternating, 3 rounds each. Stock: 20, 19, 13 of 20. Filter: 13, 10, 13 of 20. The failed logins end with `Connection closed by 127.0.0.1 port 2222`, which is the `qvm-connect-tcp` side.
- 10 sequential logins took 3.4-5.9 s with stock and 4.3-5.6 s with the filter. The logs don't record dom0's KSM state for these times.
- Each login makes at least two qrexec calls from the same client. A likely cause of the AB2 failures is the per-qube qrexec concurrency limit ([QubesOS/qubes-issues#11059](https://github.com/QubesOS/qubes-issues/issues/11059)). The Python filter keeps each agent call open slightly longer, so it probably hits that limit a bit more often. This was not investigated further.

[`logs/harness-patch3-errors.log`](logs/harness-patch3-errors.log) is a harness run, not a live one. With patch 3, a missing agent socket gives one `split-SSH:` line instead of a 7-line traceback.

## Environment

- Qubes OS 4.3.2 on physical hardware, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`) and `qubes-core-dom0-4.3.53-1.fc41` in both runs. Both log headers record them.
- Both RPMs were built with the repository's `rpm_spec/split-ssh.spec.in` in a Fedora 44 container ([`scripts/build.sh`](scripts/build.sh)). The stock build is `qubes-split-ssh-1.1.0-1.k2a.main`, from upstream main b7082e9. The filter build is `qubes-split-ssh-1.1.0-1.k2b.filter`, from main plus `patch/0001..0003`.
- One throwaway template, a clone of `fedora-44-xfce`. The RPM, `openssh-server` and softhsm were installed in it offline.
- Four throwaway qubes on it, with no network. The vault runs the agent `work`, started with `split-ssh-agent@work`. Clients A and B run `split-ssh-forwarder@work`.
- The fourth qube is an ssh server. Its sshd on port 22 is the host `target`, and a second sshd on port 2022, with another host key, is the host `other`. The clients reach it with `qvm-connect-tcp`.
- One dom0 policy file names only these qubes (`30-e2e-k2.policy`, shown in each log). It was removed afterwards.
- The vault keys are ed25519, RSA 3072 (loaded with `-t 3600`) and an ed25519 key constrained with `ssh-add -h target`.

### `.ssh-add-option` files in the test

In the Fedora 44 template, SELinux is enforcing, and the agent service `split-ssh-agent@` can't read `.ssh-add-option` files. The audit log shows an AVC denial for `start-agent`. So the service loads keys without their options. The test scripts therefore run `split-ssh reload work` as the vault user after each agent start. That applies the `-h` and `-t` options correctly. This affects stock and filter in the same way. This separate bug, [QubesOS/qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396), has its [own record](../QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md).

## Not tested

- Debian templates and minimal templates. The filter needs `python3`, and the RPM and deb now require it.
- The repository's dom0 integration tests (`tests/splitssh`), which need the test package installed in dom0.
- `git` over ssh, because the template has no `git`. `scp` and plain `ssh` were run instead.

## Files

- [`logs/live-main.log`](logs/live-main.log): the stock run.
- [`logs/live-filter.log`](logs/live-filter.log): the filter run.
- [`logs/live-ab-stock-vs-filter.log`](logs/live-ab-stock-vs-filter.log): the AB runs.
- [`logs/harness-patch3-errors.log`](logs/harness-patch3-errors.log): the harness run of patch 3.
- [`logs/rpms-built.txt`](logs/rpms-built.txt) and [`logs/tplinstall.log`](logs/tplinstall.log): the builds and the template install.
- [`patch/`](patch/): the three commits on b7082e9.
- [`scripts/ssh.sh`](scripts/ssh.sh): the dom0 test script.
- [`scripts/ab.sh`](scripts/ab.sh): the AB runs.
- [`scripts/build.sh`](scripts/build.sh) and [`scripts/tplinstall.sh`](scripts/tplinstall.sh): the build and the template install.
- [`scripts/patch3-harness.sh`](scripts/patch3-harness.sh): the harness of patch 3.

The commits in `patch/` have the author faycalbaklouti and no Co-authored-by trailers, and their code is identical to the tested RPM.

[`logs/earlier-runs/`](logs/earlier-runs/) contains superseded runs. v1 used `.pub` files as `IdentityFile`, did not yet work around the SELinux issue above (so its T5 result means nothing) and had no token key in softhsm. v2 and v3 differ only in the parallel-login step. One filter run stopped because another test restarted qubesd. The tables above come only from the three `live-*.log` files.

Models used: tests by a model that the test record doesn't name, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
