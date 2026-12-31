# Wave 40: Wayland proxy, virtio-gpu, Split GPG, fwupd and split-browser fixes

This wave audited 13 repositories, from the Wayland proxy and the GPU backend to Split GPG, firmware updates and the file converters. It found no QSB-eligible security boundary break in Qubes OS 4.3.2 and published 43 tracker-only defensive commits in two verified proof bundles.

The fixes cover descriptor and object id handling in the Wayland proxy and the clipboard error paths of the GUI daemon. They also cover the empty `gnupghome` setting and the subkey keyring of Split GPG 2, firmware version comparison in `qubes-fwupd`, and the Ctrl-Shift-S move in split-browser. We submitted nothing upstream.

## Scope

Two audit tracks read the code and checked each finding against the code, the tools it runs with and real data. One track looked at the Wayland, virtio-gpu, vhost and GUI components. The other looked at Split GPG, firmware updates, the converters, the Thunderbird add-on and split-browser.

| Audit track | Repositories with commits | Repositories without commits |
|---|---|---|
| Wayland, virtio-gpu, GUI and RPM verification: 7 findings | `qubes-virtgpu-host`, `qubes-vhost-frontend`, `qubes-wl-cross-domain-proxy`, `qubes-rpm-oxide`, `qubes-gui-daemon` | `qubes-gui-common`, where the audit found nothing |
| Split GPG, firmware updates, converters and split-browser: 12 findings | `qubes-app-linux-split-gpg2`, `qubes-app-linux-split-gpg`, `qubes-fwupd`, `rustybird/qubes-app-split-browser` | `qubes-app-thunderbird`, `qubes-app-linux-img-converter`, `qubes-app-linux-pdf-converter`, where the findings did not hold up or need a maintainer decision |

Three packages have version 0.0.0 and are not in Qubes OS 4.3.2: the virtio-gpu host, the vhost frontend and the guest Wayland proxy. The RPM verifier, the GUI protocol headers and the GUI daemon ship in it. The split-browser package is a community package outside the official distribution.

A repository without a commit is not proven clean. It only means the audit found nothing that this wave could fix with a test.

## Bundle 1: Wayland proxy, virtio-gpu, vhost frontend, rpm-oxide and GUI daemon

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-virtgpu-host` | 11 | A guest can no longer create a Wayland object with id 0. The proxy queues at most 256 file descriptors. A read of zero bytes counts as a closed connection, so the epoll loop sleeps again. A read that loses descriptors fails. Padding bytes after arrays and strings are zero. The cross-domain worker no longer hands out ids that its epoll tokens use. A fence on the channel ring of a context without a worker returns an error. Four commits add tests. |
| `qubes-vhost-frontend` | 3 | A write to `DriverFeatures` replaces the selected word, so bits of an earlier negotiation clear. One commit prepares the fix and one adds a test. |
| `qubes-wl-cross-domain-proxy` | 6 | A client whose setup fails no longer stops the event loop for every other client. A client that seals its shm pool against writes can create the pool. Padding bytes are zero. Three commits add tests. |
| `qubes-rpm-oxide` | 2 | `RPMPackage::read()` returns an error instead of panicking when a multibyte character of the package name straddles byte 65. One commit adds a test. |
| `qubes-gui-daemon` | 8 | The clipboard code retries an interrupted `waitpid()`, closes two sockets when `fork()` fails, and reports a failed or short read. `ebuf_random_delay()` retries an interrupted `getrandom()`. `shm_segsz_mfns()` returns 0 for an empty list. The `log_level` of the config file is no longer replaced by the default. `restart_guid()` exits after a failed `execv()`. A failed write of a copied clipboard clears the clipboard. |

Proof bundle: [qubes-defensive-virtgpu-vhost-wlproxy-rpmoxide-guid-20261231](../../proofs/qubes-defensive-virtgpu-vhost-wlproxy-rpmoxide-guid-20261231/README.md), also as a [folder at commit 732cff7](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/732cff73a8f8cb96c9cab95b6aab74d289b71e54/proofs/qubes-defensive-virtgpu-vhost-wlproxy-rpmoxide-guid-20261231). It holds 30 commits, the patches, the GUI daemon harnesses and the verification log.

## Bundle 2: Split GPG, qubes-fwupd and split-browser

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-app-linux-split-gpg2` | 4 | An empty `gnupghome` selects the default GnuPG home and wins over `isolated_gnupghome_dirs`. Before, the server stopped with a config error. The subkey keyring is rebuilt when a key directory of the source keyring changes. With keyboxd, a deleted secret subkey stayed in the keyring that clients use. Two commits add tests. |
| `qubes-app-linux-split-gpg` | 2 | `gpg-client-wrapper` stops when it cannot open the `-o` file. `-o -&N` writes to file descriptor N, as gpg does, instead of creating a file named `-&N`. |
| `qubes-fwupd` | 6 | Updating and downgrading no longer fail on a firmware version that Python's `packaging` rejects, such as `F907.14.10`. In the LVFS metadata 11% of the releases have such a version. Updating Heads looks for the board `x230` on a ThinkPad X230. A release without a description no longer raises a `KeyError`. Three commits add tests. |
| `rustybird/qubes-app-split-browser` | 1 | Ctrl-Shift-S passes `./*` to the move command. A download named `--` or `--ignore-symlinks` was read as an option, was not copied, and was deleted. |

Proof bundle: [qubes-defensive-splitgpg2-splitgpg-fwupd-splitbrowser-20261231](../../proofs/qubes-defensive-splitgpg2-splitgpg-fwupd-splitbrowser-20261231/README.md), also as a [folder at commit 3d7aa7e](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/3d7aa7e4d23ba6ce7b6a5d11a777766f338e8e4d/proofs/qubes-defensive-splitgpg2-splitgpg-fwupd-splitbrowser-20261231). It holds 13 commits, the patches, the harnesses and the verification log.

## Verification

Each bundle has a `verify.sh` that applies the series to clean clones, compares every tree with `trees.json` and checks that the new tests fail without the fixes and pass with them.

| Bundle | Check | Result |
|---|---|---|
| 1 | Rust tests of `qubes-virtgpu-host`, `qubes-wl-cross-domain-proxy`, `qubes-vhost-frontend` and `qubes-rpm-oxide` | All tests pass on the patched tree. With only the fixes reverted, exactly 7, 3, 1 and 1 tests fail. |
| 1 | `qubes-gui-daemon` C harnesses, built with `-Wall -Wextra -Werror`, one under AddressSanitizer, LeakSanitizer and UBSan and one under UBSan | On the base tree 9 checks fail and 1 control passes. On the patched tree all 10 pass with no sanitizer report. |
| 1 | `rustfmt` and `clippy` | No new message on the patched tree. `clippy -D warnings` already fails on the base of every Rust crate with rustc 1.101. |
| 2 | Tests of `qubes-app-linux-split-gpg2` | Each fix fails its new test on the base and passes after. `pylint` rates the package 10.00/10 and `mypy --strict` passes. |
| 2 | `qubes-app-linux-split-gpg` harness | The `-o` and `-o -&N` checks fail on the base and pass after the second patch. |
| 2 | `qubes-fwupd` test module | The new tests fail on the base and pass with the fixes. The whole module passes with all patches. |
| 2 | `qubes-app-split-browser` harness and `node --check sb.js` | Three checks fail before the fix and pass after. |

Nothing ran on a Qubes OS system, under Xen, in a compositor or with a virtio-gpu device. Neither bundle was built as an RPM or DEB package. The C harness of the GUI daemon replaces eight library calls and needs a private mount namespace.

The `TC_Server` tests of Split GPG 2 hang in the sandbox, so only `TC_Config` ran there. `test_qubes_fwupd_heads.py` cannot be imported on Python 3.12 or newer, so the new Heads tests sit in `test_qubes_fwupdmgr.py`. No commit has a `Signed-off-by` line.

## Observations without a patch

The audit tracks reported 19 findings. The bundles fix part of them, and the table lists what is left, with the evidence the bundles give for each.

| Observation | Why there is no patch | Evidence |
|---|---|---|
| The Wayland proxy keeps the abstract listener of its compositor connection open for the whole session. | A fix has to close the stop descriptor only after the compositor accepted the proxy connection. No compositor was available. | Read from the proxy code and the `security-context-v1` protocol text. No run. |
| The virtio-gpu backend completes fenced cursor-queue commands on the control queue, drops fences of a destroyed context, does not check the blob size against its handle and cuts the 64-bit blob id to 32 bits. | Each needs a renderer and live virtqueues. | Read from the code. No run. |
| `qubes-vhost-frontend` hands a raw socket descriptor to a worker thread, keeps a guest after its first device failed and exits on a non-numeric XenStore path. | Each runs only with Xen and XenStore, and the crate has no test fixture. | Read from the code. No run. |
| `qubes-rpm-oxide` writes every signature under the RSA tags. | RPM 4.19.1 and 4.20.0 do not compare the tag with the algorithm when they verify, and a fix changes a public struct. | `lib/rpmvs.c` of both RPM versions, cited in the bundle README. No failing case. |
| `qubes-app-thunderbird` exports the attachment of the wrong message from an `.eml` window. | Thunderbird's own code returns `undefined` unless the active tab is a mail tab. | Mozilla source lines cited in the bundle README. |
| Split GPG: `-&N` is read as an input file only after `--`. | gpg does the same and rejects it otherwise, and GPGME puts `--` first. | [`harnesses/evidence/gpg-special-filenames.sh`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3d7aa7e4d23ba6ce7b6a5d11a777766f338e8e4d/proofs/qubes-defensive-splitgpg2-splitgpg-fwupd-splitbrowser-20261231/harnesses/evidence/gpg-special-filenames.sh) |
| `qubes-fwupd` picks the last checksum as SHA-256. | The LVFS lists SHA-1 and then SHA-256 for all 9791 releases, and fwupd keeps that order. | [`harnesses/evidence/lvfs-metadata.py`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3d7aa7e4d23ba6ce7b6a5d11a777766f338e8e4d/proofs/qubes-defensive-splitgpg2-splitgpg-fwupd-splitbrowser-20261231/harnesses/evidence/lvfs-metadata.py), which prints the counts from the metadata. |
| The converter dialogs stay open at 0% under `zenity --auto-close`. | zenity exits with status 0 when its input closes, so the dialogs close with or without `--progress`. | zenity 3.44.0 and 4.0.0 `progress.c` lines cited in the bundle README. |
| The Theora encoder exits 0 for a video narrower than 18 pixels. | The FFmpeg decoder rejects such a stream by design, and the stream is not corrupt. Other decoders were not tested. | [`harnesses/evidence/ffmpeg-theora-width.sh`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3d7aa7e4d23ba6ce7b6a5d11a777766f338e8e4d/proofs/qubes-defensive-splitgpg2-splitgpg-fwupd-splitbrowser-20261231/harnesses/evidence/ffmpeg-theora-width.sh) |
| The PDF converter gives `report.pdf` and `report.docx` the same trusted file name. | What should happen on a clash is a decision for the maintainers. | The behavior follows from `with_suffix()`. No test. |
| A compromised disposable can flood the persistent split-browser qube with background handlers. | It needs a compromised disposable and can only slow the qube down. | Read from `split-browser`. No run. |

The bundle READMEs list further smaller items, among them the `~` in `gnupghome`, the agent placeholder script and the zero-copy resize of the Wayland proxy.

## Result

No exploit was run and no security impact is claimed. The audit tracks rated all 19 findings as not QSB-eligible for Qubes OS 4.3.2. Each commit is a functional or hardening fix.

Four findings in `qubes-virtgpu-host` and `qubes-vhost-frontend` sit on the guest boundary of the unshipped 0.0.0 packages. They would matter if those packages ship in a later release. The bundle leaves the listener finding without any patch, along with the virtio-gpu backend and `qubes-vhost-frontend` defects in the table above. In Qubes OS 4.3.2 the closest to a security effect is the Split GPG 2 subkey keyring. With keyboxd, a deleted secret subkey stayed available to authorized client qubes until the fix.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in the Wayland, virtio-gpu, GUI and RPM repositories | Gemini 4 Neon |
| Bug finding in the Split GPG, firmware update, converter and split-browser repositories | Gemini 4 Carbon |
| Checks of every finding, patches, tests, harnesses, bundle texts and this report | Claude Sonnet 5.5 |
| Review of bundle 1, two rounds | Gemini 4 Neon |
| Review of bundle 2, one round | Gemini 4 Neon |
| Review of this report, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and this report, and Gemini 4 Neon reviewed both, without hand checks.
