# Round 7 (15 December 2026, 16:25 UTC): responses

## What happened in this round

`council.py` ran GPT 6.3 Astra (365 s, 5 blocking and 12 non-blocking points), Gemini 4 Neon (562 s, no blocking and 3 non-blocking points, "ready after the non-blocking changes") and Gemini 4 Carbon (661 s, no blocking and 6 non-blocking points, "ready"). The round is blocking, with 5 points. All five concern text that the rewrite took over from the old page or from the advisories, and each was checked against its source before it was changed. Every point is answered below.

The revisions were written by Claude Opus 5.5, chosen by the writer gate at 14:39 UTC under the rule of 15 December while Claude Fable 5.2 is constrained. `git diff --shortstat` of the page against the base: 1709 insertions and 492 deletions before and after, because every change replaced text within existing lines. No command block changed: `check.py` still finds all 85 original blocks unchanged. `sources-round-7.md` quotes the sources named below.

## GPT 6.3 Astra

### Blocking

1. XSA-548, the condition. Accepted. The advisory says: "Only HVM and PVH guests can leverage the vulnerability, and only when the toolstack performs a soft reset at the request of the guest." The row now reads: "Xen soft reset: an HVM qube kernel can crash the host if the toolstack carries out a soft reset that the qube asks for." The rest of the row stays: advisory 26, line 7, says by source reading that `libxl` calls `xc_domain_soft_reset()` on that path in Qubes OS, so the `libxl` patches of Qubes OS do not block it.
2. Section 3, Verify, an intentional `set-created-guivm`. Accepted: "On each qube where you removed `set-created-guivm`, `qvm-features <vm> set-created-guivm` should print nothing and exit with status 1. A value that you kept on purpose stays." With Carbon's point 1, Am I affected? now says that check 2 doesn't read `set-created-guivm` and that the reader should also run `qvm-features <vm> set-created-guivm` on each restored qube. The Workaround now starts with "each qube that the audit printed, and each restored qube with a `set-created-guivm` value".
3. Section 3, check 4 also matches the fixed handler. Accepted, and the source shows that it was worse than a theoretical match. In `qubes-core-admin` branch `release4.3` (`d092db8b`, 12 December), `qubes/vm/mix/net.py` line 690 registers the validator as `feature-pre-set:net.fake-ip`. `qubes/features.py` fires `"domain-feature-pre-set:" + key` (lines 71 and 79), so that handler never runs (advisory 02, line 42). The fixed code in our branch (`2f4ebb5d`) keeps that line and adds a validating handler for `domain-feature-pre-set:net.fake-ip`. So on a fixed system the `grep` prints both lines, and the old text would have called it affected. The text now reads: "Check 4 prints the handler lines of the feature `net.fake-ip`. If none of them has the `domain-` prefix, as in `domain-feature-pre-set:net.fake-ip`, dom0 doesn't validate that feature as an IPv4 address."
4. Section 1, `CONFIG_DEBUG_KOBJECT` as a condition. Accepted. QSB-129, "Affected systems": "All supported Qubes OS releases are affected." Advisory 01, lines 35 and 53, names `# CONFIG_DEBUG_KOBJECT is not set` as the setting of the dom0 kernels of Qubes OS and of the tested kernel. Neither source shows that another value prevents the bug. The text now reads: "You are affected if the running kernel is older than 7.3.7-2, 6.18.66-2 or 6.12.120-2 in its series, for example 6.18.64 or 6.18.66-1, and the module `xen_blkback` is loaded. QSB-129 says that all supported Qubes OS releases are affected. The last command shows the setting of the tested kernel, `# CONFIG_DEBUG_KOBJECT is not set`. No kernel with another value was tested, so another value doesn't rule out the bug."
5. Section 11, "you are not exposed". Accepted. The two commands find only rules that start with `qubes.Gpg`. A rule for the service `*` or an `!include-service` line also counts in qrexec policy. The text now reads: "No output from either command means that no rule names `qubes.Gpg` directly. But a rule for the service `*` can still allow it, and so can an `!include-service` line. If you or a guide added such lines, read them too before you rule out access."

### Non-blocking

1. The round-5 points. No change was asked.
2. 0A, which `kernelopts` a named disposable uses. Accepted. The source (`_default_kernelopts` in `qubes/vm/qubesvm.py`) says: "For qubes without PCI devices, kernelopts of qube's template are considered (for template-based qubes)." The old page gave the template rule without that condition. The paragraph now has the reader write down the `kernelopts` line first, then reads: "If `sys-firewall` is a named disposable and its line shows `D`, it uses the value of its disposable template. `qvm-prefs sys-firewall template` names that template, for example `default-dvm`. Then use that name in the `kernelopts` commands below and in the Undo part, and write down its line too. Restart and check `sys-firewall` itself." With an explicit value, the commands run on `sys-firewall` itself, as for any other net qube.
3. 18.1, "No package has the fix up to". Fixed: "Neither XSA-549 nor our patch `0012` is in any package through 4.19.6-8, the newest on 15 December 2026."
4. The heading of 21.2. Kept, for the reason given in round 5. The feature `custom-persist` is off unless a user turns it on, so the heading is true for a VPN qube in its default state. The first sentence of 21.2 and the referral in section 8 give the exception, and the critic calls the change a navigation improvement, not a blocker.
5. Record, a link to "How it was run". Fixed at line 75: "see [How it was run](#how-it-was-run)". Line 35 is inside that section.
6. Record, three wordings. "Every setting that could be checked" is kept: the phrase carries the limit that the configuration file of the GUI daemon could not be checked, and "every setting the script checked" would include that probe. The row of `test-template` is fixed, because `test-disp` is a disposable of `default-dvm`: "It is the template of the three app qubes below". The limits are fixed: "So the run shows only the way back to a default, except for the net qube of 4, which was set back to its explicit value. Putting back other values or rules of your own was not tested."
7. Record, line 77. Fixed, grouped by kind and with every omission kept: "These were not run at all: the GRUB changes of 15 and 16.1, the PAM change of 17.3, and the trust reset and the policy changes of 11. Nor were these single settings and files: the `modprobe.d` variant of 0A, the feature of 18.3, the option of 23.1, the `pf.conf` line of 23.3 and the microphone mute of 24.1. The same holds for the `netvm` step of 24.5, the `unbound.conf` line of 24.6 and setting a removed feature or IP address back in 3."
8. The round-6 points, and section 1, line 361. Fixed: "[Install the official updates first] shows how to enable a testing repository for one update."
9. 21.1, where `rc.local` is. Fixed, with Neon's point 2. Workaround: "In `sys-dns`, or in its disposable template if it is a named disposable, keep a copy of `/rw/config/rc.local`." Undo: "... from your copy, in `sys-dns` or in its disposable template."
10. 24.6. No change was asked.
11. The structure of the page. No change was asked.
12. The model lines. No change was asked.

### Choice

The critic chose B for the opening, the headings and the optional parts, and C for testing reversible changes. That is the page as it stands.

## Gemini 4 Neon

### Blocking

None.

### Non-blocking

1. Record, row 4 of the results. Fixed: "In the first log, `qvm-prefs -D` reset it to the default, see below." The short form keeps the row under the 400 characters at which `render_md.py` warns.
2. 21.1, where `rc.local` is. Fixed as GPT 9.
3. Sections 2 and 12, which repositories. Fixed: `pkg-membership.txt` covers the dom0 repositories only, so both sentences now say "the dom0 package of that version", and section 2 says "dom0 `current` still had 4.3.18". The newest-package sentence of 18.2 says "in the dom0 testing repositories".

### Choice

n/a, as the critic said.

## Gemini 4 Carbon

### Blocking

None.

### Non-blocking

1. Section 3, `set-created-guivm`. Fixed as GPT 2.
2. Undated availability. Fixed at three places: 0D "Qubes OS 4.3 didn't ship that fix on 15 December 2026", 18.1 "Qubes OS didn't ship that fix on 15 December 2026", and 18.2 "No `qubes-gui-daemon` package had a fix on 15 December 2026." Source for XSA-542 and XSA-549: `xen.spec.in` of `qubes-vmm-xen` `release4.3` lists `0510-xsa543.patch`, `0511-xsa537.patch` and `0512-xsa538.patch` as its newest XSA patches.
3. "Install the official updates first", the subject of the opening and the name of the documentation. Fixed: "The Qubes security updates in the table below fix problems on this page, and QSB-130 fixes two more Xen bugs." and "the Qubes OS documentation".
4. to 6. No change was asked.

### Choice

n/a, as the critic said.

## Checks after the revisions

`render_md.py --check`: page 0 errors and the same 8 warnings (heuristic cell and row lengths; at 390 px none of the 10 tables scrolls sideways), record 0 errors and 0 warnings. `style-check --kind issue`: page 0 FAIL and 1 WARN (S6 on the `Models used:` line), record 0 FAIL and 1 WARN (the link path in the lead sentence is read as code). Two WARNs that the first revision caused were fixed: an identifier count in 21.1 and a sentence that the checker merged with the next one after "0A.". `check.py`: all 85 original command blocks unchanged, 0 old link targets dropped, 0 unresolved anchors. Screenshots looked at: sections 1, 3 and 11 and the XSA table of 0E at desktop width.
