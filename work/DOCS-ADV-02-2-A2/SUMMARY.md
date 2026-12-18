# DOCS-ADV-02-2-A2: rewrite of advisories 24 to 45 in folder 02

This lane replaces DOCS-ADV-02-2, whose runner host was lost on 15 December. Claude Opus 5.5 (`anthropic/claude-opus-5-5`) wrote all text, because the writer gate fell back from Fable 5.2, whose access is constrained. Every page's Models line says "text by Claude Opus 5.5".

## Deliverables

- `docs.patch`: `git diff` against the base `ad086bfd19df84e7bfc2449f6f7f26a26f632b25` (tracker `main`, committed 18 December 2026 00:13 UTC). It touches 22 files, with 3,091 insertions and 799 deletions (sha256 `2f2418d822b5dbf9`). `git apply --check` passes on a fresh clone at the base, applying the patch reproduces all 22 files byte for byte, and `git diff --check` is clean.
- `BASE.txt` and `FILES.txt` (the 22 files). No file was renamed, moved or deleted.
- `renders/`: for each page, `<n>-before-desktop-light.png`, `<n>-after-desktop-light.png` and `<n>-after-phone-light.png`. Page 25 is 17,161 px tall on a phone and the renderer stops at 16,000 px, so `25-after-phone-light-tile-1.png` to `-5.png` cover the whole page.
- `PLAN.md` and `NOTES.md`: the lane plan and notes.
- Council records in `COUNCIL/`: `DOCS-ADV-02-2-A2` for the plan and `DOCS-ADV-02-2-A2-<n>` for each page, every round with its RESPONSES.md.

## What changed on every page

Each page now opens with a title that says what breaks. A lead of a few sentences follows: what fails, who is affected and what to do. Then come a verdict paragraph, which says why the findings are outside the Qubes threat model and why they are still worth fixing, and a two-column status table with rows such as Severity, Threat model, Shown by, Upstream, Fix and Workaround.

The body uses short sections under headings that say where the reader is. Code locations and long details sit in folds whose summaries say what is inside. Each page ends with the fix and how it was tested, an Upstream table (with its date), the control-flow check with its details folded, Corrections to this page, a Review records fold and the Models line.

Every old heading anchor still resolves through an `<a name>` tag (checked on all 22 pages). Model names now appear only in folds and the Models line. Lane names no longer appear in the visible text; proof file names that contain them stay as link targets.

Upstream states come from docs/submissions.md, GITHUB-SNAPSHOT (17 December), docs/UPSTREAM-STATUS.md, the submission manifest and not-sent accounting, the JUDGE-QUEUE done notes, and one anonymous API call for the closing date of qubes-manager#488.

| Page | New title | Main changes |
|---|---|---|
| 24 | IPv6 firewall rules that drop UDP or TCP let packets with an extension header through | Lead with the four security grounds (the pull request is tagged `[sec:low]`); status table; tag correction recorded. |
| 25 | qvm-template trusts keys of disabled template repositories, plus smaller U2F, qrexec, backup and Whonix fixes | A findings-at-a-glance table, then one section per component (qvm-template keys, U2F proxy, split-gpg2, backup restore, Whonix, qrexec, smaller items); qrexec correction recorded. |
| 26 | Xen's C xenstored uses freed memory after a guest soft reset, a path Qubes OS 4.3.2 blocks | Separates upstream impact (memory corruption in root `xenstored`) from Qubes OS 4.3.2 (blocked in normal use); the two bugs in short sections. |
| 27 | A long `-p` list makes qubes-guid write past a heap buffer and abort (no privilege escalation shown) | Plain lead for the setuid `-p` overflow; two-column fix table; test-record correction recorded; exempt verbatim trace kept. |
| 28 | Eight memory-corruption bugs in the Linux Xen device drivers behind `/dev/xen/*`, reachable only from inside one domain | Eight driver bugs in numbered sections; upstream table; removed the implication that qubes-core-qrexec#256 fixed them. |
| 29 | A compromised GUI qube can overflow buffers in the GUI agent of another qube (opt-in sys-gui only) | Verdict quotes marmarek on the GUI agent trusting the daemon; clipboard and window-flags sections; code details folded. |
| 30 | Memory bugs in the QEMU of HVM stubdomains and its GUI buffer, found in the source and not shown live | Six source findings in numbered sections; a section on why bugs inside the stubdomain still matter. |
| 31 | Crashes, hangs and memory errors in dom0 audio and vchan helpers, Xen backends, qrexec and libxl | Nine bugs in numbered sections with their limits; upstream table from the submission records. |
| 32 | Heads downloads that skipped Tor, PCI devices left in dom0 by a repeated boot option, and input-proxy fixes | Heads Tor leak, Debian patch series and PCI boot option; the upstream row says what #251 covers; manifest linked. |
| 33 | split-ssh lets client qubes misuse the shared agent, plus PDF converter, image converter and Video Companion fixes | split-ssh agent protocol and option-file bug with grounds; package name in the check corrected; two older statements corrected; proof link for the live Video Companion result. |
| 34 | Opt-in onion-grater profiles let a workstation watch other workstations' onion services or switch off their Tor, plus sdwdate and qubes-whonix fixes | onion-grater leak with grounds; the affected check says what each output means; the second refuted claim named. |
| 35 | A rejected notification crashes a qube's notification agent, plus PipeWire domain-ID and rpm-oxide fixes | Notification agent crash first; the per-qube limit of 8 in the proxy fix; rpm-oxide expiry behaviour from the tests. |
| 36 | Qube Settings can re-grant expired full network access, and dom0 dialogs render qube text as rich text | Qube Settings re-grant and rule widening; the workaround looks for `action=accept` with `expire=`; qubes-manager#488 closed. |
| 37 | Xen on R4.3: running out of domain IDs freezes qube shutdown, a stubdomain can write past an interrupt table, and hypervisor and boot fixes | Lock leak and `bind_pt_irq` bounds; the grounds say what was shown (crash of upstream `staging` under QEMU, source-only on Qubes); `xl list` caveat. |
| 38 | QEMU 9.0.2 in R4.3 stubdomains lacks upstream device fixes, and the HVM GUI agent leaks grant pages | QEMU 9.0.2 stubdomain backports; `-full` stubdomain scope from the review; the 20 upstream commits the patches credit. |
| 39 | Linux 6.18: a USB client can make sys-usb use freed memory, a qube can stall its net qube, and more driver and module fixes | usbip and netback grounds; the verdict explains why availability-only bugs don't count; workaround blocks `u2mfn`. |
| 40 | Qubes Windows Tools: URLs and files sent to a Windows qube can start programs, any local user can get SYSTEM, and PV-driver fixes | Windows Tools URL, file and `SYSTEM` bugs with grounds and the live Windows 11 results of the pull requests; `deny` recommended; PV-driver fixes marked as not run in a Windows qube. |
| 41 | Opt-in YubiKey login skips the key when its secret file is empty or malformed, an IPv6 firewall change fails open, and smaller IPC fixes | YubiKey PAM and IPv6 RDNSS; the lead says `pamtester` showed it, not a live lock screen; the key-file check notes `sudo`. |
| 42 | PCI options set to False turn on in dom0, backup restore corrupts device modes, and Salt, Ansible, AEM and builder fixes | PCI `False` options; R4.3 current-testing status from #11357's labels; the Salt, Ansible and AEM table became prose (its cells held `|| exit 1`); reattach workaround. |
| 43 | Qube popups can show above the lock screen, plus window-manager, GUI and markup fixes in dom0 | Lock-screen popups from qubes-gui-daemon#201's live test lead the page; window-manager, GUI-agent and markup fixes follow. |
| 44 | Whonix-Workstation lets IPv6 UDP and ICMPv6 out, tirdad breaks SYN cookies, and replace-ips follows a user's symlinks as root | Workstation IPv6 firewall, tirdad and replace-ips with the live results of #22 and #11; the check names the faulty rule. |
| 45 | A compromised HVM qube can crash the whole computer through Xen's emulated IO-APIC, plus 18 more Xen 4.19 hardening fixes | IO-APIC crash; XSA-549 status corrected; `0019` added; the table of the other fixes became four prose sections. |

## Departures from the brief

Pages 24, 33, 34, 37, 39 and 40 hold findings that this audit reports or tracks upstream as security issues: `[sec:low]` on page 24, `[sec:mid]` on pages 33, 34 and 40, the report to the Xen security team on page 37, and the usbip and netback findings on page 39. Their first lines give the four grounds (attacker, boundary, precondition, what was shown) and say why the page sits in folder 02, instead of calling those findings "not security vulnerabilities". The other findings on those pages, and all findings on the other pages, are described as not shown to be security vulnerabilities under the Qubes threat model.

On page 33 one command block was changed on purpose, to fix the package name (below). Every other verbatim block is unchanged, byte for byte (checked per page). Pages 29 and 31 each gained one block.

## Facts corrected, with sources

| Page | Correction | Source |
|---|---|---|
| 24 | The pull request's tag was given as `[bug:low]`; it is `[sec:low]` since 16 December 2026. | docs/submissions.md (qubes-core-agent-linux#714, tag `sec:low`) |
| 25 | A long qrexec argument makes the caller's own daemon exit and the call is refused, not the target's daemon and agent until reboot; a long command line from dom0 makes a target's daemon exit. | proofs/QubesOS__qubes-core-qrexec__261-v3/README.md (live run of 16 December 2026) |
| 27 | The page reported no full daemon or RPM rebuild and no live run of the setuid binary; the bare-metal runs of 12 and 16 December 2026 did both. | proofs/QubesOS__qubes-gui-daemon__191/README.md and proofs/QubesOS__qubes-gui-daemon__191-revision/README.md |
| 28 | Removed the implication that qubes-core-qrexec#256 fixed the kernel bugs. | docs/submissions.md: #256 is "daemon: free slots for killed policy handlers and log unmatched idents" |
| 32 | The page listed #251 next to the full patch; it now says #251 covers only the repeated `rd.qubes.hide_pci` option and the patch here does more. | diff of qubes-core-admin-linux#251 in GITHUB-SNAPSHOT |
| 33 | The installation check queried `qubes-app-linux-split-ssh` (the repository name); the package is `qubes-split-ssh`. This is the only verbatim block changed. | openQA package list (proofs/QubesOS__openqa-tests-qubesos__package-versions-check/inputs/job209510-sut_packages.txt:5128), proofs/QubesOS__qubes-ansible__unique-mgmt-dispvm/logs/baremetal-session.log:18, `debian/qubes-split-ssh.install` in the patch |
| 33 | The workaround said `./` helps with names that contain `:`; it helps only with a leading `-` or `+`. | the old page's own description: the converter splits the name on `:` unconditionally |
| 33 | The old page said the live `qubesd` impact of Video Companion was not tested; the live runs showed `qvm-device webcam list` exit 1. | proofs/QubesOS__qubes-video-companion__49 (trace-1-before.txt of 12 December, t49.log of 16 December) and qubes-issues#11381 |
| 36 | The workaround said `expire=` should appear only for requested temporary full access; temporary `drop` rules carry `expire=` too, so it now looks for `action=accept` with `expire=`. | the old page's own description of temporary `drop` (`expire=`) rules |
| 37 | The IO-APIC crash was called a NULL-pointer data read; the disassembly part of the same page calls it a 32-bit data access in `vioapic_write` and `vioapic_read`. Pages 37 and 45 now say data access. | the old page's own disassembly section |
| 38 | The page listed 13 upstream commits as credited; the patches name 20 (the 19 on the page and `c257745248`). | the patches in patches/verified/saturation/s2-qemu-stubdom/ |
| 40 | The page said no live Windows qube was tested; the pull requests report live tests in a Windows 11 qube on Qubes OS 4.3.2 (not the PV drivers). | bodies of core-agent-windows#19, #20 and #21, windows-utils#11, gui-agent-windows#15 and #16 (GITHUB-SNAPSHOT) |
| 42 | The PCI fix was described as merged on `main` only, with Qubes 4.3 still affected; #11357 carries `r4.3-host-cur-test`, so the fix is in R4.3 current-testing. | labels of qubes-issues#11357 in docs/submissions.md |
| 43 | The lock-screen bug was called a popup flicker of at most 2 ms; qube popups show above the xfce4-screensaver lock screen (143 of 5,270 frames on `main`), and the list fix alone left them above in 6,486 of 15,001 samples. | qubes-gui-daemon#201 body and proofs/QubesOS__qubes-gui-daemon__201-rebase/README.md |
| 45 | The page said to look for an `xen-hypervisor` newer than 4.19.6-7; Qubes' 4.19.6-8 and 4.19.6-9 of 15 December 2026 patch only XSA-537, XSA-538 and XSA-552, not XSA-549. | Advisory 82 and proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/fix-state-check.log |
| 45 | `0012` was described as unfixed in upstream `staging`; XSA-549 fixed it on 11 December 2026 (`staging` `0822fd6794`). | verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md |
| 45 | The review's bunzip2 follow-up `F1` was described as open; patch `0019`, added to the series later, fixes it. | patches/verified/post-saturation/p1-xen-419/README.md |

Other updates bring the upstream tables to 17 December 2026. On page 33, qubes-app-linux-pdf-converter#67 was merged on 16 December and closed #11393. On page 36, qubes-manager#488 (the fix for Advisory 83) was closed on 15 December, and #11395 is open with `P: minor` and no pull request. Pages 37, 38 and 39 record no reply from the Xen security team or xen-devel to the interrupt, `xen-usb` and netback reports. Page 39 records that Greg Kroah-Hartman refused the usbip series on 12 and 13 December. On page 40, omeg approved core-agent-windows#20 and gui-agent-windows#15 and #16 on 10 December and made a proposal for #21 on 14 December, and Tu Dinh answered about `xenvif` on win-pv-devel on 16 December. On page 42, the AEM label check went upstream with Advisory 61. On page 44, the live results come from the bodies of whonix-firewall#22 and qubes-whonix#11.

## What I couldn't verify (follow-ups)

The council readers raised these questions. The records don't answer them, so the pages make no claim either way.

- Page 25: whether the template fix keeps legitimate repository overrides and stops the GUI switching between enabled repositories; the shared stable and testing signing key; how the U2F patch treats `SET_PIN` and `CHANGE_PIN`.
- Page 26: whether this repository's `xenstored` patch equals the two mailed fixes.
- Page 29: whether the patch validates the window ID; which clipboard cases ran in a live qube.
- Page 30: a per-finding map of patches and tests.
- Page 31: whether the pciback patch fixes the deadlock, the possible use-after-free or both; how the clipboard patches relate to upstream `v4.3.20`, which the page says was not re-tested.
- Page 32: the first stable package with the Heads fix; whether the PCI patch reports failed bindings; a fixed Debian 14 package.
- Page 33: whether the revised option-file fix was shown live for all three limits; whether an `ask` rule prompts per signature or per connection; which released packages carry the merged PDF fix.
- Page 34: tests with Bisq and the other applications themselves.
- Page 35: a live run of the final notification series; a test singled out for the expiry fix.
- Page 36: whether a grant can be shortened and keeps its expiry across saves; whether ordinary rules stay editable beyond the 73 offscreen tests; a test of the two `/1` rules of the workaround.
- Page 37: stopping, pausing and unpausing qubes after ID exhaustion with the fix; ordinary PCI passthrough with the new checks.
- Page 38: a boot of the patched stubdomain in dom0; per-fix live results, the GUI grant leak included.
- Page 41: how the 22 patch files map to the 21 reviewed bundles; an IPv6 run on Qubes itself.
- Page 42: the output of `qvm-pci list` for affected assignments; the package version carrying the PCI fix; what the `qubes-fwupd` patch fixes.
- Page 44: SYN cookies on kernels other than `6.18.65`; whether the key-permission fixes change existing keys.
- Page 45: whether Qubes shipped XSA-549 after the check of 16 December 2026; a nested run with XSA-549 itself.

## Checks on the final pages

| Page | style-check FAIL | WARN | render `--check` | Tables wider than a phone | Verbatim blocks | Old anchors |
|---|---|---|---|---|---|---|
| 24 | 0 | 12 | 0 errors, 0 warnings | none | kept | all resolve |
| 25 | 0 | 30 | 0 errors, 0 warnings | none | kept | all resolve |
| 26 | 0 | 12 | 0 errors, 0 warnings | none | kept | all resolve |
| 27 | 3 (exempt, see below) | 15 | 0 errors, 0 warnings | none | kept | all resolve |
| 28 | 0 | 7 | 0 errors, 0 warnings | none | kept | all resolve |
| 29 | 0 | 3 | 0 errors, 0 warnings | none | kept | all resolve |
| 30 | 0 | 15 | 0 errors, 0 warnings | none | kept | all resolve |
| 31 | 0 | 6 | 0 errors, 0 warnings | none | kept | all resolve |
| 32 | 0 | 17 | 0 errors, 0 warnings | none | kept | all resolve |
| 33 | 0 | 18 | 0 errors, 0 warnings | none | 1 changed on purpose | all resolve |
| 34 | 0 | 20 | 0 errors, 0 warnings | none | kept | all resolve |
| 35 | 0 | 10 | 0 errors, 0 warnings | none | kept | all resolve |
| 36 | 0 | 18 | 0 errors, 0 warnings | none | kept | all resolve |
| 37 | 0 | 39 | 0 errors, 0 warnings | none | kept | all resolve |
| 38 | 0 | 36 | 0 errors, 0 warnings | none | kept | all resolve |
| 39 | 0 | 30 | 0 errors, 0 warnings | none | kept | all resolve |
| 40 | 0 | 38 | 0 errors, 0 warnings | none | kept | all resolve |
| 41 | 0 | 29 | 0 errors, 0 warnings | none | kept | all resolve |
| 42 | 0 | 24 | 0 errors, 0 warnings | none | kept | all resolve |
| 43 | 0 | 16 | 0 errors, 0 warnings | none | kept | all resolve |
| 44 | 0 | 17 | 0 errors, 0 warnings | none | kept | all resolve |
| 45 | 0 | 40 | 0 errors, 0 warnings | none | kept | all resolve |

style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Page 27's three FAILs are "audit ID 'M2-01'" at lines 77, 81 and 82, all inside a verbatim trace block, which is exempt and unchanged.

The 452 WARNs, by kind:

| Rule | Count | Answer |
|---|---|---|
| W11 identifier density | 332 | Nearly all are in the technical sections (cause, code locations, fix, tests, upstream), where functions, commands, versions, hashes and file paths are facts a reader must find or type. The leads and verdicts name the behaviour in words. |
| S11 parentheticals | 61 | Mostly link references such as `([proof][...])` and short version or option notes next to the term they qualify; each carries a source or a needed detail. |
| S6 long sentences | 53 | Sentences that list the exact items of one finding (error codes, versions, commits). Splitting them would separate a claim from its limit; the council readers raised no open point on them. |
| W12 possessive chains | 6 | Two possessives in one sentence, such as "Xen's or dom0's instruction pointer" or "Qubes 4.3's default"; the `of` forms read worse. The two clear cases ("genuine", a W5 word, on page 35 and "#11357's" on page 42) were fixed. |

The renderer's `--check` measures tables at desktop width only. So I ran the same probe at 390 px on the final page HTML: no table on any page is wider than the phone view (1 to 4 tables per page). I looked at the first phone screens of all 22 final pages on one contact sheet, and at the end of page 33 on desktop. Earlier in the lane I looked at the first desktop and phone screens of all pages and one dark-mode page.

## Council

The plan (`PLAN.md`) went through three rounds of the item `DOCS-ADV-02-2-A2` with GPT 6.3 Astra as critic; round 3 ended `clean (1 valid critiques, 0 blocking points)`. Each page then had its own prose council, `DOCS-ADV-02-2-A2-<n>`, with the old page as context. Every page's last round ended `clean (0 open reader points)`, and RESPONSES.md answers every cut and reader point of every round.

| Page | Rounds | Critics |
|---|---|---|
| 24 | 3 | GPT 6.3 Astra |
| 25 | 3 | GPT 6.3 Astra |
| 26 | 3 | GPT 6.3 Astra |
| 27 | 3 | GPT 6.3 Astra |
| 28 | 2 | GPT 6.3 Astra and Gemini 4 Neon |
| 29 | 1 | GPT 6.3 Astra |
| 30 | 1 | GPT 6.3 Astra |
| 31 | 3 | GPT 6.3 Astra |
| 32 | 3 | GPT 6.3 Astra |
| 33 | 3 | GPT 6.3 Astra |
| 34 | 1 | GPT 6.3 Astra |
| 35 | 3 | GPT 6.3 Astra |
| 36 | 2 | GPT 6.3 Astra |
| 37 | 3 | GPT 6.3 Astra |
| 38 | 3 | GPT 6.3 Astra |
| 39 | 3 | GPT 6.3 Astra |
| 40 | 3 | GPT 6.3 Astra |
| 41 | 3 | GPT 6.3 Astra |
| 42 | 3 | GPT 6.3 Astra |
| 43 | 3 | GPT 6.3 Astra |
| 44 | 3 | GPT 6.3 Astra |
| 45 | 3 | GPT 6.3 Astra |

After a page's last round, these changes went in. None adds a claim:

- Tables that scrolled sideways on a phone were narrowed on pages 27, 28, 36, 37, 38, 39 and 40, with long code spans moved into the text below. Page 42's table became prose.
- Dated correction notes for changes already made (pages 33, 38 and 45), and "data access" for "data read" (pages 37 and 45).
- Trailing spaces stripped outside code blocks (19 pages); the originals had no hard line breaks, and no original line was touched.
- Two wording fixes for style-check warnings (pages 35 and 42) and a proof link for the live Video Companion result (page 33).

## Which model did what

| Step | Model |
|---|---|
| Reading the sources, rewriting all 22 pages, applying the cuts, RESPONSES.md, renders and checks | Claude Opus 5.5 (this lane) |
| Plan council critic | GPT 6.3 Astra |
| Prose council critics (cut pass and reader test) | GPT 6.3 Astra on every page; Gemini 4 Neon on page 28 as well |

Each page's Models line names the models of the finding, verification, reviews and patches from the review records ("a model the records don't name" where they don't), then "text by Claude Opus 5.5, text review by" the page's critics. No Gemini or GPT model wrote any page text.

Model names appear in this file because the lane report must list them. style-check flags them, so this file is not meant for publishing.

skills loaded: clear-human-communication qubes-description-quality 2026-12-18T04:05:08Z (reloaded after the context compaction, before this file; the first load is in NOTES.md)
