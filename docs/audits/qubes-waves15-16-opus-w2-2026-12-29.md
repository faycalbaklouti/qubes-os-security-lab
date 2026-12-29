# Audit update 29 December 2026: Waves 15 and 16, and a second look at our 48 newest issues

We finished reading every Qubes OS 4.3 repository, then re-checked our 48 newest issues.

Waves 15 and 16 covered all 111 repositories listed in `qubes-os-r4.3.yml`. The re-check covered issues `#11448` through `#11524` on `qubes-issues`, plus one on the Mirage firewall. It asked two questions: is the bug real, and is the security impact shown under the Qubes threat model?

We confirmed 7 issues as written and regraded or rewrote 19 in place. Two stay open with their fix moved to draft. We closed 20 as `not_planned`, together with 12 paired pull requests. Closed items keep their `[kind:priority]` title tag. [submissions.md](../submissions.md) lists everything that is open or closed.

## Coverage

| Check | Result |
|---|---|
| Repositories in `qubes-os-r4.3.yml` read in full | 111 of 111 |
| Issues and mirage issue re-checked by the second pass | 48 |
| Upstream mails sent without embargo | 3 |

Three findings belong to projects outside Qubes, so we mailed them to the owners instead of keeping them on the Qubes tracker. Each mail has its own proof folder with the harness, the logs and the patch.

| Mailed to | Subject | Proof folder |
|---|---|---|
| `xorg-security@lists.x.org` | `xf86-input-libinput` and the X server: a forwarded keyboard can send an out-of-range button number | [proofs/w15-3-01-input-proxy-libinput-xorg](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/e8e26c27ddee/proofs/w15-3-01-input-proxy-libinput-xorg) |
| `security@xenproject.org` | `libxl` `gfx_passthru` gives a qube Xen permission for the host's legacy VGA ranges when it owns a discrete Intel GPU | [proofs/w15-4-02-igd-passthru-vga-leak](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/bd367e6e53b8/proofs/w15-4-02-igd-passthru-vga-leak) |
| `devel@lists.libvirt.org` | `libxl` driver: a failed detach of a borrowed device frees a hostdev that is still in the domain definition | [proofs/w16-1-01-libvirt-libxl-detach-uaf](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/37cfc31cf6e0/proofs/w16-1-01-libvirt-libxl-detach-uaf) |

The message IDs of the three mails are in [submissions.md](../submissions.md).

The `app-dispvm` finding (`qubes-issues#11521`) also has its own proof folder: [proofs/w15-1-startapp-app-dispvm](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ed3dbe44adb3/proofs/w15-1-startapp-app-dispvm). It shows that the opt-in setting silently does nothing for long desktop IDs and for D-Bus activated apps. The fix is `qubes-core-agent-linux#725`.

## How the second pass worked

A single reviewer model re-read each issue, in eight batches of four to ten items. It checked the cited source lines against the pinned commits. It checked whether the bug is real and whether the impact reaches a Qubes security boundary. It also checked that the test matches what the text claims, that the title tag and the `P:` label agree, and that a busy maintainer can review the issue in a minute. We then applied the results on GitHub.

On `qubes-issues`, a security ticket stays open only when the impact is verified, not when it is merely plausible. Seven Xen items were real code bugs that still failed that test. Their only demonstrated effect needed a debug build, an injected delay, or a victim that does nothing with the data.

| Outcome | Issues |
|---|---:|
| Confirmed as written | 7 |
| Regraded or rewritten in place, still open | 19 |
| Still open unchanged, fix moved to draft | 2 |
| Closed as `not_planned`, with 12 paired pull requests | 20 |
| Total | 48 |

## Confirmed as written

These need no change. Each one is real, graded fairly and easy to verify.

| Issue | Tag | What it shows |
|---|---|---|
| `qubes-issues#11508` | `sec:high` | `qubes-guid` sends the held-key state to an unfocused qube, so a compromised qube can see which keys the user types elsewhere. Live on 4.3.2, with the patched dom0 binary removing the leak. Fix: `qubes-gui-daemon#209`. |
| `qubes-issues#11448` | `sec:mid` | Xen drops the BHI mitigation on the boot CPU because of an initialization order bug. Confirmed again in current Xen staging. |
| `qubes-issues#11512` | `sec:low` | A failed QMP connection during PCI hot-attach can make `libxl` use freed memory. |
| `qubes-issues#11521` | `sec:low` | The opt-in `app-dispvm` control fails silently. Fix: `qubes-core-agent-linux#725`. |
| `qubes-issues#11467` | `sec:low` | A qube keeps its old net qube after unpausing when its `qrexec-agent` is stopped. Proven live. Fix: `qubes-core-admin#1060`. |
| `qubes-issues#11500` | `sec:low` | A qrexec rule that denies a disposable template by UUID never matches a bare `@dispvm` call. Fix: `qubes-core-qrexec#275`. |
| `qubes-issues#11449` | `sec:low` | Xen leaves TSX on for some TAA-affected hosts because of the Qubes default `spec-ctrl` setting. |

## Regraded or rewritten in place

Nineteen issues stay open. Most had a title tag one step too high for what was shown, or a summary that promised more than the evidence. The text of each was shortened, and the preconditions were stated plainly.

| Issue | Tag now | Change |
|---|---|---|
| `qubes-issues#11515` | `sec:mid` (was `sec:high`) | Disassembly of the shipped drivers added, see the next section. Also cut to the one action Qubes needs, a submodule bump. |
| `qubes-issues#11516` | `sec:mid` | Same class for the net qube side. The pinned `xenbus` reports a failed revoke as success, so shipped builds are exposed. |
| `qubes-issues#11511` | `sec:mid` | `qubes-builderv2` runs commands from a Debian `.changes` file when it signs. Trimmed. Fix: `qubes-builderv2#284`. |
| `qubes-issues#11514` | `sec:mid` | Default installer entry boots a stray disk with the ISO's label. Now judged together with the closed `#11517`. Its fix `qubes-anaconda#44` moved to draft. |
| `qubes-issues#11483` | `sec:low` (was `sec:mid`) | Only backup files that dom0 reads directly are affected, because restores from a backup qube go through `qfile-dom0-unpacker`, which rejects these symlinks. Fix: `qubes-core-admin-client#575`. |
| `qubes-issues#11492` | `sec:low` (was `sec:mid`) | The `net.fake-*` checks listen for event names that are never fired and have never run since 2021. Needs a non-default management qube. Fix: `qubes-core-admin#1070`. |
| `qubes-issues#11494` | `sec:low` (was `sec:mid`) | Stale qrexec clipboard copy. Narrow population (qubes using the qrexec clipboard path). Fix: draft `qubes-gui-daemon#208`. |
| `qubes-issues#11506` | `sec:low` (was `sec:mid`) | Alt+Tab use-after-free in `xfwm4`. Needs the user inside Alt+Tab at the right moment. Fix: `qubes-desktop-linux-xfce4-xfwm4#28`. |
| `qubes-issues#11507` | `sec:low` (was `sec:mid`) | Webcam stays attached after the user detaches it. Fix: `qubes-video-companion#53`. |
| `qubes-issues#11519` | `sec:low` (was `sec:mid`) | The screen locker briefly loses its grabs on monitor hotplug. Fix: `qubes-xfce4-screensaver#1`. |
| `qubes-issues#11520` | `sec:low` (was `sec:mid`) | `pvgrub2` boots from a device assigned from another qube. Needs the optional package and a non-default assignment. Fix: `qubes-linux-pvgrub2#19`. |
| `mirage/qubes-mirage-firewall#247` | `sec:low` (was `sec:mid`) | A drop-all qube can send ICMP errors to another qube's flow. Needs a guessed flow and a 1-in-64,510 port guess. |
| `qubes-issues#11504` | `sec:low` | Stubdomain calls skip qrexec deny rules written by name or tag. Fix: `qubes-core-qrexec#276`. |
| `qubes-issues#11493` | `sec:low` | Calls from a RemoteVM to dom0 arrive attributed to its relay qube. Fix: `qubes-core-qrexec#273`. |
| `qubes-issues#11491` | `sec:low` | A qube allowed to fetch an image can make the target overwrite files. The fix `qubes-core-agent-linux#724` now passes lint at 10.00 of 10. |
| `qubes-issues#11513` | `sec:low` | A failed PCI hot-attach leaves the stubdomain with access to the device. Open until the cross-qube step is shown live. |
| `qubes-issues#11466` | `sec:low` | Retitled to say a frontend can reach a later USB device "without a new attach", and the text now says the backend in the test was a stub. |
| `qubes-issues#11455` | `sec:low` | Lead now names the real precondition: a compromised stubdomain plus a live detach and reassignment. Related to `#11513`, not a duplicate. |
| `qubes-issues#11454` | `sec:low` | Names the idle paths that trigger the bug, notes that it also clears the BHI control, and links `#11448`. |

## Still open, fix moved to draft

Two issues stay open with their titles unchanged. `qubes-issues#11503` (`sec:high`) is a qube window that covers the work area with no title bar. `qubes-issues#11505` (`sec:mid`) is a window closed while unresponsive that can make dom0's window manager reuse freed memory.

Their pull requests are drafts now. `qubes-desktop-linux-xfce4-xfwm4#26` still lets a window mapped with a large minimum size cover a second monitor. A better version exists but has not been tested live. Pull request `#27` carries the right code, but nobody has run the qube-driven trigger on a live system, so `#11505` may drop to `sec:low`.

`qubes-anaconda#44`, the fix for `#11514`, is a draft for a related reason. It moves the media check, but a volume with a self-implanted checksum still passes it.

## Closed as not planned

Twenty issues and twelve pull requests were closed as `not_planned`. In every case the code behavior is real, or at least plausible, but the security impact either was not shown or sits outside the Qubes threat model. The title tags are kept. Where the work belongs to another project, we sent it there.

| Issue | Closed pull requests | Why |
|---|---|---|
| `qubes-issues#11450` | none | The lock-discipline gap exists, but the only failure shown was an assertion we added ourselves. No memory-safety effect. |
| `qubes-issues#11451` | none | A real `libxl` bug on Xen 4.20 and newer, already sent to xen-devel. Qubes never reaches the media-change call. |
| `qubes-issues#11452` | none | Enabling `CONFIG_XENOPROF` allows a host crash from an already-compromised PV stubdomain. That is availability, which the threat model excludes. |
| `qubes-issues#11453` | none | A theoretical TLB-flush inconsistency. The headline count was inflated and current Xen staging removed the debug wrap used to show it. |
| `qubes-issues#11456` | none | A stale debug status register, but the sender sets the bits on purpose, so it is a covert channel between colluding domains. |
| `qubes-issues#11457` | none | `libxl` closes file descriptor 0 after a failed soft reset. The security effect appeared only in a harness. |
| `qubes-issues#11458` | none | The idle-tracking race exists in source, but the use-after-free needed a 5 ms delay injected in a modified build. Without it there were no stale reads in 11.3 million calls. |
| `qubes-issues#11462` | none | The forged ICMP error needs a flow guessed in advance, and internet hosts can already send such errors. It was graded `sec:mid` and was a covert-channel class issue. |
| `qubes-issues#11468` | none | A real race in unreleased `qfile-unpacker` code. The effect shown was a rename done by our own test helper, and the kernel mount check likely still blocks the earlier QSB escape. |
| `qubes-issues#11484` | `qubes-gui-daemon#206` | Only unreleased R4.4 is affected, and the user must press a rare dom0 copy button and then paste. The attacker cannot trigger it. |
| `qubes-issues#11487` | `qubes-core-qrexec#271` | The relay-policy fallback runs only while the policy daemon is unreachable, which the attacker cannot cause. The full call was never run. |
| `qubes-issues#11488` | `qubes-core-qubesdb#90` | The buffer growth is real, but it needs about 4 GiB of dom0 memory, above the default cap. That makes it a memory-pressure crash, not a breach. |
| `qubes-issues#11490` | `qubes-gui-daemon#207` | Needs a compromised audio qube plus a colluding client and a rare live audio qube switch. |
| `qubes-issues#11509` | `qubes-core-admin#1072`, `qubes-core-admin-client#579` | A parser bug that shows a mislabeled device in a list. No policy bypass and no code execution. |
| `qubes-issues#11510` | `qubes-builderv2-github#36` | Release-tracking glue on the build server. The attacker cannot get code built or signed. |
| `qubes-issues#11517` | `qubes-lorax-templates#24` | An install-time attack that needs attacker-controlled labeled storage, and a weaker position than replacing the installer. Never shown booting Xen. |
| `qubes-issues#11518` | none | A malicious monitor can overflow `Xorg` through EDID ranges. That is an X.Org bug with no Qubes-specific code, so X.Org owns the fix. |
| `qubes-issues#11522` | `qubes-app-linux-input-proxy#45` | The out-of-range button number needs a sys-usb that dom0 already trusts as its keyboard. Sent to X.Org instead. |
| `qubes-issues#11523` | `qubes-vmm-xen#233`, `qubes-vmm-xen-stubdom-linux#79` | Rests on a unit test with a mocked library and code reading, and we don't know whether the extra grants do anything. Sent to the Xen security team instead. |
| `qubes-issues#11524` | `qubes-core-libvirt#58` | A real memory bug in `libvirt`, but no supported Qubes action reaches it, because `qvm-pci detach` fails earlier in `qubesd`. Sent to the libvirt list instead. |

## Shipped Windows driver confirmation for `qubes-issues#11515`

The first version of `#11515` rested on a harness built from source. The review asked for the missing step: does the driver Qubes actually ships contain the grant revoke? We extracted `xeniface.sys` from Qubes Windows Tools 4.2.2 and 4.3.0 and disassembled `GnttabStopSharing()`. That function frees its pool memory under the tag `XIfc` (`0x58496663`).

| Qubes Windows Tools | `xeniface.sys` SHA-256 |
|---|---|
| 4.2.2 | `a5f666e3c7b4a2b617c59efbad49a8227af360eef1feb96ec658de3aad3995a8` |
| 4.3.0 | `77932d833a255bcec17f68182ab1bdf493d21e521fa30adaaffafb4ff363df85` |

In both builds the function clears the grants array, frees it with `XIfc`, then unmaps and frees the MDL and the pages. There is no call to `RevokeForeignAccess` before the memory goes back. The source explains why: at the pinned commit the only revoke call sits inside an `ASSERT`, and a release build compiles that away. Upstream fixed it in `a8e3f73`, and the pinned `xeniface` is older than that commit.

So the premise that was unchecked in the first version holds for both shipped releases. Nothing was run inside a Windows qube, so the issue stays at `sec:mid` (the Windows tools are opt-in and the attacker must be a qrexec peer), down from `sec:high`. The one action for Qubes is to bump the `xeniface` submodule past `a8e3f73`. The disassembly listing is folded into the issue body.

## What this changes for readers

If you run a Windows qube with Qubes Windows Tools, `#11515` and `#11516` are the two to watch. If you use the default `app-dispvm` setting for files, `#11521` shows when it silently does not apply. Nothing in the closed group needs a workaround from users, because none of it was shown to cross a Qubes security boundary.

Written with AI assistance: Claude Opus 5.5 (direct Anthropic) re-checked the 48 issues, Claude Sonnet 5.5 and Claude Sonnet 5.6 revised the issue texts and wrote this page, the earlier findings and patches came from Gemini 4 Neon, Gemini 4 Carbon, GPT 6.3 Astra and Claude, and no step was checked by hand.
