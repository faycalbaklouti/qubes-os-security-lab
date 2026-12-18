# Community tools: `qubes-os-helper` lets a qube write files into dom0, `liteqube` core-tor leaked UDP outside Tor, and the `arkenoi` QWT-NG testbed lets its dev qube take over other qubes

If you use the community `Gizooyx/qubes-os-helper` dom0 GUI to copy a file or a Salt formula from a qube into dom0, a compromised qube can write other files there too, such as `~/.bashrc` or a Salt grain owned by root under `/srv/salt/_grains/`. That gives it code execution in dom0 the next time you open a terminal or run Salt. Until the fix is merged, don't use its copy features with a qube you don't trust.

This is a security bug for users of `qubes-os-helper`, a community tool that doesn't ship with Qubes OS. The attacker is a compromised qube that the user copies a folder or formula from. It controls the whole `tar` stream it sends back, and it crosses from that qube into dom0, the most trusted domain. It needs the user to run one of the two copy features with that qube. It was shown with the real `core.py` of the project, and the fix was later tested on bare-metal Qubes OS 4.3.2. The other items are narrower. On `arkenoi/liteqube` `main`, qubes behind `core-tor` sent all UDP except DNS outside Tor, which the maintainer fixed himself. The `arkenoi` QWT-NG developer testbed lets its dev qube tag and then control any qube, but it isn't part of the RPM that users install. These community projects are separate from Qubes OS, so they belong here.

| Status | 18 December 2026 |
|---|---|
| Rating | HIGH on this tracker's scale for `qubes-os-helper`; the testbed items are MEDIUM and developer-only |
| Affected | `Gizooyx/qubes-os-helper` `53da352`, `arkenoi/liteqube` `main` `2ebfb2f`, `arkenoi/qubes-win-idd-driver` `6fc67415`, `arkenoi/qubes-core-agent-windows` `9d1d598`, `arkenoi/qubes-dispvm-fetch` `1cb87db` and `Gizooyx/qubes-formulas` `35ab91f`, all `HEAD` on 12 December 2026 |
| Shown by | Real project code with stand-ins, namespace models and the real qrexec policy parser. Three fixes were later tested on bare-metal Qubes OS 4.3.2. |
| Fix | Patches `05` to `12` in this repository. `liteqube` fixed upstream by the maintainer. |
| Upstream | `qubes-os-helper` issue and pull request open. `liteqube` PR #20 merged on 14 December 2026 ([details](#fix-and-upstream)). |
| Workaround | Don't use the copy features of `qubes-os-helper` with an untrusted qube ([details](#workarounds)) |

## Am I affected?

For `qubes-os-helper`, you are affected if you run it in dom0 from a checkout at or before `53da352` and use either copy feature with a qube that could be compromised. In the checkout:

```sh
git log -1 --format=%h; grep -c -- '--no-same-owner' qubes_helper/core.py   # 0 means unpatched
```

For `liteqube` core-tor, run this inside `core-tor`:

```sh
sysctl net.ipv4.ip_forward; sudo nft list ruleset | grep -E 'masquerade|oifname "eth0" accept'
```

`1` plus any matching rule means the leak is present.

For the QWT-NG testbed, run this in dom0:

```sh
grep -rn 'admin.vm.tag.Set.*@anyvm' /etc/qubes/policy.d/ 2>/dev/null
```

Any output means the dev qube can tag any qube.

## Workarounds

For `qubes-os-helper`, until PR #2 is merged, don't use "Qube -> dom0" or "Copy formula" with a qube you don't trust. To copy one file, use `qvm-run --pass-io <qube> 'cat /path/file' > file`, which can only write that one file.

For `liteqube`, apply PR #20, or in `core-tor` run `sudo sysctl -w net.ipv4.ip_forward=0 net.ipv6.conf.all.forwarding=0` and add a `counter drop` rule to `ip qubes forward`. Afterwards, from a client qube, `nc -u -w1 1.1.1.1 443 </dev/null` should produce no packet in a `tcpdump -ni eth0 udp port 443` started in the upstream qube.

For the QWT-NG testbed, remove the `admin.vm.tag.Set ... @anyvm` lines from the policy file of `dom0/12` and from `mgmt/10-win-idd-all.policy`, or apply `07`.

These workarounds weren't run on the lab dom0.

## Findings, most important first

| Item | Component, what breaks, the rating and the patch |
|---|---|
| 1 | `Gizooyx/qubes-os-helper`. "Qube -> dom0" and "Copy formula into /srv/salt" extract the whole `tar` stream of the qube into dom0: into `~` by default, or into `/srv/salt` as root. The symlink check is skipped when `cut` dies of `SIGPIPE` on a long listing (20 of 20 runs). HIGH. Patch `05` (v2). |
| 2 | `arkenoi/liteqube` `core-tor`. IP forwarding, a `vif* -> eth0` accept rule and masquerade let QUIC, WebRTC or STUN and other UDP leave from the real IP of the user. HIGH. The maintainer's own PR #20 fixes it, so no patch is needed here. |
| 3 | `arkenoi/qubes-win-idd-driver` testbed policy. `admin.vm.tag.Set * win-idd-mgmt @anyvm allow` lets the dev qube put the testbed tag on `vault` or `sys-net`, then use `qubes.VMShell`, `property.Set` and `volume.CloneFrom` on it. MEDIUM, developer testbed only. Patch `07` (v2). |
| 4 | The same testbed, `local.WinWindowShot`. When no window belongs to the target qube, a fallback that matches titles returns dom0 windows, for example a `user@dom0` terminal. MEDIUM, developer testbed only. Patch `08` (v2). |
| 5 | `arkenoi/qubes-core-agent-windows` `open-url.c`, `vm-file-editor.c`. The fork has the same `qubes.OpenURL` and `qubes.OpenInVM` bugs as stock Qubes Windows Tools ([#11363][i11363], [#11364][i11364], see [advisory 40](40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md)), and ships the stock 4.2.2 binaries anyway. The same as upstream, not a new finding. Patches `10` and `11` carry the upstream pull requests, and `09` ships them. |
| 6 | `arkenoi/qubes-dispvm-fetch`. With `--file` or `--sha256`, extra unverified files from the disposable are saved next to the verified file. They are inert: mode `0644`, in a fresh directory. LOW, hardening. Patch `12`. |

### Why the first `qubes-os-helper` patch was replaced

The first patch limited extraction to the requested name and fixed the `SIGPIPE` check. Review bypassed it in 10 of 18 cases:

| Bypass | First patch | v2 |
|---|---|---|
| A setuid-root file planted in `/srv/salt` (`sudo tar` keeps owner and mode) | extracted | owner and setuid bits dropped |
| A block device or FIFO (the check only looked for `l`) | extracted | refused |
| A hard link to `~/.bashrc` | extracted | refused |
| The name `\056` (GNU tar unquotes it to `.`) | whole archive extracted | refused |
| An empty name or `.` | whole archive extracted | refused |
| A formula named `_grains` advertised by the qube, run as root during "Test (dry run)" | copied | name refused |

v2 is +8/-4 lines. It uses the same GNU tar binary to list and to extract, allows only regular files and directories, and extracts with `--no-same-owner --no-same-permissions --no-wildcards --no-unquote -- <name>`. It passes all 119 upstream tests, the 4 regression tests and all 18 bypass tests.

### `liteqube` PR #20

| Run | Result |
|---|---|
| `main` `2ebfb2f` | 5 of 5 UDP/443 packets seen upstream. The TCP checks have no result for this run. |
| PR #20 `4ebcc13` | 0 of 5 UDP/443 packets and 0 TCP/80 packets upstream, and TCP reached the Tor `TransPort` in 1 of 1 tries |
| PR #20 with forwarding forced back on | The same as PR #20: 0 of 5, 0, and 1 of 1 |

## How it was shown

`qubes-os-helper` ran as the real `core.py` of the project with a stand-in `qvm-run` that returns a tar built by the attacker, under bash and GNU tar 1.35, the version in the Qubes 4.3 dom0. `liteqube` ran as a model of three namespaces, `client -> core-tor -> upstream`, with `tcpdump` upstream. For the QWT-NG testbed, the generated policy was evaluated with the real `qrexec` policy parser, and the screenshot service ran under Xvfb with the real `xprop`, `xwininfo` and `scrot`. The Windows handlers ran in an ASan harness and as mingw Win64 builds.

Later runs on bare-metal Qubes OS 4.3.2 covered the `qubes-os-helper` fix ([proof](../../proofs/Gizooyx__qubes-os-helper__2/README.md)), the fix of the QWT-NG testbed ([proof](../../proofs/arkenoi__qubes-win-idd-driver__11/README.md)) and `qubes-dispvm-fetch` ([proof](../../proofs/arkenoi__qubes-dispvm-fetch__2/README.md)).

Not tested: a live `core-tor` qube, a live Windows qube for the Windows handlers, and an `arkenoi` CI run for `09`.

## Fix and upstream

The patches [`05`](../../patches/verified/final-completion-20261212/05-gizooyx-qubes-os-helper-tar-and-formula-hardening-v2.diff) to [`12`](../../patches/verified/final-completion-20261212/12-arkenoi-qubes-dispvm-fetch-single-file-mode.diff) are in [`patches/verified/final-completion-20261212/`](../../patches/verified/final-completion-20261212/README.md).

| Item | Upstream, as of 17 December 2026 |
|---|---|
| 1. `qubes-os-helper` | [issue #1](https://github.com/Gizooyx/qubes-os-helper/issues/1) and [PR #2](https://github.com/Gizooyx/qubes-os-helper/pull/2), open, both tagged `[sec:high]` by this audit |
| 2. `liteqube` | The maintainer's own [PR #20](https://github.com/arkenoi/liteqube/pull/20), verified by this audit and merged by arkenoi on 14 December 2026 |
| 3 and 4. QWT-NG testbed | [issue #10](https://github.com/arkenoi/qubes-win-idd-driver/issues/10) and [PR #11](https://github.com/arkenoi/qubes-win-idd-driver/pull/11), open |
| 5. Windows handlers | Upstream pull requests [#20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20), approved by omeg on 10 December, and [#21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21), open. On #21 omeg proposed on 14 December a list of approved file handlers built from the system's handlers, and a design question from this audit of 16 December waits for his answer. |
| 6. `qubes-dispvm-fetch` | [issue #1](https://github.com/arkenoi/qubes-dispvm-fetch/issues/1) and [PR #2](https://github.com/arkenoi/qubes-dispvm-fetch/pull/2), open |

## Corrections

| Claim | Outcome |
|---|---|
| `Gizooyx/qubes-formulas`: `sys-mullvad` never applies its DNS redirect on a default install with IPv6 off | Refuted on Qubes OS 4.3.2. `qubes-iptables` always loads `qubes-ipv6.nft`, because it compares the argument against `ip6tables` but is called with `ipv6`. Checked on a live 4.3.2 qube with IPv6 off: the chain exists, and the unmodified file loads with exit 0. The first test loaded the unused `qubes-ipv6-disabled.nft` by hand. `06` is kept only as future-proofing and wasn't filed. |
| `arkenoi/liteqube` needs a new issue and patch | Not needed. The maintainer's PR #20 fixes it completely. |
| The tag policy and window screenshot bugs of QWT-NG affect QWT-NG users | Downgraded. `dom0/` and `mgmt/` are the testbed of the author and aren't in the user RPM. |
| The keycode >= 256 out-of-bounds read of `qubes-gui-agent-windows` is a security bug | Refuted. The only sender is the trusted GUI daemon, and real X keycodes are 8 to 255. The same as upstream PR #16. |
| The files smuggled through `qubes-dispvm-fetch` are dangerous | Downgraded to LOW. They need an already compromised disposable, and nothing runs them. |
| The first `open-url` and `vm-file-editor` patches | Replaced. The first `open-url` patch accepted `"`, `\` and non-ASCII characters. The first `vm-file-editor` patch used a denylist of extensions, which omeg turned down on #21 on 10 December. |

[i11363]: https://github.com/QubesOS/qubes-issues/issues/11363
[i11364]: https://github.com/QubesOS/qubes-issues/issues/11364

Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5.
