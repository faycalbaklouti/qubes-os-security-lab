# Responses, council round 2 (prose), FINDINGS-EXP-U40

Author of the revision: Claude Opus 5.5 (writer gate, 15 Dec: Fable 5.2 access constrained, Fable 5.1 session ended). Critics: GPT 6.3 Astra, Gemini 4 Neon, and Claude Opus 5.5 answering for the Claude Fable 5.2 slot (SUMMARY.md, "actual: claude-opus-5-5"). Each point was checked against the raw logs in docs.patch before it was answered. `git diff --shortstat` of the whole patch: 41,650 added lines before the round, 41,664 after, all of the difference in the eight pages (996 lines before, 1010 after); the growth is the new caveats and the corrected counts the critics asked for. The raw logs are unchanged.

## GPT 6.3 Astra, blocking

1. "640 characters added in Unicode 16" is wrong for the 622 CJK Extension I characters. **Fixed.** unicode.org's 15.1.0 page says Extension I has 622 characters in U+2EBF0..U+2EE5D; the 18 others are 16.0. The file-name README now says "640 characters that the Debian 13 library accepts and the Fedora 44 library rejects. Unicode 15.1 and 16.0 added these characters", the code-point table has an "Added in" column with the 15.1 link, the title says "recent Unicode names", and the README says the copies showed three characters while the library check covers all 640. The audit table row says "Unicode 15.1 and 16.0".
2. The first-run explanation is presented as an observation. **Fixed.** `test-fp-d13.log` records the 5 seconds and the running process, not the windows. The plugin README now says the first test "probably" hit the 1x1 window, that the second run repeated the selection with its own helper (instrumented-run.log: only `0xa00002 1x1` listed at 15 s, request sent there, process still RUNNING) and that the first run's log doesn't record the windows. "one added log line" is now "two added log messages" (DIAG init and DIAG connecting hide).
3. Availability overstated. **Fixed.** Both pages now say "none of the nine R4.3 repository indices checked on 14 December 2026 had it". The sentence "nothing here affects an installed R4.3 system" is removed.
4. Package equivalence misdescribed. **Fixed.** compare-agent-packages.log: 267 identical, 86 first-line only, 0 beyond, 12 binary, 1 symlink. The comparison README lead now says every shared script and text file is the same after its first line; the paragraph under the table splits the 86 into 81 path differences and 5 where only a space after `#!` differs; the symlink row reads "a symbolic link on one side, or links with different targets", which is what the script groups. The audit row now lists all five buckets.
5. 122 is not the number with the same upstream version. **Fixed.** compare-debian-12-13-repos.log lists the nine Salt packages at 3007.15 on both sides with revisions -2 and -1, and xfwm4 plus xfwm4-dbgsym at 4.18.0 and 4.20.0. Both pages now say 131 of 133 have the same upstream version and 122 also the same packaging revision; the README explains why the log's label says 122.
6. Inventory mixed with later updates. **Fixed.** meta.txt dates fedora-44-xfce at 11:09:38Z; pipeline-fedora-44-xfce.log starts its update at 11:19:22Z and ends with an empty `.tgz.b64`. The README says the inventory is from before that update and that the template stopped answering before a second recording was saved. The audit version table now gives the downloaded templates' versions (agent 4.3.46, utils 4.3.17 on Debian and 4.3.18 on Fedora, qrexec 4.3.12, read from packages-key.txt and packages-all.txt) next to those of the two Xfce templates.
7. Flatpak connectivity generalised. **Fixed.** The lead now says Flatpak could add Flathub only through the proxy and that the name of the server didn't resolve without it, in both clones. The example.org sentence says the proxy "isn't limited to package repositories" instead of "any host". The missing Debian retry line stays in the README.
8. Menu observations conflated with the filter test. **Fixed.** The README now says the Debian listing shows the plain entry and not the hostile one, that this log doesn't show why, and links the second run's separate test where dom0 drops its own `evil` entry with a message. The icon sentence says the log shows the icon file and the `Icon` line. Not covered now lists the full content of the dom0 entry, and the dom0 side is described for the Debian clone only.
9. Menu chronology and the Fedora attempt. **Fixed.** The README now says both runs started a dom0 update while a bad file was in place: the first run in a separate check before A to C with its own files (followup-d13.log 13:47 against utf8-ab.log 14:00), the second between B and C (status-and-hostile-values.log lines 65-76). Not tested now says the Fedora clone started an update with a bad file present but its checks looked at a dom0 directory that doesn't exist (test-fp-f44g.log steps 5 and 6).
10. Host checks overstated. **Fixed.** runner.log has `rpm -V` before at 13:12 and after at 13:34; net4 (13:43-13:55), unicopy3 (13:46) and the Fedora open-in-qube arm (13:50) come later. The README now says `rpm -V` matched at 13:12 and 13:34 and that later runs have no later check in this log. Setup now separates the bare-metal live runs, the container builds and the second run's `.theme` check on a virtual machine (boot_id c9003412, KSM on at its host).
11. Six partial checks as six passes. **Fixed.** heads.txt and BUILT.txt show backports on `release4.3`. Both pages now say the builds "covered ten of our open pull requests, each applied to release4.3", and that six had live checks "within the limits listed below". The table says "the runtime files checked match the build" and "the four units checked are active". The missing #709 mount listing stays in the limits.
12. Generated table versus "not recorded". **Fixed.** listening.txt for fedora-44-minimal is empty (inv.sh discards errors). The README now says the generated table prints 0 there because the socket list is empty, so the number is unknown. The display table keeps "not recorded". The note on kernel settings now says the script recorded `NA` for each one (sysctl.txt holds 20 `NA` lines).
13. Network setting stated too broadly. **Fixed in part.** The audit row now reads "Debian 13 qubes drop unsolicited IPv6 neighbor advertisements and Fedora 44 qubes don't, although the setting was probably meant for all templates". The README lead keeps "Debian template" and "Fedora template" in its first sentence and adds that the runs read Debian 13 and Fedora 44 while the packaging explains the split for every Debian and RPM build (Makefile install-deb target and the spec's `%files`, linked below it). The self-check now gives the values for the tested versions only. Rejected part: narrowing the packaging cause to two versions would understate what the linked source shows.
14. Limited searches turned into universal claims. **Fixed.** Every page now says "a search found no report" or "a search of the Qubes issue tracker and repositories on GitHub found no report", and links the log. "No user has reported" is gone. The sentence about earlier tests now says "earlier results of this tracker that had been tested on Fedora 44". "Not a security issue" is now "no security impact shown" or "Why no security impact is claimed" on every page.

## GPT 6.3 Astra, non-blocking

- "A copy checks every name twice against the same table": **fixed** ("each time against the table of the qube that checks").
- "Nothing else in that qube was changed": **fixed**. copy-runs-bare-metal.log creates a new `test-usrc` from the Debian clone for each arm and installs one library; the README says so.
- Debian 13 Xfce and GNOME versus "the Debian templates": **fixed** in the lead and the notes of the comparison README.
- "tables with the client rules were loaded": **fixed** ("the five nftables tables of Qubes existed"); the log lists table names only.
- `/` in hostile names: **fixed** on both pages, with a link to `vm-file-editor.c` lines 83-128 at `e1cf5585`, labelled as read in the source.
- "forwards everything" and "nothing passed": **fixed** ("forwards traffic that its rules forbid", "nothing arrived after the restart"). The 7 allowed packets before the restart were already explained under the table.
- "the services are active": **fixed** ("the four units checked are active"), plus one sentence that `qubes-sync-time` failed in every firewall qube of these runs, stock included.
- The self-check can leave menu updates broken: **fixed**. It now says "test qube" and adds the removal and the repeat call.
- Plugin lead repeats the title: **fixed** ("The package claims to fit every architecture, yet the library inside it is built for x86-64 only").
- Reruns lead subject: **fixed** ("Debian 13 reproduced four earlier results of this tracker").
- "One earlier result was not rerun, ...": **fixed** ("The audit didn't repeat the test of a temporary firewall rule that outlives a suspend").
- Flatpak sentence on dom0 drop messages: **fixed**, with a direct link to the log of the separate test.
- The KSM sentence about every tracker record: **fixed**, removed from all eight pages. The timing sentence is kept where true and qualified where a result depends on timing (the plugin page and the Fedora StartApp timeout in the Flatpak page; the audit page names both timing-dependent checks).
- Link decisive logs from results: **fixed**. Every file list and every search sentence now links its log.
- Keep the classification and no advisory: **agreed**, unchanged.

## Gemini 4 Neon, blocking

1. The audit row drops 13 of 366 paths. **Fixed**, same change as Astra 4.
2. Reruns README host scope, `.theme` MIME, names. **Fixed.** Setup now names the bare-metal system, the container and the virtual machine of the `.theme` check. The `.theme` note separates gio (application/x-theme in both Xfce inventories, mime.tsv line 29) from `xdg-mime` outside a session (application/x-theme on Debian 13, text/plain on Fedora 44 in theme-mime-spot-check.log lines 32 and 117). The file list says the check covers both templates and that both parts are cut off inside the handler file. `check-deb` and `check-fed` are in the names table.
3. 122 versus 131. **Fixed**, same change as Astra 5.
4. Sockets recorded in five templates. **Fixed.** The audit row now says "recorded in five templates, the sockets in four".
5. Symlink label narrower than the log. **Fixed**, same change as Astra 4.
6. Audit page and Flatpak README conflict on the dom0 entry. **Fixed.** The audit page now says the unlogged note is "the full content of the menu entry that dom0 wrote", and the Flatpak README lists the same item under Not covered.
7. Menu sequence and step C input. **Fixed**, same change as Astra 9, and step C now says the second run removed the bad file and added a third plain entry.
8. Two raw logs misdescribed. **Fixed.** unicode-debian-only-codepoints.txt is now "the list of the 640 code points in groups, with one example name per group". Not tested now says the first run built with `dpkg-buildpackage` and the second built the library with `make` (container-builds.log lines 9-27).
9. "one added log line" and "before the visible window existed". **Fixed.** "two added log messages"; the audit page now says "while the main window wasn't mapped yet" and attributes the observation to the second run's repetition. The plugin README quotes visible-window-close.log poll_1 and poll_2, where 0x200004 exists unmapped at 1x1 and is then mapped at 1050x600.
10. "review by ... Claude Fable 5.2" on all pages. **Fixed.** No completed council record shows a review written by Fable 5.2: round 1 had GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, and round 2's Fable slot was answered by Claude Opus 5.5. The review list is now "GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5" on all eight pages. Verification by Fable 5.2 and Fable 5.1 stays: both sessions checked the page numbers against the logs, and the Fable 5.2 session also ran the two package comparisons (lane attempt transcripts 1 and 3).

## Gemini 4 Neon, non-blocking

- S1 in the menu README lead: **fixed** (main clause first).
- S2 subjects: **fixed** in the leads of the file-name, plugin and reruns READMEs and the audit page sentences named; the search sentences now start "On 14 December 2026, a search ... found". Others the checker rates low were left where the subject is the topic of the paragraph.
- W12, W3, W7, W4, S6: **fixed** ("the quit-on-close handler of the plugin", "The result of the second run", "the launcher dialog of the panel", "The audit ran twice", "They differ. No test sent a redirect.", the audit row hedged with "probably"). The audit lead no longer chains "It" sentences.
- American English: **fixed** (defense, labeled, behavior) on all pages.
- Version precision and `release4.3` of qubes-desktop-linux-common: **fixed** (version table rows per template group; `3667bff4` from repository-metadata.log line 16; "all live tests of the second run").
- Non-security sentence and permalink in the plugin README: **fixed** (one sentence why no security impact is shown; builderv2 line 159 linked at `12fc331b` and marked as read in the source, since no published log records it).
- Smaller gaps: **fixed** (`debian-13-xfce` named for `test-d13x`; the copy log "shows" the creation script instead of "starts with"; the Flatpak timing sentence now names the wrong dom0 directory; `test-dst` added to the comparison names; `tstv` named on the three pages that carry second-run logs; the `vm-file-editor` link and the slash; the scope of "earlier test").
- CHOICE (no advisory, option A): **agreed**.

## Claude Opus 5.5 (Fable 5.2 slot), blocking

1. "every earlier test of this project ran on Fedora 44". **Fixed** on both pages; the tracker's Devuan audit (`docs/community-devuan-template-audit.md`) is a Debian-based counterexample. The pages now speak of "earlier results of this tracker that had been tested on Fedora 44".
2. Agent package comparison buckets. **Fixed**, same change as Astra 4.
3. 122 versus 131. **Fixed**, same change as Astra 5.
4. builderv2 line 159 has no log. **Fixed.** Checked in the clone: `12fc331b:example-configs/qubes-os-main.yml:159: - gnome-software-plugin`, and no other example configuration names the plugin. The README links that line, says it was read in the source, and limits "only" to the example configurations.
5. "Regenerating the checked-in table from a newer ICU" is wrong while `debian/rules` rebuilds. **Fixed** with the critic's wording: regenerating from ICU 76 would let Fedora accept these names, but Debian builds would still follow their build host's ICU unless the change is applied as well.

## Claude Opus 5.5 (Fable 5.2 slot), non-blocking

- "Three notes" should be four: **fixed**; the audit page now lists four, with the first-run package count that the comparison rerun replaces.
- "one added log line": **fixed**.
- "the helper of the first run repeated": **fixed** ("a close helper that, like the one of the first run, doesn't check whether a window is mapped").
- "Fed with the same lines": **fixed** ("Fed a similar entry").
- Generated table 0 sockets: **fixed**, as Astra 12.
- qrexec hang has no published Fedora record: **fixed** on the audit page.
- `release4.3` of qubes-desktop-linux-common: **fixed**.
- KSM sentence and the Flatpak timing claim: **fixed**, as above.
- "this project" can read as Qubes OS: **fixed** ("this tracker", "our open pull requests").
- "when its name holds": **fixed** ("when the file name holds").
- S1/T1 leads: **fixed** (menu README lead; audit page now opens with the result).
- "none" in the tag column: **fixed** ("no tag").
- "defence in depth": **fixed** (American spelling as the rest of the tracker).
- Placement in `docs/audits/` and the `exp-u40` file name: **rejected**. The task brief fixes the path `docs/audits/exp-u40-2026-12-14.md`; SUMMARY.md lists where the documentation lanes should link it. Moving it would break the brief's deliverable.
- Model line should name round-2 critics: **fixed**, the review list now names the models that actually ran (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5).
- spaCy detectors: on this host `style-check` runs its D0 detectors (W7, S2, S3, S6, W11 findings printed for every page), so the run had them enabled.
- No advisory needed: **agreed**.

## Still open after this round

Nothing blocking is left unanswered. The one partly rejected point (Astra 13) keeps the packaging cause general because the linked Makefile and spec show it for every build, and narrows only the measured values to Debian 13 and Fedora 44.
