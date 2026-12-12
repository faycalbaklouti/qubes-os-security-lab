# Community tools: `qubes-os-helper` lets a qube write files into dom0, `liteqube` core-tor leaks UDP outside Tor, and the `arkenoi` QWT-NG testbed lets its dev qube take over other qubes

If you use the community `Gizooyx/qubes-os-helper` dom0 GUI to copy a file or a Salt formula from a qube into dom0, a compromised qube can write other files there too, such as `~/.bashrc` or a root-owned Salt grain under `/srv/salt/_grains/`. That gives it code execution in dom0 the next time you open a terminal or run Salt. This is the most important item here.

The other items are narrower. On `arkenoi/liteqube` `main`, qubes behind `core-tor` send all non-DNS UDP outside Tor, which the maintainer already fixed in an open PR. The `arkenoi` QWT-NG developer testbed lets its dev qube tag and then control any qube, but it's not part of the RPM that users install.

These are community projects, not Qubes OS itself, so everything here is in folder `02`.

| | |
|---|---|
| **Classification** | Folder `02`, community. Highest item HIGH (`qubes-os-helper`, compromised qube to dom0 code execution, needs the user to fetch from that qube). |
| **Affected versions** | `Gizooyx/qubes-os-helper` `53da352`; `arkenoi/liteqube` `main` `2ebfb2f` (fixed by open PR #20 `4ebcc13`); `arkenoi/qubes-win-idd-driver` `6fc67415`; `arkenoi/qubes-core-agent-windows` `9d1d598`; `arkenoi/qubes-dispvm-fetch` `1cb87db`; `Gizooyx/qubes-formulas` `35ab91f`. All were `HEAD` on 12 December 2026. |
| **How it was proven** | `qubes-os-helper`: the project's real `core.py` with a fake `qvm-run` that returns an attacker-built tar, run with bash and GNU tar 1.35 (the version in the Qubes 4.3 dom0). `liteqube`: a three-namespace `client -> core-tor -> upstream` model with `tcpdump` upstream. QWT-NG testbed: the generated policy evaluated with the real `qrexec` policy parser, and the screenshot service run under Xvfb with real `xprop`, `xwininfo` and `scrot`. Windows handlers: ASan harness and mingw Win64 builds. Nothing here was run in a live dom0 or a live Windows qube. Corrected 12 Dec: later runs on bare-metal Qubes OS 4.3.2 covered the `qubes-os-helper` fix ([proof](../../proofs/Gizooyx__qubes-os-helper__2/README.md)), the QWT-NG testbed fix ([proof](../../proofs/arkenoi__qubes-win-idd-driver__11/README.md)) and `qubes-dispvm-fetch` ([proof](../../proofs/arkenoi__qubes-dispvm-fetch__2/README.md)); the Windows handlers were still not run in a live Windows qube. |
| **Verified fix** | [`05`](../../patches/verified/final-completion-20261212/05-gizooyx-qubes-os-helper-tar-and-formula-hardening-v2.diff) to [`12`](../../patches/verified/final-completion-20261212/12-arkenoi-qubes-dispvm-fetch-single-file-mode.diff) in [`patches/verified/final-completion-20261212/`](../../patches/verified/final-completion-20261212/README.md). For `liteqube`, the maintainer's own [PR #20](https://github.com/arkenoi/liteqube/pull/20). |

## Findings, most important first

| # | Project | What breaks | Verdict | Patch and upstream |
|---|---|---|---|---|
| 1 | `Gizooyx/qubes-os-helper` | "Qube -> dom0" and "Copy formula into /srv/salt" extract the qube's whole `tar` stream into dom0 (`~` by default, or `/srv/salt` as root). The symlink check is skipped when `cut` dies of `SIGPIPE` on a long listing (20 of 20 runs). | HIGH | `05` (v2); [issue #1](https://github.com/Gizooyx/qubes-os-helper/issues/1), [PR #2](https://github.com/Gizooyx/qubes-os-helper/pull/2) |
| 2 | `arkenoi/liteqube` `core-tor` | IP forwarding, a `vif* -> eth0` accept rule and masquerade let QUIC, WebRTC/STUN and other UDP leave from the user's real IP | HIGH, already fixed upstream in open PR #20 | None needed; [PR #20](https://github.com/arkenoi/liteqube/pull/20) verified |
| 3 | `arkenoi/qubes-win-idd-driver` testbed policy | `admin.vm.tag.Set * win-idd-mgmt @anyvm allow` lets the dev qube put the testbed tag on `vault` or `sys-net`, then use `qubes.VMShell`, `property.Set` and `volume.CloneFrom` on it | MEDIUM, developer testbed only | `07` (v2); [issue #10](https://github.com/arkenoi/qubes-win-idd-driver/issues/10), [PR #11](https://github.com/arkenoi/qubes-win-idd-driver/pull/11) |
| 4 | same, `local.WinWindowShot` | When no window belongs to the target qube, a title-match fallback returns dom0 windows, for example a `user@dom0` terminal | MEDIUM, developer testbed only | `08` (v2), same issue and PR |
| 5 | `arkenoi/qubes-core-agent-windows` `open-url.c`, `vm-file-editor.c` | The fork has the same `qubes.OpenURL` and `qubes.OpenInVM` bugs as stock QWT ([#11363](https://github.com/QubesOS/qubes-issues/issues/11363), [#11364](https://github.com/QubesOS/qubes-issues/issues/11364), see advisory [`40`](40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md)), and ships the stock 4.2.2 binaries anyway | Same as upstream; not a new finding | `10`, `11` carry upstream PRs [#20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20) and [#21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21); `09` ships them |
| 6 | `arkenoi/qubes-dispvm-fetch` | With `--file`/`--sha256`, extra unverified files from the disposable are saved next to the verified file. They are inert (`0644`, fresh directory). | LOW hardening | `12`; [issue #1](https://github.com/arkenoi/qubes-dispvm-fetch/issues/1), [PR #2](https://github.com/arkenoi/qubes-dispvm-fetch/pull/2) |

### Why the first `qubes-os-helper` patch was replaced

The first patch limited extraction to the requested name and fixed the `SIGPIPE` check. Review bypassed it in 10 of 18 cases:

| Bypass | First patch | v2 |
|---|---|---|
| setuid-root file planted in `/srv/salt` (`sudo tar` keeps owner and mode) | extracted | owner and setuid bits dropped |
| Block device or FIFO (the check only looked for `l`) | extracted | refused |
| Hardlink to `~/.bashrc` | extracted | refused |
| Name `\056` (GNU tar unquotes it to `.`) | whole archive extracted | refused |
| Empty name or `.` | whole archive extracted | refused |
| Formula named `_grains` advertised by the qube, run as root during "Test (dry run)" | copied | name refused |

v2 is +8/-4 lines. It uses the same GNU tar binary to list and to extract, allows only regular files and directories, and extracts with `--no-same-owner --no-same-permissions --no-wildcards --no-unquote -- <name>`. It passes all 119 upstream tests, the 4 regression tests and all 18 bypass tests.

### `liteqube` PR #20

| Run | UDP/443 packets seen upstream | TCP/80 packets upstream | TCP reached Tor `TransPort` |
|---|---|---|---|
| `main` `2ebfb2f` | 5 of 5 | - | - |
| PR #20 `4ebcc13` | 0 of 5 | 0 | 1 of 1 |
| PR #20 with forwarding forced back on | 0 of 5 | 0 | 1 of 1 |

## Am I affected?

`qubes-os-helper`: you are affected if you run it in dom0 from a checkout at or before `53da352` and use either copy feature with a qube that could be compromised. In the checkout:

```sh
git log -1 --format=%h; grep -c -- '--no-same-owner' qubes_helper/core.py   # 0 means unpatched
```

`liteqube` core-tor, inside `core-tor`:

```sh
sysctl net.ipv4.ip_forward; sudo nft list ruleset | grep -E 'masquerade|oifname "eth0" accept'
```

`1` plus any matching rule means the leak is present.

QWT-NG testbed, in dom0:

```sh
grep -rn 'admin.vm.tag.Set.*@anyvm' /etc/qubes/policy.d/ 2>/dev/null
```

Any output means the dev qube can tag any qube.

## Workarounds

`qubes-os-helper`: until PR #2 is merged, don't use "Qube -> dom0" or "Copy formula" with a qube you don't trust. To copy one file, use `qvm-run --pass-io <qube> 'cat /path/file' > file`, which can only write that one file.

`liteqube`: apply PR #20, or in `core-tor` run `sudo sysctl -w net.ipv4.ip_forward=0 net.ipv6.conf.all.forwarding=0` and add a `counter drop` rule to `ip qubes forward`. Afterwards, from a client qube, `nc -u -w1 1.1.1.1 443 </dev/null` should produce no packet in a `tcpdump -ni eth0 udp port 443` started in the upstream qube.

QWT-NG testbed: remove the `admin.vm.tag.Set ... @anyvm` lines from `dom0/12`'s policy file and from `mgmt/10-win-idd-all.policy`, or apply `07`.

These workarounds were not run on the lab dom0.

## Refuted and downgraded claims

| Claim | Outcome |
|---|---|
| `Gizooyx/qubes-formulas`: `sys-mullvad` never applies its DNS redirect on a default (IPv6 off) install | **Refuted on Qubes OS 4.3.2.** `qubes-iptables` always loads `qubes-ipv6.nft`, because it compares the argument against `ip6tables` but is called with `ipv6`. Checked on a live 4.3.2 qube with IPv6 off: the chain exists and the unmodified file loads with exit 0. The first test loaded the unused `qubes-ipv6-disabled.nft` by hand. `06` is kept only as future-proofing and was not filed. |
| `arkenoi/liteqube` needs a new issue and patch | Not needed. The maintainer's open PR #20 fixes it completely. |
| QWT-NG tag policy and window screenshot bugs affect QWT-NG users | Downgraded. `dom0/` and `mgmt/` are the author's testbed and are not in the user RPM. |
| `qubes-gui-agent-windows` keycode >= 256 out-of-bounds read is a security bug | Refuted. The only sender is the trusted GUI daemon and real X keycodes are 8 to 255. Same as upstream PR #16. |
| `qubes-dispvm-fetch` smuggled files are dangerous | Downgraded to LOW. They need an already compromised disposable and nothing runs them. |
| First `open-url` and `vm-file-editor` patches | Replaced. The first `open-url` patch accepted `"`, `\` and non-ASCII. The first `vm-file-editor` patch used an extension denylist, which upstream maintainers had already rejected on #21. |

## What was not tested

No live dom0 run of `qubes-os-helper`, no live `core-tor` qube, no live dom0 with the testbed policies installed, no live Windows qube, and no `arkenoi` CI run for `09`.
