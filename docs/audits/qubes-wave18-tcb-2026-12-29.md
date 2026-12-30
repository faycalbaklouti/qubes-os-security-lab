# Audit update 29 December 2026: Wave 18, the upstream delta and four more areas

Wave 18 audited the 27 to 29 December upstream commit delta across 73 repositories, the HVM Linux stubdomain with the R4.4 Wayland and virtio-gpu preview components, nine split-credential and file-converter repositories, and five dom0 firmware, update, storage and udev repositories. It found no new break of a Qubes isolation boundary in shipped Qubes OS 4.3.2, and `qubes-vmm-xen` `v4.19.6-10` on the 4.3 branch resolves XSA-553.

The 18 verified bugs below are R4.4-preview and defense-in-depth fixes. They stay in this tracker, and we opened no `qubes-issues` tickets. Every candidate was checked against the current upstream code, against our earlier submissions and against the Qubes threat model. A second reviewer from a different model family then re-ran all five test programs in [proofs/wave18-harnesses-20261229](../../proofs/wave18-harnesses-20261229) and re-read the cited source on the exact commits. That review checked 19 items: the 18 findings and the R4.3 XSA-553 resolution. It confirmed 15 as written, which are 14 findings and the XSA-553 resolution, and corrected the other 4 findings. It dropped none. [submissions.md](../submissions.md) lists every issue and pull request the audit has opened so far.

| Area | Bugs that stay here | In shipped Qubes OS 4.3.2 |
|---|---:|---|
| Upstream delta since 27 December | 2 | No, both are in R4.4 preview components |
| HVM stubdomain and R4.4 preview | 5 | One, a 16-byte stack leak to a more privileged daemon |
| Split credentials and converters | 4 | Yes, all in opt-in or per-request code |
| Dom0 storage, features and `qubes-fwupd` | 7 | Five, and each needs admin rights or an opt-in feature |

## Defensive patches for these findings

Fifteen of the 18 items have a defensive patch and a test in two proof bundles of this tracker. The two upstream delta items have none, and the table names the parts of other items that stay unpatched.

| Item | What the patch changes | Proof bundle |
|---|---|---|
| Stack leak in `send_wmhints()` | Zeroes the window hints message before it is sent | [stubdomain, Wayland and admin bundle][pb-b8] |
| Chained buckets in the QEMU map cache | The invalidate walks the whole chain and unmaps every entry that is not locked | [stubdomain, Wayland and admin bundle][pb-b8] |
| Tiny `wp_viewport` source | Rounds the source size up so it keeps one pixel. The title prefix, NUL string and position overflow items have no patch | [stubdomain, Wayland and admin bundle][pb-b8] |
| `qubes-vhost-frontend` status register | A write of 0 resets the device and a new activation stops the older worker. The small guest size wrap has no patch | [stubdomain, Wayland and admin bundle][pb-b8] |
| `qubes-app-u2f` malformed replies | Answers short, failed, incomplete and oversized replies from `sys-usb` instead of raising | [split credentials, storage and fwupd bundle][pb-b9] |
| Split GPG 2 `%0d` and `%0a` | Writes uppercase escapes so the reader accepts its own output | [split credentials, storage and fwupd bundle][pb-b9] |
| Split GPG TOFU trust model | Refuses `tofu` trust models, so no `tofu.db` appears in the vault | [split credentials, storage and fwupd bundle][pb-b9] |
| `split-ssh enroll` | Copies `.ssh-add-option` and creates the agent directory with mode 0700. The original key that stays behind and the missing argument error have no patch | [split credentials, storage and fwupd bundle][pb-b9] |
| `CustomPersist` and `VMConfig` feature checks | Checks the value before it is stored | [stubdomain, Wayland and admin bundle][pb-b8] |
| `preload-dispvm-delay` with `inf` and `nan` | Refuses values that are not finite | [stubdomain, Wayland and admin bundle][pb-b8] |
| `is_preload_outdated()` and `ephemeral-storage` | Reads the feature the way a start does | [split credentials, storage and fwupd bundle][pb-b9] |
| `private-changes` on `xvde` | Lists the volume as a system disk and not as a user-attached device | [split credentials, storage and fwupd bundle][pb-b9] |
| `import_volume()` across volume groups | Takes the snapshot path only inside one volume group. The revision guard that never fires has no patch | [split credentials, storage and fwupd bundle][pb-b9] |
| `qubes-fwupd` refresh check and tty reads | Raises when the refresh output differs and no longer swallows read errors. The Heads timestamp check has no patch | [split credentials, storage and fwupd bundle][pb-b9] |
| `qubes-core-admin-linux` temporary directory | Removes the archive directory in dom0. The ZFS partition regex has no patch | [split credentials, storage and fwupd bundle][pb-b9] |

Each patch is a defensive fix with a test that fails on the unpatched source and passes with the fix. The tests are unit, sanitizer and model harnesses that ran on a build host. None ran on a Qubes OS system, on Xen or in a Windows qube. These are not Qubes Security Bulletins. We have not sent them upstream, because new upstream submissions are paused, and they carry no `Signed-off-by`, so a person has to review them first. Each bundle page names the model from another family that reviewed it and lists what its tests did not cover.

[pb-b8]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/d1cabca958bc/proofs/qubes-defensive-stubdom-wayland-admin-20261230
[pb-b9]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/b72a95af5005/proofs/qubes-defensive-split-crypto-storage-fwupd-20261230

## The upstream delta and XSA-553

Between 27 and 29 December, upstream pushed new commits to five of the repositories. Most of them are clean. Only one matters for 4.3.2. On 28 December the Xen package for the 4.3 branch got the XSA-553 fix in commit `868e9a9`, and the next commit bumps the version to `v4.19.6-10`. XSA-553 is the x86 emulator bug where a missing hook was called through a NULL pointer. The update closes the Xen finding that our earlier report left open on `release4.3`. R4.4 `main` still carried Xen 4.22.1 without the fix when we checked, and that was already in the tracker.

The same commits changed the R4.4 preview of virtio-gpu and Wayland, and two small bugs came out of them. Both are in components that are version `0.0.0` and are not part of Qubes OS 4.3.2.

### Imported blob crash in the virglrenderer fork

`qubes-virtgpu-host` builds against a fork of `virglrenderer` that has new native-context code for Intel and AMD GPUs. When a guest attaches a resource that has no file descriptor, the code tests for `0` instead of `-1`. The failed mapping then leaves an error value in a pointer that the next command treats as valid, and the host backend process dies with `SIGSEGV`. The second bug maps a fixed 0x4000 bytes whatever the real file size is. A guest that attaches a 0x1000-byte file and then sends a command whose response sits past the end gets `SIGBUS`.

We compiled the upstream object files into a small program and ran both cases. Unpatched, the program dies with signals 11 and 7. With a patched copy of the file it exits 0 and rejects the bad offset. The effect is a crash of the host process for that one guest, and it needs the unshipped preview. The AMD path has the same code and we did not run it.

### Proxy handle leak and shell variable

`qubes-wl-cross-domain-proxy` runs inside the guest. When one of several steps fails while it imports a host blob, it returns without closing the GEM handle. That is a resource leak inside the guest and nothing more. The login script it installs uses a bash-only variable, so a login shell such as dash gets no Wayland environment. We read both from the source and did not write a test.

## The HVM stubdomain and the R4.4 preview components

The stubdomain package, the QEMU GUI agent inside it and the Linux stubdomain tools are part of every HVM qube in Qubes OS 4.3.2. The virtio-gpu host, the vhost frontend and the Wayland proxy are the R4.4 technical preview and are not shipped. We read all of them in both directions against the threat model. Five bugs came out.

| Where | What goes wrong | Where it applies |
|---|---|---|
| `qubes-virtgpu-host`, the Wayland security proxy | A tiny `wp_viewport` source rounds to zero, so the proxy skips clamping and a committed subsurface can push the frame borders off screen. Window titles pass on without the security-domain prefix. Strings with an embedded NUL pass through. One position calculation overflows. | R4.4 preview only |
| `qubes-virtgpu-host` and `qubes-wl-cross-domain-proxy` | One receive batch can carry more than 28 file descriptors. The count says 30 and the buffer holds 28, so the guest proxy then indexes past its array and panics. A blocking eventfd can stall the host's virtio-gpu thread for that guest. One response is never written, and mappings leak. | R4.4 preview only |
| `qubes-vhost-frontend` | The status register never resets the device, so every queue re-activation leaks a worker thread and two file descriptors in the one dom0 daemon. A guest with fewer than four memory pages makes a size calculation wrap. | R4.4 preview only |
| `qubes-vmm-xen-stubdom-linux` QEMU patch | A patch that keeps released DMA mappings cached also keeps chained buckets that the invalidate request never reaches. The stubdomain can then read from a stale mapping of its own guest's memory. | R4.4 `main` only, not on `release4.3` |
| `qubes-gui-agent-xen-hvm-stubdom` | `send_wmhints()` sends 16 bytes of uninitialized stack memory in every window-hints message. | Shipped, but the receiver is the qube's own GUI daemon in dom0 or the GUI qube |

The vhost frontend deserves one extra note. If the preview ships as designed, a single root daemon in dom0 serves every virtio-gpu guest. A guest that triggers the leak repeatedly would then exhaust that daemon for everyone, so we want it fixed before the preview ships. It cannot do that on 4.3.2, because the daemon isn't there.

The stack leak is the only one in code that Qubes OS 4.3.2 ships. It crosses no boundary, because the receiver is a more privileged domain, and its GUI daemon reads a hint field only when the matching flag is set. The fix is to zero the struct.

On the evidence: the C test programs for the mapcache patch and the stack leak ran under AddressSanitizer and UBSan with `-Wall -Wextra -Werror` and exit 0. The tests for the preview components are Python re-implementations of the Rust logic, plus source checks and real `eventfd` system calls. We did not build the Rust crates. The claim that an embedded NUL makes the host compositor drop the connection was not tried against a compositor and stays unverified.

## Split credentials and converters

The nine repositories are the split GPG services, split SSH, `qubes-gpg-sign`, the U2F and YubiKey tools, the PDF and image converters, and `qubes-video-companion`. We read the return path of each, meaning what the client does with bytes that the less trusted qube sends back. Every isolation problem in this scope was already in our earlier submissions. Four small bugs remain.

| Where | What goes wrong |
|---|---|
| `qubes-app-u2f` | `qctap-proxy` raises an exception on a one-byte reply, on a failed `GetInfo` reply when PIN access is denied, on a missing optional field, and on a reply over 7609 bytes. The request then times out in the browser. |
| `qubes-app-linux-split-gpg2` | `escape_D()` writes lowercase `%0d` and `%0a`, but `unescape_D()` accepts only uppercase hexadecimal, so the round trip fails. A client that sends lowercase escapes is disconnected. |
| `qubes-app-linux-split-gpg` | The allowed `--trust-model` option accepts `tofu`, so a client creates `tofu.db` in the vault. A vault that already uses TOFU can then fail every later encryption for clients that share a colliding address. The default `pgp` model is not affected. |
| `qubes-app-linux-split-ssh` | `split-ssh enroll` copies the key without its `.ssh-add-option` restrictions, creates the key directory with mode 0755, leaves the original key where it was, and fails on a missing argument. It runs in the vault by hand, and keys with restrictions are uncommon at that point. |

Each bug fails closed or hurts only one request. The split SSH item matters most to a user who relies on a confirmation flag, so check your keys after an enroll. The other three need a client that behaves oddly, or a vault that opted in to TOFU.

## Dom0 storage, feature validation and `qubes-fwupd`

The five repositories hold the dom0 admin daemon, its Linux helper scripts, the shared Linux utilities, the firmware update tool and the dom0 update Salt module. Seven bugs came out. Every one is reached only by someone who already holds admin rights over the qube, by an opt-in feature, or by an unusual disk layout.

| Where | What goes wrong | On 4.3.2 |
|---|---|---|
| `qubes-core-admin` extensions | `CustomPersist` and `VMConfig` check feature values after the value is stored, so a rejected value stays in memory, is saved with the next change, and can break the next start. `ServicesExtension` checks first, as it should. | Yes |
| `qubes-core-admin`, disposables | `is_preload_outdated()` ignores `ephemeral-storage` when it is set on the template, so stale preloads aren't replaced. | R4.4 `main` only |
| `qubes-core-admin`, block devices | The ephemeral `private-changes` volume attaches as `xvde`, which the system disk list lacks, so dom0 lists it as a user-attached device. | R4.4 `main` only |
| `qubes-core-admin`, LVM | `import_volume()` takes the fast snapshot path when only the thin pool name matches, even across volume groups, so `lvcreate` fails. A revision guard compares the wrong names and never fires. | Yes |
| `qubes-core-admin`, preload delay | `preload-dispvm-delay` accepts `inf` and `nan`, so one value can stall the disposable preload for good. | Yes |
| `qubes-fwupd` | A refresh check is written backwards and never fires. Non-`EIO` read errors in the update listing are swallowed. The experimental Heads update has no monotonic timestamp check. | Opt-in tool |
| `qubes-core-admin-linux` | `qube_connection.py` leaves a temporary directory in dom0 on every run. The ZFS helper script misses partitions numbered ten and up, and disks set to `volmode=dev` never reach that case. | Yes |

Our second review corrected two of these. For `qubes-fwupd`, the first report said a shallow file compare weakened the PKCS#7 check. It doesn't in practice, because `openssl` writes the verified copy just before the compare and the file times differ, so the content is read. The backwards refresh check is a dead guard and doesn't break refresh. The metadata and firmware paths still verify the signature and the checksum. For `qubes-core-admin-linux`, only the multi-digit partition regex and the temporary directory are real, and the first is a latent edge case.

## Surfaces that came back clean

We read these paths and found nothing new, so we list them here and nobody has to repeat the work. The XSA-553 patch and the EFI packaging change in `qubes-vmm-xen`. The `vchan-socket-proxy`, the stubdomain init scripts and the audio and USB proxy code in the stubdomain tree. The wire parser and endpoint code of the Wayland proxy. The `qubes-gpg-sign` signer and the `qubes-app-yubikey` authentication script. The PDF and image converters and `qubes-video-companion`. The dom0 update Salt module, the shared Linux utilities and the rest of the admin daemon, including its template settings, the callback quoting and the revert-revision check.

Earlier items showed up again during the work and were left alone. The split SSH raw agent socket and the stubdomain `qusb.sh` wildcard are two examples, and each was already recorded.

## What this changes for readers

If you run Qubes OS 4.3.2, update to `qubes-vmm-xen` `v4.19.6-10` when it reaches your repository. That is the only change in this update that you need.

The stack leak in the stubdomain GUI agent and the dom0 feature bugs affect no isolation boundary on a default 4.3.2 system. The R4.4 preview findings concern code that Qubes OS doesn't ship yet.

## Source references

The commits we read, all of them full SHAs:

| Repository | Commit |
|---|---|
| `qubes-vmm-xen` | [`868e9a9b84be`](https://github.com/QubesOS/qubes-vmm-xen/commit/868e9a9b84beef6b2e547512aecaf34ceccbda67) and [`bc267922e79e`](https://github.com/QubesOS/qubes-vmm-xen/commit/bc267922e79e60d5e75827c02862807404a43011) |
| `qubes-virtgpu-host` | [`4a3912078bbf`](https://github.com/QubesOS/qubes-virtgpu-host/commit/4a3912078bbf549167dd008ff45c926da1ebceea), and its virglrenderer bump [`2593da743ab4`](https://github.com/QubesOS/qubes-virtgpu-host/commit/2593da743ab43b99e7d5bd01cf94754570d93c10) |
| `virglrenderer` fork | [`ad9651440f4d`](https://gitlab.freedesktop.org/valpackett/virglrenderer/-/commit/ad9651440f4d6893eb61f25d5325b630be1b4f6c) |
| `qubes-vhost-frontend` | [`66b7e6dffc3a`](https://github.com/QubesOS/qubes-vhost-frontend/commit/66b7e6dffc3abca4d7321334bbc95d9fc26798b5) |
| `qubes-wl-cross-domain-proxy` | [`dc36272ec95e`](https://github.com/QubesOS/qubes-wl-cross-domain-proxy/commit/dc36272ec95ee92f6a483380cef16daffea12805) |
| `qubes-vmm-xen-stubdom-linux` | [`33cfacfd50a1`](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/commit/33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8) |
| `qubes-gui-agent-xen-hvm-stubdom` | [`9c7c0302c40b`](https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/commit/9c7c0302c40b8c1c31accabe66fc40bff443996f) |
| `qubes-app-u2f` | [`c3e581b080c4`](https://github.com/QubesOS/qubes-app-u2f/commit/c3e581b080c4315a3d311bdc4d5ac873cfcfa796) |
| `qubes-app-linux-split-gpg2` | [`c72f19ce425e`](https://github.com/QubesOS/qubes-app-linux-split-gpg2/commit/c72f19ce425e16f5120322422c52ad1568ffcbb2) |
| `qubes-app-linux-split-gpg` | [`7cf73390709f`](https://github.com/QubesOS/qubes-app-linux-split-gpg/commit/7cf73390709f547cfa5065d74b3c7849183d10ae) |
| `qubes-app-linux-split-ssh` | [`b7082e9c22cf`](https://github.com/QubesOS/qubes-app-linux-split-ssh/commit/b7082e9c22cffe763833c6125bdcd1c89332e749) |
| `qubes-core-admin` | [`8e45f31d198d`](https://github.com/QubesOS/qubes-core-admin/commit/8e45f31d198d5e70a991e77ab38395ea60424ada) |
| `qubes-fwupd` | [`6029cc32f93c`](https://github.com/QubesOS/qubes-fwupd/commit/6029cc32f93ce0031c886dd0c4478e65bf4a2e24) |
| `qubes-core-admin-linux` | [`3cddca7df6b8`](https://github.com/QubesOS/qubes-core-admin-linux/commit/3cddca7df6b8223894f446ce1b2b159c8a1eddfd) |

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Upstream delta and XSA-553 track | Gemini 4 Neon |
| Stubdomain and preview components track | Gemini 4 Carbon, after a fallback from Gemini 4 Neon |
| Split credentials and converters track | Gemini 4 Carbon |
| Dom0 storage, features and `qubes-fwupd` track | Gemini 4 Neon, after a fallback from GPT 6.3 Astra |
| Re-run of the five test programs, source re-read on each commit, corrections and this page | Claude Sonnet 5.5 |
| Cross-family review of the report text, before the link and count edits | Gemini 4 Carbon |
| Link and count wording, one pass after that review | Claude Sonnet 5.6 |
| Record check of IDs and commit objects | GPT 6.3 Astra. It stopped incomplete, ran no test and read no source, so we don't count it as verification. |
| Defensive proof bundle links and the paragraph above them | Claude Sonnet 5.5 |
| Cross-family review of those links and that paragraph | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found and tested the 18 items, Claude Sonnet 5.5 re-ran the tests, re-read the source, corrected four items and wrote this page, Gemini 4 Carbon then reviewed the report text, Claude Sonnet 5.6 polished the test link and count wording in one pass after that review, GPT 6.3 Astra's incomplete record check is not counted as verification, and Claude Sonnet 5.5 added the defensive proof bundle links in one pass afterwards, Gemini 4 Carbon then reviewed those links and that paragraph, and no step was checked by hand.
