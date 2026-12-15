# Round 6 (15 December 2026, 15:44 UTC): responses

## What happened in this round

`council.py` started round 6 at 15:44:06 UTC with the smaller input set planned after round 5. Gemini 4 Neon answered after 496 s with 2 blocking and 11 non-blocking points. Gemini 4 Carbon answered after 492 s with no blocking and 7 non-blocking points, verdict "ready after the non-blocking changes". GPT 6.3 Astra stopped after 208 s with only its opening sentence (201 bytes, no sections), so it counts as not done. The two valid critiques come from one family, so the tool marks the round incomplete. Every point is answered below, and round 7 runs on the revised files.

The revisions were written by Claude Opus 5.5, chosen by the writer gate at 14:39 UTC under the rule of 15 December while Claude Fable 5.2 is constrained. `git diff --shortstat` of the page against the base: 1709 insertions and 492 deletions before and after, because every change replaced text within existing lines. The record changed in two sentences.

## Gemini 4 Neon

### Blocking

1. Record, line 3 against line 64. Accepted. The lead said that the first undo of section 4 "gave the test disposable the default net qube instead of its old one". That suggests another net qube. Line 64 says that both the explicit value before and the default after were `sys-firewall`, and that only the marker changed (`-` before, `D` after). The lead now reads: "In the first try, the undo of section 4 reset the net qube of the test disposable to the default instead of setting its explicit value back (both were `sys-firewall` on that system)."
2. The `Models used:` lines name Gemini 4 Carbon. Checked against the round-6 summary, and kept. In this round Gemini 4 Carbon returned a valid critique of both files (state ok, 0 blocking points, "ready after the non-blocking changes"). It also reviewed the plan in round 1. The critic was right that the name went in with the round-5 revision, before Carbon had finished a review of the written files. Round 6 now backs it.

### Non-blocking

1. Section 3, Verify: unfinished restores, and the expected output of the `set-created-guivm` read. Fixed: "a qube with `backup-restore-in-progress`, from a restore that is still running or didn't finish", and "On each qube you cleaned up, `qvm-features <vm> set-created-guivm` should print nothing and exit with status 1, which means that the feature is unset." Source for the exit status: `run.log` lines 191 to 192 and 695 to 696, where `qvm-features test-template anon-timezone` printed nothing and returned `[exit status 1]` for the unset feature.
2. "GUI qube" at three places (W9). Fixed: "interface qube" at all three. The Qubes glossary has "interface qube ... Previously known as: GuiVM, GUI domain" and "GUI domain: Outdated term for interface qube". Line 1828 now reads: "... and the default of its interface qube is `disabled`. The block prints the default of dom0, which is the interface qube of every qube unless you use another one." No "GUI qube" is left on the page.
3. "the lab" as the actor at three places (W10). Fixed: "Live, but we did by hand something an attacker would first have to achieve.", "In our test this showed `0 packets captured`." and the fold summary "How the setting works, and what we did by hand in the tests". The evidence tier keeps its name, "lab-assisted". No "the lab" is left outside the verbatim blocks.
4. Sections 1, 2 and 12 point to 0E for the testing repository. Fixed. All three now point to "Install the official updates first". Sections 2 and 12 say why: it "shows how to name a testing repository in dom0, and links the steps for a template". Section 1 has only the dom0 part, so it keeps "shows the command that names one".
5. Section 18.1, Verify, undated. Fixed: "No package has the fix up to 4.19.6-8, the newest on 15 December 2026. Versions 4.19.6-7 and 4.19.6-8 contain neither XSA-549 nor our patch `0012`."
6. Section 0E, "Only `11327-07` was also run from a guest". Fixed: "Only the check that `11327-07` adds was also tested from a guest, inside a device-model stubdomain."
7. Section 0E, "carries XSA-543 only" and "performs a guest-requested soft reset". Fixed: "The `xen-hypervisor` package 4.19.6-7 of Qubes OS 4.3 adds only XSA-543 to 4.19.6-6." and "an HVM qube kernel crashes the host when it asks the toolstack for a soft reset". The second keeps the toolstack, because advisory 26, line 7, says that `libxl` calls `xc_domain_soft_reset()` on that path.
8. Section 11, the fold sentence of 42 words. Fixed. It is split in two, and `dom0` is plain text there: "The `qubes-gpg-split-dom0` package installs its old rule, `$anyvm $anyvm ask`, only on dom0 releases based on Fedora 32 and older (`rpm_spec/gpg-split-dom0.spec.in`, lines 51 to 54). The dom0 of our Qubes OS 4.3 test system has no `qubes.Gpg` rule at all." The next sentence says "the dom0 package".
9. Section 21.1, Undo, three places in two sentences. Fixed to the structure of 21.2: "Remove the file from where you installed it. If you put it under `/etc/qubes/qubes-firewall.d/` in the template, remove it there. Otherwise remove it from `/rw`, in `sys-dns` or in its disposable template:". The `rc.local` sentence now ends "from your copy, in the same qube". The command block is unchanged.
10. Section 24.6, "behind a Mirage firewall". Accepted. Mirage sends its DNS queries to OpenBSD (first sentence of 24.6, and the layout of 23.3, "Mirage in front of an OpenBSD net qube"), so OpenBSD is the net qube of Mirage, and "behind" pointed the wrong way. The heading is now "24.6 OpenBSD 7.6 as the net qube of a Mirage firewall: DNS answers `REFUSED`", and it keeps the old anchor as `<a id="246-openbsd-76-behind-a-mirage-firewall-dns-answers-refused">`. The contents entry is "OpenBSD 7.6 as the net qube of Mirage". `check.py` finds no unresolved anchor.
11. Record, line 77, the section 3 undo steps. Fixed: "Nor did the run cover the `netvm` step of 24.5, the `unbound.conf` line of 24.6, or setting a removed feature or IP address back in 3."

### Choice

n/a, as the critic said.

## Gemini 4 Carbon

### Blocking

None.

### Non-blocking

1. Section 3, Workaround and Verify. Fixed as Neon 1 above. The Workaround also now says "run only the lines that fit that output". "That output" is the output of the audit and of `qvm-features <vm> set-created-guivm`, which the sentence before tells the reader to keep.
2. Sections 1, 2 and 12, the cross-references. Fixed as Neon 4.
3. Section 9, "In the lab this showed". Fixed as Neon 3.
4. Section 1, the sentence of 37 words. Fixed: "The fix was also queued for Linux stable on that day. Linux 6.18.68, 6.12.122 and 7.3.9 carry it (changelogs of ...)."
5. The round-5 points and the evidence since round 4. The critic found them resolved and matching the sources. No change.
6. The structure of the page. No change was asked.
7. The record, the glossary terms and the disclosure. No change was asked.

### Choice

n/a, as the critic said.

## GPT 6.3 Astra

Its file has only its opening sentence and no sections. A trivial prompt got a normal answer at 14:46 UTC, and it answered round 5 with a larger input, so round 7 runs it again.

## Checks after the revisions

`render_md.py --check`: page 0 errors and the same 8 warnings (heuristic cell and row lengths; at 390 px none of the 10 tables scrolls sideways), record 0 errors and 0 warnings. `style-check --kind issue`: page 0 FAIL and 1 WARN (S6 on the `Models used:` line), record 0 FAIL and 1 WARN (the link path in the lead sentence is read as code). `check.py`: all 85 original command blocks unchanged, 0 old link targets dropped, 0 unresolved anchors. Screenshots looked at: 24.6, the Undo part of 21.1 and the Verify part of section 3 at desktop width, and the lead of the record.
