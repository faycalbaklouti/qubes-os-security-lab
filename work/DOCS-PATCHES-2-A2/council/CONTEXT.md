# Fact sheet for DOCS-PATCHES-2-A2

The drafts are user-facing pages of the public audit tracker faycalbaklouti/qubes-os-security-lab, a security audit of Qubes OS 4.3.2. Each page is the README next to a folder of patch files under `patches/verified/`. They were rewritten for clearer prose and a clearer rendered page on GitHub. They are tracker pages, not pull requests or issues: each page says what its patches fix, where they were sent and their state now, and how to apply and check them.

Facts that must stay:

- every number, version, date, verdict, commit hash, tree hash, command, file name, link target and permalink
- the state of each upstream issue and pull request, with its date
- the limits of each claim: "lab-assisted", "not live", "source-bound", "no security impact demonstrated", "not tested", and which runs were on which revision
- retractions, refutations and corrections, and every "superseded" note
- the review records inside the "Review records" folds, which name the models that reviewed each patch
- the last line of each page, the one-sentence AI disclosure that starts "Written with AI assistance:"

Facts corrected or added in this rewrite, with their sources:

- Upstream states are from `docs/submissions.md` (18 December 2026, 06:02 UTC) and the upstream sections of the advisories (17 and 18 December 2026). For example: qubes-issues#11391 closed by the merge of qubes-builderv2#275 (16 December), this audit's #273 closed; arkenoi/liteqube#20 merged on 14 December; Kicksecure/tor-control-panel#6 and #7 closed by this audit on 16 December; qubes-gui-daemon#193 merged on 17 December and shipped with QSB-132 in 4.3.21 (testing); XSA-549 fixed the IO-APIC crash on 11 December.
- final-completion patch 13: the first report said the Whonix installer searched all of `C:\` for `VBoxManage.exe`; a live Windows 11 test did not confirm that, and issue Whonix-Installer#4 was corrected to cover programs saved in the start folder (proof page `proofs/Whonix__Whonix-Installer__5/README.md`, and `docs/not-sent-accounting-2026-12-12.md`).
- linux-kernel and userspace-c: the bundled issues #11331 and #11330 were narrowed after a maintainer asked for separate issues, so they no longer track every patch named after them (advisory 28 for #11331).
- pass2-unified: advisory 17 found that the two effects the QubesDB `Q1` and `Q2` guards address don't happen in the daemon; the guards remain as clean-ups.
- qubes-gui-daemon 4.3.20 reached the R4.3 stable repositories on 16 December 2026 (`advisories/UPSTREAM-STATUS.md`).
- p3-qemu-902: `SHA256SUMS.txt` now lists 20 files, and all 20 check OK (checked 18 December 2026).
- e3: the `tr -d` example of the qubes-tunnel patch had a raw NUL byte in the base page; it is now written `tr -d '\000'`, as in the patch.

Round 2 reviews the pages after round 1: the round-1 cut texts were taken as the author's text, and a few facts the cuts had removed were put back (for example the main fix in the leads of xen-qemu, qemu-upstream-master, xen-upstream-staging, frontiers and full-tcb, a label before a list in p4, and two test facts in p5). The two-line footer became one disclosure sentence.

Style: no lane names or internal audit IDs in the visible text, plain English first, two-column tables where possible so they fit a phone, long technical notes and review records in folds.
