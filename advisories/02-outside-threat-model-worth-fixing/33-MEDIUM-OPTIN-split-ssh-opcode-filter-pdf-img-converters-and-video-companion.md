# <a name="opt-in-split-ssh-opcode-filtering-qvm-convert-pdf-password-re-encryption-guard-qubesimgconverter-path-handling-and-qubes-video-companion-qubesdb-hardening-non-qsb"></a>split-ssh lets client qubes misuse the shared agent, plus PDF converter, image converter and Video Companion fixes

With opt-in split-ssh, a compromised client qube can lock or wipe the vault's SSH agent for every other client, or add a key to it.  On Fedora vaults the agent also loads keys without the limits set in their option files. Until the fixes are installed, use `ask` rules for `qubes.SshAgent` and a separate vault for each security domain.

This audit reports the Fedora vault bug upstream as a security issue: [qubes-issues#11396][i11396] and pull request [qubes-app-linux-split-ssh#3][ssh3] carry the tag `[sec:mid]`. A compromised client qube allowed to use the agent can sign with vault keys without the required confirmation, host restriction or lifetime limit. This needs the opt-in `qubes-split-ssh` package, a Fedora vault with SELinux enforcing, and keys with `.ssh-add-option` files. On Qubes OS 4.3.2 with the shipped 1.1.0, a client signed without a prompt with a confirm-each-use key, signed arbitrary data with a key limited to github.com, and signed with a 30-second key 47 seconds after the service started.

This page is here because split-ssh is opt-in. The other findings are not shown to be security vulnerabilities under the Qubes threat model. The shared-agent attacks were demonstrated with real OpenSSH in a harness, not on a live Qubes system. Qubes has issued bulletins for similar gaps in optional split tools, so this audit raised it in the existing discussion [qubes-issues#1962](https://github.com/QubesOS/qubes-issues/issues/1962). The converter bugs concern defence in depth and correctness. A broken or compromised webcam qube can only disrupt dom0's webcam listing.

They are still worth fixing. One client qube can stop SSH for all the others, and the PDF converter can save an unencrypted file next to a PDF that the user asked to encrypt.

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM for the opt-in split-ssh items, LOW to MEDIUM for the default packages |
| Tag of this audit | `[sec:mid]` for the split-ssh option files, `[bug:low]` for the converter and Video Companion reports |
| Threat model | The option-file bug breaks per-key limits in opt-in setups. The rest is outside the QSB bar. |
| Shown by | split-ssh: real OpenSSH in a harness, and the option-file bug live on Qubes OS 4.3.2. Converters: tests and live runs. Video Companion: unit tests and a live listing failure. |
| Upstream | Two PDF fixes merged or closed, the split-ssh and Video Companion pull requests open, see [Upstream](#upstream) |
| Workaround | `ask` rules for `qubes.SshAgent`, and a separate vault per security domain |

## <a name="summary-of-verified-defects--fixes"></a>What goes wrong

### split-ssh exposes the whole agent protocol to client qubes

The `qubes.SshAgent` service connects client qubes directly to the vault's local `ssh-agent` socket through `socat`. A compromised client can remove all identities or lock the shared agent, denying SSH authentication to every other client. It can also add an identity or a smartcard key of its choice. OpenSSH 9.9 and later check PKCS#11 symbols before keeping a `dlopen` handle, so arbitrary non-PKCS#11 library execution is **not** claimed on those versions. The start script also creates a directory as root inside the user's home.

The fix creates the key directory as the user, passes `-P ""` to `ssh-agent`, and replaces the raw `socat` with a strict Python protocol filter. The filter allows only listing identities, signing requests and `session-bind@openssh.com`, which keeps destination-constrained keys from `ssh-add -h` working.

`-P ""` also stops `ssh-agent` from loading PKCS#11 smartcards inside the vault itself. The filter alone blocks client smartcard requests. If you load PKCS#11 hardware keys in the vault, omit `-P ""` from `start-agent`. For that reason, only the filter went [upstream](#upstream).

### On Fedora vaults, split-ssh loads keys without their limits

SELinux denies the read check that `start-agent` makes on a key's option file. The script loads the key without its options on every service start, including at vault boot. Pull request [#3][ssh3] reads the option file whenever it exists, and at DemiMarie's request of 14 December 2026 it treats an option file that can't be read as an error. On 18 December she wrote "I would switch to Python for this", and that night's revision moved key loading into one Python program shared by the service and `split-ssh`.

The pull request reports a live test of that revision on Qubes OS 4.3.2 with Fedora 44 and Debian 13 vaults ([proof][proof-ssh3]). From a client qube after a vault boot, the keys limited by confirmation, host or a linked option file were refused, and the plain and lifetime keys signed. The 60-second key was gone after 131 s. With a mode-000 option file, `split-ssh reload` names the file and exits 1. The service logs the unreadable option file, skips that key and loads the others.

### The PDF converter can save an unencrypted copy

If a compromised disposable replies with a `VIDEO ` header, `qvm-convert-pdf --password=...` skips re-encryption and saves an unencrypted video next to the encrypted PDF. A compromised PDF disposable already holds the PDF's password and plaintext. The patch also fixes newline injection in `--password`, a setup task left running after a header failure, a cancel of the wrong object, and the parsing of a multiline title with `Pages:`.

Three more bugs were reported on 12 December 2026 after testing the shipped and patched packages end to end:

- On Qubes OS 4.3.2 with the shipped `qubes-pdf-converter` 2.2.1, `qvm-convert-pdf` can't archive an original that sits on another filesystem, such as `/tmp`. It stops with `[Errno 18] Invalid cross-device link`, reports 0 of 1 files converted, exits 1 and leaves the original in `/tmp`. The same PDF in the home directory converts.
- A PDF with `Pages:` in its title fails with `invalid literal for int()`. This was reproduced live, and only the title field was tested.
- `qvm-convert-pdf --password` fails because `qubes-pdf-converter` doesn't depend on `qpdf`.

### The image converter misreads some file names

`qvm-convert-img` splits a local file name on any `:` and passes names that start with `-` or `+` to GraphicsMagick without `./`. The patch checks that the file exists before it splits a `filetype:filename` argument, validates the file type, and adds `./` to such names.

### Video Companion fails on malformed webcam entries

The opt-in `qubes-video-companion` dom0 extension raises exceptions on malformed QubesDB webcam entries. A method name typo breaks auto-attach. On 16 December 2026 this was shown live on Qubes OS 4.3.2: one malformed entry in any webcam qube makes `qvm-device webcam list` exit 1, and qubesd logs an unhandled exception ([qubes-issues#11381][i11381], [proof][proof-qvc49]). The sender also streamed video for an unsupported webcam port ([qubes-issues#11380][i11380]).

<details>
<summary>Files, functions and mechanisms</summary>

split-ssh (`qubes-app-linux-split-ssh` `b7082e9`): `qubes-rpc/qubes.SshAgent:35` (`exec socat - "UNIX-CONNECT:$sock"`) exposes `ssh-agent` as an unrestricted local UNIX socket. The requests are `SSH_AGENTC_REMOVE_ALL_IDENTITIES` (`19`), `SSH_AGENTC_LOCK` (`22`), `SSH2_AGENTC_ADD_IDENTITY` (`17`) and `SSH_AGENTC_ADD_SMARTCARD_KEY` (`20`). `src/start-agent:25` runs `install -d -o "$USER"` as `root` inside `$USER_HOME`. The fix creates `$KEYDIR` as `$USER`, and its filter allows only `SSH2_AGENTC_REQUEST_IDENTITIES` (`11`), `SSH2_AGENTC_SIGN_REQUEST` (`13`) and `session-bind@openssh.com` (`27`).

PDF converter (`qubes-app-linux-pdf-converter` `655ef2e` / `v2.2.1`): `client.py:691-735` accepts a `VIDEO ` header even when `self.password` is non-empty, which skips `_reencrypt()` (`not isinstance(self.base, VideoOutput)`) and saves unencrypted `.trusted.ogv` output next to the encrypted PDF. The other fixes are the `BatchEntry` versus `Task` cancel in `server.py:477` and multiline `/Title` `Pages:` parsing in `PdfRenderer.page_count()`. A proposed cumulative raw-RGB cap was dropped because it rejected valid A4 PDFs over 411 pages.

Image converter (`qubes-linux-utils` `qubesimgconverter` `4.3.19`): upstream `get_through_dvm()` (`__init__.py:304-306`) split `filename` on `:` unconditionally, and passed filenames starting with `-`/`+` to GraphicsMagick without `./`. The patch checks `os.path.exists(filename)` before splitting `filetype:filename`, validates `filetype` against `^[A-Za-z0-9+-]+$`, and prefixes `./` through `os.fsdecode()`. `IMG-03` was refuted: upstream `test_21` explicitly allows `png:path` output specifiers from trusted callers.

Video Companion (`qubes-video-companion` `b9a06e9`): the patch fixes `attach_and_notify()` (`on_device_attach_webcam` to `on_device_pre_attach_webcam`). It hardens the dom0 `WebcamDevice` QubesDB parsing against a self-parent `RecursionError`, a missing-`:` `ValueError`, a non-ASCII `formats` `UnicodeDecodeError` and prefix-matched `port_id` lookups (`f"/webcam-devices/{port_id}/"`). That lookup fix was unit-tested, not tested against a live `qubesd`. The sender now exits nonzero on an invalid `port_id`, and it loop-reads the 6-byte stream header while keeping odd screen-share dimensions working.

</details>

## <a name="am-i-affected--safe-workarounds"></a>Am I affected?

```bash
# Check installed packages in an AppVM (or dom0 for qubes-video-companion & qubes.SshAgent policy):
rpm -q qubes-split-ssh qubes-pdf-converter python3-qubesimgconverter qubes-video-companion 2>/dev/null || \
dpkg -l qubes-split-ssh qubes-pdf-converter python3-qubesimgconverter qubes-video-companion 2>/dev/null
# In dom0 (if using split-ssh):
grep -rn 'qubes\.SshAgent' /etc/qubes/policy.d/ 2>/dev/null || true
```

`qubes-pdf-converter` (`2.2.1`) and `python3-qubesimgconverter` (`4.3.19`) are installed by default. `qubes-app-linux-split-ssh` and `qubes-video-companion` are opt-in. In the last command's output, an `allow` rule lets a client use the vault's agent without a prompt.

## Workarounds

Until split-ssh is patched, use `ask` instead of `allow` for `qubes.SshAgent` in `/etc/qubes/policy.d/`. Give each untrusted security domain its own SSH vault so clients can't lock or clear another domain's keys. Check the policy with `qubes-policy-lint`. An `ask` rule only lets you refuse a connection to the agent. On a Fedora vault, a connection you allow can still use keys without the limits in their option files.

For the image converter, prefix `./` to local file names that start with `-` or `+`, as in `qvm-convert-img ./-photo.png out.png`. Rename files containing `:` before conversion. The converter splits on the first colon even with a `./` prefix.

## Fix and how it was tested

The patches are [`qubes-app-linux-split-ssh-main.patch`](../../patches/verified/frontiers/qubes-app-linux-split-ssh-main.patch) for the shared agent, the older series with `-P ""` (the option-file fix is pull request [#3][ssh3]), [`qubes-app-linux-pdf-converter-main.patch`](../../patches/verified/frontiers/qubes-app-linux-pdf-converter-main.patch), [`qubes-linux-utils-imgconverter-main.patch`](../../patches/verified/frontiers/qubes-linux-utils-imgconverter-main.patch) with [`r43`](../../patches/verified/frontiers/qubes-linux-utils-imgconverter-r43.patch), and [`qubes-video-companion-main.patch`](../../patches/verified/frontiers/qubes-video-companion-main.patch).

All 5 patch series passed deterministic tests that failed before the fix, a first hostile review and a second-round rebuild check ([build summary](../../verification/verified-patches/frontiers/build-converters-pw-SUMMARY.md)).

| Package | Tests |
|---|---|
| split-ssh | `70/70` end-to-end checks with OpenSSH 9.9 and 10.2 |
| PDF converter | `111/111` `pytest` with the real `pdfinfo` |
| Image converter | `22/22` tests with GraphicsMagick 1.3.42 and 1.3.45 |
| Video Companion | `22/22` `pytest`, and an odd-dimension check with GStreamer 1.28.9 |

`pylint` scored 10/10.

The closest Qubes bulletins cover similar split tools: [QSB-084](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-084-2022.txt), where a Split GPG client could make the vault's agent generate or delete keys, [QSB-124](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-124-2026.txt), a split-gpg2 command-filter bypass, and [QSB-120](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-120-2026.txt), where the CTAP proxy did not enforce request types. No bulletin matches the converter or Video Companion items.

## Upstream

| Finding | State on 19 December 2026 |
|---|---|
| split-ssh agent protocol | The tested filter went to [qubes-issues#1962][c1962] as a comment. The older patch was not sent, because forcing `ssh-agent -P ""` breaks PKCS#11 users. |
| split-ssh option files | [qubes-issues#11396][i11396] and [qubes-app-linux-split-ssh#3][ssh3] open, the pull request revised on 16 and 18 December 2026. |
| PDF archive on another filesystem | [qubes-issues#11393][i11393] closed, fixed by [qubes-app-linux-pdf-converter#67][pdf67], merged on 16 December 2026 |
| PDF title with `Pages:` | [qubes-issues#11394][i11394] open, issue only |
| PDF `--password` without `qpdf` | [qubes-issues#11397][i11397] closed as completed |
| Video Companion | [qubes-video-companion#48][qvc48] for [#11380][i11380], and [#49][qvc49] for [#11381][i11381], all open |
| Other PDF converter items | Not sent: no impact beyond the documented design |
| Image converter | Not sent: no submission is recorded |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

No tested input from another qube took control of the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution before or after the fix (`PC_CONTROLLED = 0`). The check used standalone harnesses and static analysis.

<details>
<summary>Scope, proof files and reproduction command</summary>

The proof covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM. The proof index lists Class A1 / Class A2.

`elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`). `py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC) and found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls.

In the mechanism suite [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect, and neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs. `22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proof is [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with its JSON verdict [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To reproduce from a clone:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Corrections to this page

On 12 December 2026 the page added the status of the newer reports.

Correction, 18 December 2026: the installation check queried `qubes-app-linux-split-ssh`, the name of the repository; the package is `qubes-split-ssh`.

Correction, 18 December 2026: `./` helps with leading `-` or `+`, not with `:` as previously stated. The image converter splits on the first colon anywhere in the name.

Correction, 18 December 2026: contrary to the earlier note, the 16 December run on Qubes OS 4.3.2 showed the `qubesd` listing failure live. Only unit tests covered the prefix-matched `port_id` lookup.

## Review records

<details>
<summary>Finding IDs and hostile reviews</summary>

The finding IDs are `SSH-01` and `SSH-02` (split-ssh), `PDF-01`, `PDF-04` and `PDF-05` (PDF converter), `IMG-01` and `IMG-02` (image converter), and `QVC-01`, `QVC-03` and `QVC-04` (Video Companion).

The hostile reviews are [`01-opus`](../../verification/verified-patches/frontiers/01-opus-hostile-verdict-lanes-1-2-3.md), [`05-gemini`](../../verification/verified-patches/frontiers/05-gemini-hostile-review-converters-pw.md) and [`11-opus`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md). A build and test matrix verified the revised commits without a second Gemini pass. `gemini-4-carbon` reviewed the initial patches, and `05-gemini` verified the GStreamer odd-dimension check. The `claude-fable-5-2` review was unavailable.

</details>

[c1962]: https://github.com/QubesOS/qubes-issues/issues/1962#issuecomment-7649654888
[i11396]: https://github.com/QubesOS/qubes-issues/issues/11396
[ssh3]: https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3
[proof-ssh3]: ../../proofs/QubesOS__qubes-app-linux-split-ssh__3-r4/README.md
[i11393]: https://github.com/QubesOS/qubes-issues/issues/11393
[pdf67]: https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67
[i11394]: https://github.com/QubesOS/qubes-issues/issues/11394
[i11397]: https://github.com/QubesOS/qubes-issues/issues/11397
[i11380]: https://github.com/QubesOS/qubes-issues/issues/11380
[i11381]: https://github.com/QubesOS/qubes-issues/issues/11381
[qvc48]: https://github.com/QubesOS/qubes-video-companion/pull/48
[qvc49]: https://github.com/QubesOS/qubes-video-companion/pull/49
[proof-qvc49]: ../../proofs/QubesOS__qubes-video-companion__49/README.md

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra, the upstream row of 18 December by Claude Fable 5.1 and the split-ssh update of 19 December by Claude Opus 5.5, both reviewed by GPT 6.3 Astra.