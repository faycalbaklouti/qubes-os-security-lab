BLOCKING:
- The new `[sec:*]` titles switch on the checker's `security-grounds` test, and 17 of the 27 edited bodies fail it. | I applied every manifest to the lane's body snapshot and ran `style_check.py --kind pr-body|issue --repo <repo> --title "<new title>"` on each result. Before the edit the FAIL classes are `models-line` (27), `internal` (15) and `headings` (5). After it, the same classes remain and `security-grounds` appears on 17. The standing rule is that nothing goes out with a FAIL, and the lane's `out/` holds no checker output, so the judge stops on these. Twelve fail on wording that the detector, whose word list is the QSB one, doesn't read as a slot (SECURITY-WRITING.md §2: "an attacker who controls an update mirror", "a qube with access to a PCI device", "its net qube"; D4.1: attacker as subject, named by role). Two of those are real gaps: QubesOS/qubes-issues#11382 names no attacker in its Brief summary, and #11392 with QubesOS/qvm-create-windows-qube#102 say "someone who controls". Five fail on position: the paragraph sits after a list, or second in an issue outside qubes-issues, where the check reads paragraph 1 only (rule 7b "first lines"; D4.1 "before any code name"). | Apply the lines below, then put each item's checker output before and after the edit in the lane note. I tested them: all 27 return to their pre-edit FAIL classes.
  - QubesOS/qubes-core-agent-windows#21: "a compromised qube can run commands in another qube, the Windows qube, by sending a batch file, …"
  - QubesOS/qubes-core-agent-windows#20: "Security grounds: a compromised qube that can call `qubes.OpenURL` starts programs in another qube this way."
  - QubesOS/qubes-app-linux-split-ssh#3 and qubes-issues#11396: "a compromised client qube with access to the agent can sign with another qube's keys that carry `-c`, `-t` or `-h` restrictions as if they had none."
  - QubesOS/qubes-core-agent-linux#714: "…past the `drop` rules that its net qube enforces for it."
  - QubesOS/qubes-core-admin-client#543: "Security grounds: an attacker who controls a backup that the user restores with `--paranoid-mode` can leave `backup-restore-mgmt` on a restored qube, …"
  - qubes-issues#11358: "Security grounds: an attacker who controls the backup can put the `backup-restore-mgmt` tag on a restored qube, …"
  - QubesOS/qubes-antievilmaid#49: "an attacker who has brief access to the AEM stick (…) can relabel it …"
  - qubes-issues#11382: "Security grounds: an attacker who has brief physical access to the AEM stick can change its label. That is the evil-maid access AEM is meant to detect."
  - qubes-issues#11392 and qvm-create-windows-qube#102: "Security grounds: an attacker who controls the GitHub repository that `install.sh` clones can put code …"
  - Whonix/onion-grater#16: "…and the gateway (`sys-whonix` on Qubes-Whonix) needs only one opt-in profile and a second workstation."
  - arkenoi/qubes-win-idd-driver#10 and #11: put the paragraph first, opening "Security grounds: with either bug below, a compromised `win-idd-mgmt` qube can get out of the testbed."
  - Whonix/onion-grater#15: put the paragraph first, opening "Security grounds: through bug 4 below, a compromised Whonix-Workstation can read which onion services the other workstations on its gateway (`sys-whonix` on Qubes-Whonix) publish and look up."
  - mirage/qubes-mirage-firewall#239: put the paragraph first, with "…rule of its net qube whenever the firewall can't resolve the name. That happens in the OpenBSD-like topology, where the firewall has no uplink for its own lookups, and in normal setups when DNS lookups time out or fail."
  - arkenoi/qubes-dispvm-fetch#1: put the paragraph first, text unchanged.

NON-BLOCKING:
- The plan doesn't say what the judge does with the FAILs each body already has (`models-line`, `internal`, `headings`). | State the rule in PLAN.md: no FAIL class that the body didn't have before the edit; the three old classes are on REWORK.md.
- My checker run had no spaCy, so the word and sentence detectors were skipped. | Run it where they work, and answer each WARN in one sentence. `lead` (first sentence names code, 22 items) is old text for the rework.
- WARN `title` on qubes-issues#11392, #11382, #11387, #11386 and win-idd-driver#10 (`component:` prefix). | Keep the titles; write the sentence: maintainers already triaged them under these titles, and the rework decides the wording.
- T7, core-admin-client#543 and qubes-issues#11358: `Only restores run with --paranoid-mode are affected`. A normal restore adds the backup's tags too (`restore.py` on main, lines 2186-2196), and none was run. | "This matters only with `--paranoid-mode`, the mode meant for untrusted backups, and that option is off by default."
- qubes-issues#11358: `A live restore of a backup that lists the tag is in QubesOS/qubes-core-admin-client#543.` The issue has its own live restore under Additional information. | "…is below and in QubesOS/qubes-core-admin-client#543."
- S3, mirage#239 replacement: `Items 1 and 2 are addressed by #244, tested end to end on Qubes OS 4.3.2.` #244 is palainp's open PR, and the participle doesn't say who tested. | "palainp's open #244 addresses items 1 and 2. I ran it end to end on Qubes OS 4.3.2. It doesn't cover item 3."
- S11, mirage#239: the "Shown:" sentence has two link parentheticals. | End it with one: "([results](…), [environment](…))".
- Whonix/onion-grater#16: `and lookups before the filter` reads as lookups made before the filter. | "Without the second commit, workstation A received every `HS_DESC` event about workstation B's onion service and lookups. With it, A received none, except when …"
- W7, core-agent-linux#714: `Sending such packets` has no antecedent in its paragraph. | "Sending packets with an extension header needs `CAP_NET_RAW`, …"
- S6, sentences over 35 words. | Split them:
  - QubesOS/qubes-core-admin#1015 and qubes-issues#11372: "…when it is handed out. Untrusted content opened in it can reach what the new rules block."
  - #714: "…passed the `drop` rules. The firewall dropped the same packets without that header."
  - qubes-antievilmaid#49: "…over `/usr/lib` at boot. A manual seal deleted a file and wrote sealed blobs through the symlink."
  - QubesOS/qubes-gentoo#41: "…than the ebuild requests. It does this by putting an unsigned newer tag on an older signed commit."
  - qubes-issues#11396: use the PR's wording, "the client signed with all three keys after a vault boot, including the `-t 30` key 47 s after the service started (QubesOS/qubes-app-linux-split-ssh#3)."
- qubes-core-admin#1015: `with qubes-core-dom0 4.3.53, with a drop rule added to the template` stacks two with-phrases. | "…4.3.53, after a `drop` rule was added to the template, …"
- W11, five code names in one sentence. | QubesOS/qubes-core-agent-linux#715: "…ran its `Exec=` command in qubes based on the Fedora 44 and Debian 13 Xfce templates." qubes-gentoo#41: drop "(`b166e17`)"; the table has it.
- qubes-issues#11364: Actual behavior still leads with `payload.exe`, which ran only under Wine. | "`payload.bat` (or `payload.exe`, under Wine) executes in `win`, …"
- onion-grater#15: the anchor is inside the block that a replacement removes. | Say in the manifest note: match everything on the untouched body, and insert before replacing.
- Add to REWORK.md: the "rows come from an earlier version of that PR" sentence in qubes-issues#11387 (replace the rows with the current run), "DisposableVM" beside the new "disposable" in #543 and #11358, and repointing #11396's proof link after the README line changes.
- Checked, no change needed:
  - All 27 pages are open with the old titles.
  - All 27 anchors and 23 replacement strings occur exactly once in the lane's 13:32 UTC snapshot. The API was rate-limited, so I couldn't compare the raw bodies live.
  - Both anaconda-addon permalinks hold (L623, and `>= 15` at L185-L194), and neither R4.3 listing has a Gentoo template.
  - The 39 events and `3:14.4-1`, the AEM manual-seal row, `v4.99.0` on `v4.2.26`, the `4.2.35` limit and the 244.md rows all match their proof pages.

CHOICE: B, one PATCH per item with the tag, the grounds paragraph and the replacements, and the whole-body rework inside the 48-hour window.
- Not A: it keeps the overclaims ("lets not oversell Qubes", https://github.com/QubesOS/qubes-doc/pull/1609).
- Not C: a `sec` tag without grounds draws "what security issue is" (https://github.com/QubesOS/qubes-issues/issues/9044).
- Edit now or full rework now: edit now. The old FAIL classes stay for the rework, but the edit must not add one, which is what the blocking point fixes.
- Grounds first or after the list in the five bodies above: first. Maintainers state the security point in one sentence that names who controls the input (https://github.com/QubesOS/qubes-linux-utils/pull/65), and a reader shouldn't have to pass a list of code names to find it.
- QSB wording or our own for the attacker: QSB wording ("an attacker who controls …", "another qube", "its net qube"), per SECURITY-WRITING.md §2.
- Titles: change only the tag, with onion-grater#15 the one exception. Maintainers label from the suffix (ISSUES.md §4).
- Priority: `low` stands for the Gentoo pair, the paranoid-restore pair and mirage#239. Rare preconditions lower priority, not kind (https://github.com/QubesOS/qubes-issues/issues/11350).

VERDICT: blocks submission
