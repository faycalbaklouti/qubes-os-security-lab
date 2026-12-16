# Round 2 responses (DOCS-ADV-02-1, prose)

Written 15 December 2026 by Claude Opus 5.5 (the session fell back from Claude Fable 5.2 on provider errors; the page edits answering this round are by Opus 5.5 too). GPT 6.3 Astra returned only a routing line (no critique); the other three critiques are answered point by point. "Fixed" means changed in the page source (`src/<page>.md`, built into the tracker clone); evidence paths are on the lab host tracker at `58190745` unless named otherwise.

Cross-page evidence used for several answers:

- E1 `patches/*.patch` as they are now (commit lists): `qubes-core-admin` 4 commits `1dd5be1` `db6711c` `10f2d45` `2a68bab`; `qubes-core-agent-linux` 13 commits (`2bfc313` .. `555d488`); `qubes-core-agent-linux-firewall-leaks` 2 commits `4463593` `fefc33c`, 6 files; `qubes-gui-daemon` 15 commits `c2e798a` .. `31e3cb1`; `qubes-vmm-xen-r4.3` 13 commits `261a044` .. `9193de0`; `qubes-linux-kernel` 9 commits `3377869` .. `331d012`; `qubes-core-libvirt` `4b62feb` `673aca5`; `qubes-vmm-xen-stubdom-linux` `ad13b5a` `5c422cc`; `qubes-core-admin-linux` `93f2eed` `dc6b7cb`; `qubes-core-admin-client` `e602ba5` `05b48e0`; `qubes-linux-utils` `df332aa`; `qubes-app-linux-split-gpg2` `d4a4e81`; `qubes-core-admin-addon-whonix` 4 commits `af9bb85` .. `c988068`; `qubes-app-linux-split-gpg` `1ab4b59` `28c4b75`; `qubes-core-qubesdb` 8 commits `c6b55f3` .. `8256174`.
- E2 rebuild records `verification/adversarial-review/second-pass/patch-evidence/<repo>/summary.md` and the maintainer re-runs `.../maintainer-reverify-r4/README.md` (30 November 2026).
- E3 `git log -S "while this page was written"`: the phrase first appears in `58f1292c` of 2026-11-30T01:09Z, so those re-runs are dated 30 November 2026.
- E4 live check on the standing lab dom0 (boot_id `bc0c5942`, `qubes-core-dom0-4.3.53`), 15 December 2026: `qvm-ls -O NAME,CLASS,GUIVM | grep -Ev '^(NAME|dom0)\b.*dom0$'` and the same with `NAME,AUDIOVM` print 28 of 28 lines.
- E5 real qrexec parser (`qubes-core-qrexec` `71d1121`): `u2f.* * work @anyvm deny` raises `PolicySyntaxError: service 'u2f.*' contains invalid characters`; per-service deny lines for `u2f.Register`, `u2f.Authenticate`, `ctap.GetInfo`, `ctap.ClientPin` (names from `qubes-app-u2f` `qubes-rpc/`) deny the named qube and still allow others; `qubes.Filecopy * work remote-vault deny` parses.
- E6 GitHub snapshot of 2026-12-15T02:39Z and public pages read 03:16Z: every upstream item the pages call open is open; `qubes-core-qubesdb#86` merged; `#11322`, `#10525` closed completed; `#11324`, `#11367`, `#11414`, `qubes-core-qrexec#260` closed not planned; `qubes-core-qrexec#250` open draft; `qubes-issues#11403` and `qubes-vmm-xen#224` open.

## Claude Opus 5.5

Blocking

1. Page 23 "The second command lists qubes whose AudioVM is not dom0" is false. Fixed. Confirmed live (E4): the filter keeps every line. The command stays byte for byte (brief: commands and traces are kept verbatim); the sentence now says the command prints every qube and tells the reader to read the `AUDIOVM` column. "Am I affected?" moved above the walkthrough.
2. Page 20 command 1 has the same filter. Fixed the same way (E4), plus the tested RemoteVM-only check `qvm-ls --raw-data --fields NAME,CLASS | grep RemoteVM` quoted from the live-verdict record and WORKAROUNDS 25.4; the second command's output is explained. Logged under Corrections (15 December).
3. Page 23 sentence 1 overstates the stack leak. Fixed: "A GUI daemon built from current upstream source also sends it 4 bytes ... The shipped 4.3.20 package sent zeros in all 10 tray-icon maps tested."
4. Page 17 presents withdrawn `744b162` as current. Fixed: it is now stated as a first fix withdrawn on 30 November, with the rebuilt limits on page 06 and the open `qubes-core-qubesdb#88`.
5. Page 04 commit identities contradict. Fixed: `4210829` first version (evidence file), `8d1ecfd` next revision, re-run 30 November (E3) and withdrawn; current patch 15 commits `c2e798a`..`31e3cb1` with its own record (34/34 harness tests, maintainer re-run 32 pass, E2).
6. Page 14 verdict contradicts the deny-rule gap. Fixed with the suggested shape: no key read; the one policy gap affects only a `deny` rule for one spelling; allow rules still hold.
7. Page 13 `u2f.*`/`ctap.*` rules are not valid policy. Fixed and verified (E5): the workaround names the four services, gives the four lines with `<QUBE>`, says where to put them and that `u2f.*` is a syntax error. Logged under Corrections.

Non-blocking

- Control-flow intro on 01, 02, 11 reads as this page's bugs. Fixed in the shared text: "A separate check covered the Python code of `qubesd` and ... which several pages share."
- 02, 03, 07 "has not been moved since". Fixed: "The page stays in this folder so that links to it keep working", after the dated placement and the upstream tag.
- 02 grounds do not say what rights the qube held. Fixed: the limited GUI domain with admin rights on itself, `admin-global-permissions` narrowed to `ro` or removed (proof README).
- 04, 05, 06, 07 "while this page was written". Fixed: dated 30 November 2026 (E3).
- 04, 07 "A maintainer should know ... about the first version". Fixed: 04 now describes the current patch and says the first version bundled the unrelated fixes; 07 moves the first-version notes into a fold.
- 01 W7 "There `preload-dispvm-max`". Fixed in the previous run ("On those installs ... 2 with 32 GiB or more").
- 01 repeated "self-healing lag" sentence. Fixed (deleted).
- 01 unlinked `11319`. Fixed (linked `qubes-issues#11319`).
- 03 "never read back, since 2023". Fixed: "hasn't been read back since 2023, and version 4.3.4 ... still has the bug".
- 03 and 15 "commit `3bde673` ... four changes" against "4 commits". Fixed on 15 (4 commits `af9bb85`..`c988068`, E1; `3bde673` named as the first version). Page 03 already said 4 commits.
- 08 "10 tests ... All 7". Fixed: the refuted count (second-pass ledger R-3) moved into the first-draft fold with the re-run result; current tests 24 (15 fail on the shipped packaging, 24 pass, E2).
- 08 sentence 1 opens with the audit. Fixed: it opens with what Xen 4.19.6 has.
- 11 "40/39", "the practical advice is small", self-check scope. Fixed all three ("40 tests on `main` and 39 on `release4.3`"; "there is one thing to do"; the check covers only the item not in 4.3.2).
- 13 "Two small things are wrong" against six items. Fixed with the counts: four in the key proxy, two in the USB proxy.
- 09 "need no check" against "not tested". Fixed: the second-pass sweep found the same code in tag `v4.3.21`; the package binary was not tested.
- 16 "only the connection of the calling qube". Fixed: "The others affect only the calling qube, are dom0 command-line bugs, or are not in Qubes 4.3.2."
- 18 two traces side by side as before/after. Fixed: "26 of 45 before and 0 of 45 with it (Trace 26). The first capture showed 29 of 48 (Trace 15)."
- 18 S2 heavy subject. Fixed: "An attacker with root in a compromised qube can read the raw frames on vchan port 111."
- 21 "No user action is needed." Fixed: "There is nothing to configure." (17 and 22 now say "You don't need to do anything".)
- 21 paranoid restore vs "not run". Fixed from Trace 31: the restore ran end to end for the separate restore fixes and carried no crafted menu entry.
- 22 W11 in the summary. Fixed: the summary describes the steps in words and points to Technical details for the functions.
- 23 page rating MEDIUM vs items. Fixed: "LOW to LOW-MEDIUM per item. The file name keeps MEDIUM so that links keep working."
- 20 "add the deny rules under Immediate workaround" without a rule. Fixed: the example from WORKAROUNDS 25.4, `qubes.Filecopy * work other-remote deny` in `/etc/qubes/policy.d/30-user.policy` (parses, E5), plus the link.
- 20 "A compromised `sys-gui*` can immediately reply" framed as an attack. Fixed: "By design the interface qube answers the prompt, so ...".
- 02, 05, 20, 22 "nested" wording. Fixed: "a Qubes OS 4.3.2 install in a virtual machine" (the verbatim traces keep their words).
- 05 code-font references. Fixed: `qubes-issues#11352` and the four comments are links.
- Trade-off notes (working check vs verbatim command; verdict first). Taken: commands stay byte for byte as the brief requires, and the sentence around each broken self-check now says how to read its output, with the tested RemoteVM check added from the live record.

## Gemini 4 Neon

Blocking

1. Page 01 contradicts the upstream `[sec:mid]` tag. Already fixed before this round's answers (23:10 UTC 14 Dec edit by Opus 5.5, kept): the lead now gives the four grounds of the upstream security claim and why the page stays here. The section heading now says it is the second review pass's placement, and its last sentence states the upstream side.
2. Page 02 misattributes the bare-metal proof and narrows the rights. Fixed (same edit, refined now): both setups are named, the run is stated as the limited GUI-domain setup, "The paranoid-restore path itself was not run end to end", and the rights line separates standing rights from rights during a restore (proof README `QubesOS__qubes-core-admin__protect-backup-restore-tags`).
3. Page 04 falsehood about which patch is published, "while this page was written", "The maintainer". Fixed: lineage as in Opus B5; dated 30 November (E3); "The maintainer of this repository re-ran" with the re-run link (E2).
4. Page 07 reproduce block fails against the current patch. Fixed by labelling and folding: the block stays verbatim inside a fold titled "Commands that reproduce the first-pass results (first version of the patch only)", which says they need `1c1abb1` on `36bffc2` from the history; the visible text gives the current patch's check (`make -C src check` on `v2.0.88`, 14 tests, rebuild record).
5. Page 08 refuted claims, wrong patch numbers, item 5, upstream row. Fixed: the 24-test result replaces the "7 regression tests"; a table maps each item to its commits (item 5 "not as described", item 8 left out); `0301`, `1202`, `1203` untouched; the upstream row says "Not sent"; the first draft's 4 commits and the refuted count are in a fold; a 15 December correction row records it. `qubes-vmm-xen#224` is not added: it adds patch `0630` (init-failure crash), a different change from this page's `0602`/`0633` commits (snapshot diff).
6. Page 17 `744b162`. Fixed (Opus B4).
7. Pages 05, 06, 10, 11, 12, 14, 15 old SHAs in present tense. Fixed on every page with the current commits (E1); older SHAs are named only as earlier revisions for which the test record was made.
8. Page 11 "40/39". Fixed.
9. Page 18 byte range vs the control-flow text. Fixed in the shared text: "On the paths it tested, the QubesDB stack leak copied 35 to 45 ... How many bytes leak depends on the length of the entry path"; page 18 says "depending on the length of the entry name"; the bare `#11322` is gone from the shared text.
10. Page 20 `deny @dispvm` above `ask` reclassified on 13 December. Fixed in the summary, the fold and a 15 December correction row (live-verdict README, H02-04 (b) table).
11. Page 21 "No user action is needed." Fixed (Opus NB).
12. Page 23 "10 of 10 runs". Fixed: "all 10 tray-icon maps, over 2 runs of 5" (proof README).

Non-blocking

- Audit IDs in visible prose. Fixed where they were prose: `11317a/b/c` (02, 12, 20), `w2-5-05` (04), `11322 + s6` (06), `h07`/`s6`/`p5` (13), `s6` (17), `lane-23`/`lane-24` link texts (18, 21), `h10-02` (22), `h03`/`H03-0x` (23); each ID moved to the Review records fold or replaced by a description, links unchanged. Rejected for `C-01`..`C-05`/`UARCH-*` on 08: they are report IDs for looking items up in the linked audit report; they now sit in a fold with the code locations. Repository paths that contain IDs (`reproducers/H09-01-...`) stay, because readers type or click them.
- W11/S11/S6 density. Partly fixed (shared control-flow texts, leads of 02, 04, 18, 22, 23, page 04 upstream section, page 18 trigger lists folded). Remaining warnings are listed in SUMMARY.md; most sit in Technical details sections that exist to give code locations.
- S1/T1/S2 openings (03, 20, 08, 01, 04, 05). Fixed on 03, 20, 08, 01. 04 and 05 keep their subjects ("A compromised qube in which you once used the copy shortcut", "Stopping or restarting the firewall service inside a firewall qube"): both name the attacker or the action first, which the security-writing reference asks for, and shortening them would lose the condition.
- Glossary terms and spelling. Fixed: audio qube (23), net qube (15), disposable (01, 20), app qubes (22), interface qube (20, 02), "Relabeled" (22), "merely" (21), "What remains is" (05), possessives on dom0/programs where touched.
- Missing Upstream rows on 13, 14; unlinked references on 01, 05; WORKAROUNDS 25.4 on 20; `<a name>` in `<summary>` on 20, 23. Fixed. Duplicate command block on 06: rejected, it is the base page's own two-command block (factcheck needs it byte for byte) and runs both checks at once.
- "today" and "when this page was first written". Fixed on 05, 08, 11 and 20 (dated, removed, or tied to the open issue `qubes-issues#10913`).

## Gemini 4 Carbon

Blocking

1. Present-tense patch descriptions (04, 05, 06, 10, 11, 12, 14, 15, 17). Fixed on every page (E1, E2), including page 05's "The patch also bundles three other behavior changes": the current 2-commit patch is described first, the first version and its known problems are in a fold.
2. Page 08. Fixed (Neon B5). `qubes-vmm-xen#224` rejected with the evidence there.
3. Page 07 reproduce block. Fixed (Neon B4).
4. Page 02 bare-metal proof. Fixed (Neon B2).
5. Page 10 "helper-domain fixes were not sent". Fixed: the `Patch0005` change of commit 2 was reported as the minor issue `qubes-issues#11403`, which is open (not-sent-accounting 3-C, E6); the table row says so; the libvirt fix is stated as not sent, with the reason the page gives (dom0-only reliability bug).
6. Page 18 byte range. Fixed (Neon B9).
7. Models used lines. Fixed: "text by Claude Fable 5.2 and Claude Opus 5.5" on every page Opus edited (01, 02, 04, 06, 07 in the previous run, all pages in this session), "text by Claude Opus 5.5" on 23; "review by" adds Claude Opus 5.5 on 08 to 17, the pages the `k9-fable.md` sweep covered (second-pass README: "Claude Opus 5.5 after Claude Fable 5.2 refused"), and the Review records fold of each of those pages links the sweep.

Non-blocking

- Visible "What the reviews said" sections on 04 to 07. Fixed: each keeps one sentence on the second-pass rating (and its anchor); the earlier reviews moved into the Review records fold. Withdrawn-draft history on 05, 07, 21 moved into folds; 02's retracted escalation section is kept visible because it states which narrower bugs remain valid.
- Page 06 two visible control-flow paragraphs with the same tier sentence. Fixed: one intro gives the tier once (`build.py` gained `tier=no`).
- 13, 14 Upstream rows; `[bug:low]` notation on 20; "Am I affected?" order on 20 and 23. Fixed.
- W1/W9 terms, IDs, spelling. Fixed as listed under Neon.
- W11/S11. Partly fixed, as under Neon.
- S2/S3/S6/S9/W4/W7/W8/T6 items. Fixed: S6 on 06 line 86 (split in the previous run), S3 on 07 and 14, S9 on 02/05/21/22, W4 "potentially" on 18 and 21, W7 "It observed" (all shared texts now "The check observed"), W8 "Several" on 12 and 13, T6 "This page" on 03, 08, 17, 20, 22. Title length (02, 05, 08, 22, 23): kept; each title names the user-visible effect of every item on its page, and the anchors of the old titles stay.

## Diff size

`git diff --shortstat` against `32f9e19e`: before this round 22 files, 2929 insertions, 974 deletions; after it see SUMMARY.md. The growth comes from the corrected current-state facts (commit lists, the page 08 item table, the U2F rules) and from the first-version material moved into folds; no new topic was added.
