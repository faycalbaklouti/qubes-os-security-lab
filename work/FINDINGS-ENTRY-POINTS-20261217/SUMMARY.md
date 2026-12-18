# SUMMARY: FINDINGS-ENTRY-POINTS-20261217

Tracker pages for the 17 Dec entry-point wave, as `docs.patch` against GitHub main `4a3c427e4d398579d4036efb0cf6a2e31f7dd92f` (BASE.txt: the lab checkout's `refs/remotes/origin/main`, commit time 23:59:07Z, re-checked just before delivery). The patch only adds files, none of its paths exists at that base, and `git apply --check` against that base tree passes. Writer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL; Fable was unavailable at start and the writer gate chose Opus). Nothing was pushed, posted or queued.

## Files in docs.patch (FILES.txt)

- `docs/audits/entry-points-2026-12-17.md` (new): audit notes for all six areas. Results table of every finding with verdict, tag and where it went; counts and versions per area; methods; the security finding; the bugs without security impact per area; duplicates; claims that didn't hold up; clean checks; gaps; per-step models.
- `advisories/02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md` (new): advisory for L1 of ENTRY-ADMINAPI (`sec:low`, filed as QubesOS/qubes-issues#11423). It links the proof folder that was already at `origin/main` (`proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__limited-gui-admin-local-rwx/`, added in `8ad86e9a`) and doesn't make a second one. Named like its neighbours 84 and 89. 92 was still free at the final base `4a3c427e`, so the publisher should check again only if main moved since.
- `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-releasedomain-watch/` (new, 11 text files): the one proof folder for FINDING-02, named as the orchestrator decided (ORCHESTRATOR-DECISIONS.md, 22:50Z). Its logs and its four other scripts are byte-identical to ENTRY-XEN-20261217-ver2's `proof-for-publish` folder. `scripts/r44_phaseE.sh` is byte-identical to ver2's own `scripts/r44_phaseE.sh`, the script that produced the crash log. The README is the one ENTRY-XEN-F02-WRITER-20261217 (Claude Opus 5.5) rebuilt from ver2's after its council round 2 (GPT 6.3 Astra, clean). I used it instead of ver2's because ver2's README says no event came after the permission change, while its own log has a plain-watch event at 22:31:19.112Z, which the permission change itself fires (`docs/misc/xenstore.txt` lines 257-258). I checked its Xen line references against RELEASE-4.22.0 and RELEASE-4.19.6 on GitHub. My edits to it: the models table now says "this page" instead of "this page and the tracker note" and adds this lane's council round; one sentence links the audit page; three code fences are tagged `text`; one table link became a reference link (render_md). `git check-ignore` is clean for all files, all are text, and no lab IP, instance ID or host alias is in them. `r43-control.log` keeps the throwaway qube names, as the README says.
- Do not publish ENTRY-XEN-F02-WRITER-20261217's own folder `proof-for-publish/xen__xenstored__r44-releasedomain-watch/` or its `tracker-notes/ENTRY-XEN-F02-releasedomain-watch.md`: that would be a second proof folder and a second note for the same finding. The folder above and the audit page replace them; that lane queued neither (its STATUS: "not submitted").

No index page, README or existing file was edited, moved or renamed.

## Orchestrator decision applied (22:50Z)

- FINDING-02 of ENTRY-XEN (R4.4 `@releaseDomain` readable by every domain) is `bug:low`, a tracker note: the page lists it with the bugs, quotes the upstream cover letter (checked against the mail-archive copy) and the QSB-063 wording, and links the one proof folder above. No advisory page, and nothing is owed for it.
- The whole Xen group follows ver2's verdicts and numbers: FINDING-01 from ver2's clean Intel rerun (the first verifier's Intel run overlapped another lane's test session; its AMD numbers are left out as the decision says, and the AMD point rests on source reading), FINDING-03 a duplicate that ver2 also crashed live on the shipped 4.4 xenstored, LEAD-01 from ver2's rerun, the latent notes as confirmed. The first Xen verification pass is recorded in "Claims that didn't hold up".
- L1 of ENTRY-ADMINAPI is QubesOS/qubes-issues#11423 (checked with one anonymous API call: open, by faycalbaklouti, 17 Dec 22:04:55Z, "Limited sys-gui can assign dom0 PCI devices to qubes it displays [sec:low]"); both pages link it.

## Other things a publisher should know

- The full-screen capture of the panel overflow menu (GUI-AUDIO L3, `ENTRY-GUI-AUDIO-20261217/logs/perf2bm/w05-s2-overflow-menu.png`) is not in the patch, because it is binary and the tracker keeps PNGs in LFS. I looked at it, and the page describes what it shows; a publisher can add it under `proofs/` if wanted.
- The raw logs of the tracker-only findings are not published: the `work/` mirror leaves out `*.log`. The page quotes their decisive lines instead (checked against the raw logs, with qube names replaced by role names).
- ENTRY-GUI-AUDIO-20261217-ver ended `blocked: superseded by ENTRY-GUI-AUDIO-20261217-ver2` (it stalled after a 404 on its Claude fallback route and wrote no SUMMARY). The page uses ENTRY-GUI-AUDIO-20261217-ver2 (STATUS `done`, 23:45Z), as that STATUS asked. Nothing from the stalled pass is used.
- The 6.12 netback result (LX-01 of ENTRY-UPDATES) went to the Xen security team as an addendum to the EXP-U69-01 report (sent 22:41:31Z, `JUDGE-QUEUE/done/EXP-U69-netback-zc-addendum.md`), with the proof `torvalds__linux__xen-netback-zerocopy-teardown-6.12` that is on GitHub main. The page links it and says so in the results and claims tables.

## Findings: page, verdict, source lanes, models

Every finding is on `docs/audits/entry-points-2026-12-17.md` ("AP" below). Lanes: finder `ENTRY-<AREA>-20261217`, verifier `ENTRY-<AREA>-20261217-ver` (Xen: `-ver2`). Models per step come from each lane's own transcript (`/srv/lanes/<LANE>/out.jsonl` on aws2, assistant `message_end` events counted with `scripts/model_count.py`), not from the lanes' self-reports, whose counts disagree (see "Model record").

| Finding | Page | Verdict on the page | Tag | Source lanes | Models per step |
|---|---|---|---|---|---|
| L1, ADMINAPI: a limited GUI domain keeps `admin-local-rwx` and can assign dom0 PCI devices to displayed qubes and to itself | AP security section; advisory 92 | confirmed live on two bare-metal 4.3.2 systems (key removed on both, `ro` on one) | `sec:low`, filed as QubesOS/qubes-issues#11423 | ENTRY-ADMINAPI-20261217, -ver; ENTRY-L1-WRITER-20261217 (proof page, issue); PRIORITY-ENTRY-L1-20261217 | finding and first live check: Claude Opus 5.5; verification (three setups, live): Gemini 4 Neon; priority: Gemini 4 Neon; second run, proof page, issue text: Claude Opus 5.5, reviewed by GPT 6.3 Astra; advisory 92: Claude Opus 5.5, council critic GPT 6.3 Astra |
| FINDING-02, XEN: R4.4 xenstored makes `@releaseDomain` readable by every domain | AP, Xen bugs; proof folder in the patch | mechanism confirmed live on a 4.4.1 development build as the normal user, 4.3 control clean on bare metal; intended upstream, lifecycle metadata only | `bug:low` (first rated `sec:low`) | ENTRY-XEN-20261217, -ver (replaced), -ver2 | finding and xenstored harness: Gemini 4 Neon (refusal fallback after Claude Opus 5.5 declined); first verification: Gemini 4 Neon and Carbon, replaced; verification, live runs, proof README: Claude Opus 5.5 (ver2) |
| FINDING-01, XEN: R4.3 flushes every CPU's caches on each MTRR write from a guest with I/O resources | AP, Xen bugs | confirmed live on Intel bare metal (ver2 rerun); 4.4 fixes it only on Intel, by source reading | `bug:low` | ENTRY-XEN-20261217, -ver2 | finding and first live run: Claude Opus 5.5; verification rerun: Claude Opus 5.5 (same family; the other-family check was the first verifier, whose Intel run doesn't count and whose AMD run the page leaves out) |
| FINDING-03, XEN: xenstored `DOMID_ANY` NULL dereference | AP, duplicates | duplicate of our RFC on xen-devel of 11 Dec (advisory 60); crashed live on the shipped 4.4 build | `bug:low` | ENTRY-XEN-20261217, -ver2 | finding: Gemini 4 Neon; live reproduction: Claude Opus 5.5 |
| LEAD-01, XEN: task-switch accessed-bit retry loop | AP, claims table | downgraded to a code note: no switch over 1 ms on Intel | `bug:low` | same | finding: Claude Opus 5.5; rerun: Claude Opus 5.5 |
| XEN latent notes (portio `=`, io handler count, RFLAGS, XSA-510, advisory 45 and 06 items, 4.4 XSA gap) | AP, Xen notes | confirmed | none | same | finder (Claude Opus 5.5 and Gemini 4 Neon); ver2 (Claude Opus 5.5, two location fixes) |
| L1, GUI-AUDIO: the GUI daemon holds the shared appviewer lock while it waits for a standalone qube (qrexec clipboard) | AP | confirmed: shown live on bare metal with the qube's side simulated; the verifier confirmed it from source and the logs and found that Windows qubes can do the same | `bug:low` | ENTRY-GUI-AUDIO-20261217, -ver2 | finding, live run: Claude Opus 5.5; verification (source, logs, screenshots): Gemini 4 Neon |
| L1b, GUI-AUDIO: a paste under the lock can wait on an `xmessage` dialog | AP, same section | source reading, confirmed | `bug:low` | same | same |
| L3, GUI-AUDIO: xfce4-panel overflow and group menus parse window titles as markup | AP | confirmed: overflow menu live on bare metal, group menu by source; fixed upstream after 4.18 (xfce4-panel#997) | `bug:low` | same | same |
| L2, GUI-AUDIO: on R4.4 each audio START/STOP becomes qubesd work | AP; claims table | confirmed by source with a correction: a stop does one QubesDB read, a start two (checked by me in `mic.py` on main `cd07ead`) | `bug:low` | same | same |
| N1-N4 and the A03 duplicate, GUI-AUDIO | AP, notes | confirmed, no security impact; A03 already fixed by the tracker's pacat patch | none | same | same |
| Entry points missing from the lists (GUI verifier's ten, the qrexec verifier's two; seven in no list) | AP, counts note and clean list | clean by source reading, except the Window Menu plugin (the L3 bug) | none | ENTRY-GUI-AUDIO-20261217-ver2, ENTRY-QREXEC-20261217-ver | Gemini 4 Neon |
| F1, VMDATA: unbounded app menu icon storage in dom0 | AP | confirmed live on bare metal by both passes; `bug:mid` proposed, `bug:low` after verification; extends an earlier tracker note | `bug:low` | ENTRY-VMDATA-20261217, -ver | finding, live run: Claude Opus 5.5; verification, live rerun: Gemini 4 Neon |
| L1, VMDATA: a paranoid restore leaves `backup-restore-mgmt` | AP, duplicates | duplicate of QubesOS/qubes-issues#11358 (with #543, #1032) | `sec:low` as filed | same | Claude Opus 5.5; Gemini 4 Neon |
| N1, VMDATA: the boot-mode default user skips the `default_user` check | AP, qubesd note | non-security, with the verifier's missing `--` and uniqueness notes | none | same | same |
| Row 10 gap, VMDATA verifier: `check_with_netvm` lets the net qube of a networked audio qube break microphone attach and detach | AP | source reading, found by the verifier | `bug:low` | ENTRY-VMDATA-20261217-ver | Gemini 4 Neon |
| L2, ADMINAPI: a limited GUI domain reads a disposable template's private volume | AP, claims table | intended behaviour (#11414, #1033) | none | ENTRY-ADMINAPI-20261217, -ver | Claude Opus 5.5; Gemini 4 Neon |
| O2, ADMINAPI: `+` accepted in feature names on main | AP | confirmed with a unit check | `bug:low` | same | same |
| O3, ADMINAPI: a refused USB assignment stays in memory | AP | confirmed with a unit test on shipped modules | `bug:low` | same | same |
| LX-01, UPDATES: the netback race also in R4.3 kernel-612 | AP, claims table | refuted for Qubes routed net qubes (live, bare metal); holds only for L2-bridged 6.12 back ends, which went to the Xen security team as an addendum to the earlier report (22:41Z) | none for Qubes | ENTRY-UPDATES-20261217, -ver | finding (source and binary comparison): Claude Opus 5.5; refutation (live traces, delay arms): Gemini 4 Neon |
| N-01, UPDATES: kernel-612 lacks the xenbus early-hotplug deadlock fix | AP | confirmed by source reading | `bug:low` | same | same |
| UPDATES verifier notes (the reboot check omits kernel-612; the comparison script missed sound/xen) | AP, notes | non-security | none | ENTRY-UPDATES-20261217-ver | Gemini 4 Neon |
| L1, QREXEC: video companion keeps an unsupported webcam port name | AP, duplicates | duplicate of QubesOS/qubes-issues#11380 and QubesOS/qubes-video-companion#48 (advisory 61 item 7) | `bug:low` as filed | ENTRY-QREXEC-20261217, -ver | finding, harness: Claude Opus 5.5; verification, harness: Gemini 4 Neon |
| N1-N3, QREXEC (notification flood, Whonix rules without handler, icon-receiver DoS items) | AP, qrexec notes | known or no effect | none | same | same |
| QREXEC verifier extras (`qubes.PowerSupply` and `qubes.SetBrightness` clean; the anon-timezone note) | AP, qrexec notes | clean, not security | none | ENTRY-QREXEC-20261217-ver | Gemini 4 Neon |

"Checked and found clean" and "Not covered" on the AP come from the finders' INVENTORY.md and FINDINGS.md and the verifiers' coverage spot checks, per area.

## Model record

This lane: every step (evidence collection, fact checks against raw logs and sources, the audit page, advisory 92, the edits to the proof README, SUMMARY, the patch) by Claude Opus 5.5 (`anthropic/claude-opus-5-5`), with no refusal fallback. Council critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`), with a cut pass and a reader test in each round.

Wave lanes, assistant `message_end` events per model (counted from the transcripts on aws2; the finished lanes' counts are final):

| Lane | Models |
|---|---|
| ENTRY-QREXEC-20261217 | Claude Opus 5.5 77 |
| ENTRY-QREXEC-20261217-ver | Gemini 4 Neon 42 |
| ENTRY-GUI-AUDIO-20261217 | Claude Opus 5.5 196 |
| ENTRY-GUI-AUDIO-20261217-ver (superseded, not used) | Gemini 4 Neon 51, Gemini 4 Carbon 3, Claude Opus 5.5 10 (all 10 errors: 5 on ai-gateway-anthropic, 5 on anthropic; 1 Neon and 1 Carbon error) |
| ENTRY-GUI-AUDIO-20261217-ver2 | Gemini 4 Neon 34, no fallback |
| ENTRY-XEN-20261217 | Claude Opus 5.5 170 (1 error), Gemini 4 Neon 50 |
| ENTRY-XEN-20261217-ver (replaced) | Gemini 4 Neon 60, Gemini 4 Carbon 24, Claude Opus 5.5 via ai-gateway-anthropic 6 (1 blocked request at 21:13Z, then 5 messages 21:39-21:42Z that wrote its SUMMARY.md, verdicts.json and queue item and cleaned up) |
| ENTRY-XEN-20261217-ver2 | Claude Opus 5.5 66, no fallback (its own SUMMARY says 175; it counted another event type) |
| PRIORITY-ENTRY-XEN-F02-20261217 | Gemini 4 Neon 17 |
| ENTRY-XEN-F02-WRITER-20261217 | Claude Opus 5.5 102 |
| ENTRY-VMDATA-20261217 | Claude Opus 5.5 86 (1 error) |
| ENTRY-VMDATA-20261217-ver | Gemini 4 Neon 16 |
| ENTRY-ADMINAPI-20261217 | Claude Opus 5.5 98 (1 error) |
| ENTRY-ADMINAPI-20261217-ver | Gemini 4 Neon 36 |
| ENTRY-UPDATES-20261217 | Claude Opus 5.5 119 |
| ENTRY-UPDATES-20261217-ver | Gemini 4 Neon 65 |
| ENTRY-L1-WRITER-20261217 | Claude Opus 5.5 121 (1 error) |

Discrepancies a judge should know: the lanes' own counts differ from these (QREXEC finder 259 and 231, ADMINAPI finder 89 and 294, UPDATES finder 338 and 119) because they counted different event types. The SUMMARY of ENTRY-XEN-20261217-ver says one Claude turn "was declined (no output used)", but its transcript shows Claude Opus 5.5 writing that SUMMARY.md, verdicts.json and the held queue item from the Gemini results.

## Style and render checks

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`, on the final text:

- Audit page: 0 FAIL, 2 WARN. W11 on the Whonix sentence (`sdwdate.Connect`, `sdwdate.ConnectCheck`, `whonix.NewStatus`) and on the hypercall list in "Checked and found clean": both name the exact services and hypercalls a reader has to search for, and words would lose that.
- Advisory 92: 0 FAIL, 1 WARN. W5 "inherently" is inside the verbatim quote of the maintainer's comment on #11323 (checked against the comment: marmarek, 2 Dec 2026), so it stays.
- Proof README of FINDING-02: 0 FAIL, 0 WARN.
- `render_md.py --check`: 0 errors, 0 warnings on all three, run against the final base. All three were rendered and viewed at desktop and phone width, light and dark.

## Council (qubes-submission-council, critic GPT 6.3 Astra in every round)

| Round | Input | Result | Record |
|---|---|---|---|
| 1 | `docs.patch` (then the two prose pages) | clean: 30 cuts, 0 open reader points | `R/COUNCIL/FINDINGS-ENTRY-POINTS-20261217/round-1/` with SUMMARY.md and RESPONSES.md |
| 2 | `docs.patch` (the two prose pages after round 1) | clean: 53 cuts, 0 open reader points | `.../round-2/` |
| 3 | `docs-prose.patch`: the prose part of the final diff (audit page, advisory 92, proof README); the proof folder's logs and scripts are evidence and were not given to a cut pass | clean: 25 cuts, 0 open reader points | `.../round-3/` |

PLAN.md (lane dir) holds the plan and, at its end, the decisions taken after it. The delivered text is the round-3 cut text with the deviations that round-3/RESPONSES.md lists one by one. Five cuts were rejected: the boundary sentence of the security grounds, the panel-menu sentence, and three sentences that brought back double possessives (W12). "Live on" and "Another note:" were restored, as was the time qualifier of the 4.4 audio test, which a round-1 cut had removed. Two sentences were deleted: the process sentence of the lead and the Window Menu sentence of the clean list. No round 4 was run (`council.py` stops at 3).

## Owed or open

Nothing is owed from this lane. The orchestrator ruled out an advisory for FINDING-02, and advisory 92 covers L1. Only the publisher items above remain: the PNG capture, and keeping the F02 writer's duplicate folder and note unpublished.
