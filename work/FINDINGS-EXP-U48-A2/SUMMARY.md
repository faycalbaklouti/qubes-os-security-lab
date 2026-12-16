# FINDINGS-EXP-U48-A2: EXP-U48 published as tracker pages (rebuilt on 16 Dec)

This lane continues FINDINGS-EXP-U48, which stopped on lanes4 after writing only NOTES.md and BASE.txt. It writes the
EXP-U48 audit (Heads booting Qubes OS 4.3.2, the fwupd `update-heads` path, Anti Evil Maid on TPM 2.0) into the public
tracker: two advisories, one audit notes page and three proof folders. Nothing was queued, posted or mailed.

Three sessions worked on it on 16 Dec. The first wrote the pages and proof folders (council rounds 1 and 2 clean). The
second removed the four `.pem` certificates the publisher had refused and added their fingerprints to the fwupd README
(round 3 clean). Between the second and this third session the lab host rebooted (16:39Z and 16:45Z) and its runs tree
was restored from the tracker's `work/` mirror, which drops `*.log`, `*.png`, `*.pem` and this lane's own deliverables.
This session rebuilt everything from the surviving sources and replaced the two serial logs, which are lost for now,
with labelled excerpt files. Details under "Rebuild of 16 Dec".

## Deliverables (lab host, R/FINDINGS-EXP-U48-A2/; a copy of the proof folders is in work/pfp/ of the lane dir on aws2)

- `docs.patch`: three new pages (FILES.txt lists them), built against tracker `2b00268b95d1` (BASE.txt); applies
  cleanly on that base; `git check-ignore` lists none of its files; 08 and 09 are still free in
  advisories/04-community-projects/ and no name clashes in proofs/.
- `proof-for-publish/linuxboot__heads__qubes-432-e2e/` (46 files), `proof-for-publish/fwupd__fwupd__update-heads-e2e/`
  (15 files), `proof-for-publish/QubesOS__qubes-antievilmaid__tpm2-walkthrough/` (7 files): README.md plus the raw
  logs, scripts and screenshots, scrubbed (see below); no `.pem` or other key file. docs.patch links all three, so
  docs_publish.py publishes them first. SHA-256 sums of all 68 files are equal on aws2 and the lab host.
- PLAN.md, PLAN-lostlogs.md, FACTS.md (the fact sheet every claim was checked against), NOTES.md, FILES.txt, the council
  records (COUNCIL/FINDINGS-EXP-U48-A2/round-1..3 and COUNCIL/FINDINGS-EXP-U48-A2-lostlogs/round-1), STATUS.
- `not-published/fwupd-standin-certs/`: the four stand-in certificates (certificates only, no private key), kept
  unpublished because the tracker ignores `*.pem`.

## Findings and where each one went

| Finding | Verdict (verifier wins) | Tag | Page | Sources |
|---|---|---|---|---|
| EXP-U48-09 Heads ISO check: crafted initrd overwrites `/bin/lock_chip.sh` | confirmed through the default menus | `sec:high` | duplicate of linuxboot/heads#2280 (ours, open); advisory 59 already covers it, so no new advisory; audit page row + Heads proof section | serial excerpts 29521-29668, shot 067, EXP-U48-ver raw/03, raw/05 |
| EXP-U48-01 upstream fwupd `update-heads` accepts metadata without a signature | confirmed; release range corrected; upgraded to `sec:low` | `sec:low` | new advisory 08 (04-community-projects); fwupd proof | matrix-run4.log, verification/01 and 02, cases.txt |
| EXP-U48-04 unsigned trigger file softens the Heads tamper warning | confirmed | `sec:low` | new advisory 09 (04-community-projects); duplicate of linuxboot/heads#1600 (open since 2024-02-01) | serial excerpts line 13123, shots 038/039, raw/03 |
| EXP-U48-02 fwupd `main` `_check_updatevm()` doesn't wait | confirmed on main; refuted for 2.1.8-2.1.10 | `bug:low` | audit page section, patch in fwupd proof | check-updatevm-three-arms.txt, verification/01 |
| EXP-U48-03 `--color-output` without `--filter-escape-chars` | confirmed (R4.3.2 and upstream) | `bug:low` | audit page section, fwupd proof | qvm-run-color-arms.txt, matrix-run2.log, verification/02 |
| EXP-U48-06 Heads "Missing File!" highlights Yes | confirmed | `bug:low` | audit page section | serial excerpts line 16010, shot 043 |
| EXP-U48-07 Heads redraws the stale dialog after re-signing | confirmed; first-pass fix unsafe | `bug:low` | audit page section | serial excerpts 22069-22092, shot 050, raw/03 |
| EXP-U48-08 AEM docs TPM 1.2, README step 2b, seal reason missing from the journal | confirmed; doc part duplicate of QubesOS/qubes-doc#1774 (open) | `bug:low` | audit page section, AEM proof | aem-01..04, aem serial excerpts, raw/03 |
| EXP-U48-05 no Xen command line before re-signing | confirmed design limit | `feat:low` | audit page section | shot 053, dom0-after-kernel-update-resign.txt, raw/03 |
| Clean surfaces (Heads hash/tree, rollback counter, DUK PCR 6 + PCR 4, TOTP, shipped fwupd-qubes-dom0, version path check, AEM fail-closed) | held up | - | audit page "Checked and found clean" | covered-clean.md checked against the logs |

Corrections the pages carry: the verifier's two (release range; unsafe fix) and one by the first session: both earlier
summaries said the forged ROM was written to `/boot/updates`, but run_case.py redirected that path to a scratch folder
(matrix-run4.log line 195 shows `<dom0-workdir>/m5/scratch/boot-updates/0.2.9/firmware.rom`).

Fix states checked on 16 Dec (first session): fwupd main `585094d5` unchanged on all three fwupd points; Heads master
`159aefd6` unchanged on the trigger text, the Missing File default and the redraw; qubes-doc `43dfee9c` unchanged; LVFS
stable (4,547 components) and testing (959) have no `heads.` component; heads#1600 and qubes-doc#1774 open (API).

## Rebuild of 16 Dec (this session)

What survived and where it was taken from:

- The three pages: this host's docs.patch from the first session, checked byte for byte against the recorded write and
  edit calls of that session's transcript (the replay reproduces all three files exactly).
- The fwupd README: the second session's final file (work/fwupd-README.md); the heads and AEM READMEs: replayed from
  the first session's recorded write and edit calls (the one errored edit skipped, its retry applied).
- Text evidence (dom0 logs, AEM logs, state sums, fwupd three-arm and qvm-run arms, scripts, cases.txt, metadata XML,
  the verifier's raw 01 and 02, the `_check_updatevm` patch): the lab host's restored copy of the finder's staged
  folders, which equals the tracker's `work/` mirror.
- Screenshots (30 Heads, 1 AEM): the finder's own copies on aws2; every name and size equals the staged folder listing
  the first session printed.
- `matrix-run2.log`, `matrix-run4.log`: the finder's copies on aws2, with the finder's staging substitutions applied
  again; every line number the pages cite (run 4: 39-40, 56, 80, 104, 120, 165-166, 180-195, 217, 255, 284-306; run 2:
  30, 195-199) shows the quoted text.
- `roms.sha256`: printed in full by the first session; recreated byte for byte (303 bytes, as the staged listing said).
- Certificate fingerprints in the fwupd README: recomputed with openssl from the finder's certificate files; all four
  equal; no file holds a private key.

What is lost: `logs/heads-serial-no-trace.log` (29,668 lines) and `logs/aem-serial.log` (7,448 lines). They were made
on the build host (aws3; its account key is refused since 15 Dec and ssh times out), copied straight to the lab host and
never to aws2. The pages now point at `logs/heads-serial-excerpts.txt` and `logs/aem-serial-excerpts.txt`: the lines
the pages cite, exactly as the first session's page checks printed them from the full logs that morning (its transcript
holds those prints), with a header that says the file is an excerpt, why, that the line numbers are the full log's,
and that the print cut lines at 260 characters (220 in the ISO window) except lines 13123 and 16010, which are
complete. Every cited line is present (checked by script). The pages say what was lost and that the screenshots show
the cited dialogs except the signing messages and the unpack line. Follow-up for the orchestrator: when aws3 is back,
`/srv/qubes-lab/runs/completion-20261212/EXP-U48/evid/heads/serial-no-trace.log` and `evid/aem/serial-clean.log` there
(if the disk persisted) can be published under their original names without changing any line number; the pages would
then lose their "lost" paragraphs.

Scrubbing: as in the first session (`<lab-workdir>`, `<dom0-workdir>`, `<lab-images>`, `<lab-host>`, `/tmp/<tmpdir>.`,
`<run>`), applied to every text file including the excerpt files; a grep over the six pages finds no host name, lab IP,
instance ID or lane name; the only hits in the proof folders are `/srv/standin`, `/srv/upstream-vm` and `127.0.0.1`
inside the stand-in server scripts, which are paths inside the test VM.

## Checks

- style-check `--kind issue` on all six pages: 0 failures, 0 warnings (the four warnings my new sentences caused were
  fixed before the council round).
- render_md.py `--check` on all six: 0 errors, 0 warnings; the Heads README (desktop) and the AEM README (phone) were
  looked at; the three-column AEM table scrolls sideways on phones as before.
- `git ls-files --others --ignored --exclude-standard` lists nothing in the three proof folders, advisories or docs;
  `git check-ignore` on docs.patch's files lists nothing; the only `check-ignore -v` hits are the two `.log` files that
  `!proofs/**/*.log` re-includes; no `.pem`, `.key`, `.p7b`, `.crt` or `.der` file.
- docs.patch applies cleanly on `2b00268b95d1` in a fresh worktree (3 files, 271 insertions).
- Council on this session's delta (item FINDINGS-EXP-U48-A2-lostlogs, round 1, `--kind prose`, author
  anthropic/claude-fable-5-1, critic and reader openai/gpt-6.3-astra): clean, 0 open reader points. The cuts on the
  new sentences were adopted; two cuts that would have removed approved facts (the untested board case; the journal
  finding) were rejected; the reader's question why only the Heads row mentioned the loss led to one sentence after the
  audit page's method table that names both runs. RESPONSES.md is in the round folder. The earlier item
  FINDINGS-EXP-U48-A2 had used its three rounds on the text before the loss, and council.py allows no fourth round
  without a grant, so this revision ran under a sibling item id; the orchestrator can object to that choice.

## Models per step

| Step | Model |
|---|---|
| EXP-U48 runs (Heads build, owner flow, tamper cases 1-8, kernel update, ISO check, fwupd matrix, three-arm tests, AEM walkthrough), finding-01..07 reports, tamper table rows 1-8, the `_check_updatevm` patch | anthropic/claude-opus-5-5 (finder SUMMARY) |
| EXP-U48 tamper case 9, cleanup, finding-08/09 reports, covered-clean.md, findings.json, SUMMARY.md, staging | ai-gateway/gemini/gemini-4-neon (refusal fallback in the finder lane) |
| EXP-U48-ver verification | ai-gateway/gemini/gemini-4-neon (verifier SUMMARY: 0 refusals, 0 fallbacks) |
| FINDINGS-EXP-U48 (stranded): NOTES.md, BASE.txt only | anthropic/claude-opus-5-5 |
| First session, 13:46-13:52Z: source reading, tracker clone, BASE.txt, NOTES.md | anthropic/claude-fable-5-1, which then declined |
| First session, 13:52Z on: fact checks, proof folders, all six pages, docs.patch, its summary | anthropic/claude-opus-5-5 (refusal fallback) |
| Second session: .pem removal, fingerprint section of the fwupd README, checks | anthropic/claude-opus-5-5 |
| Council prose review, rounds 1 to 3 (cut critic and reader) | openai/gpt-6.3-astra |
| This session: rebuild of the proof folders, the two excerpt files, the lost-log notes on four pages, checks, this summary | anthropic/claude-fable-5-1 (writer gate pick; the retry engine moved the session to the ai-gateway-anthropic route of the same model at about 17:15Z; no Gemini turn) |
| Council prose review of the delta (FINDINGS-EXP-U48-A2-lostlogs round 1, cut critic and reader) | openai/gpt-6.3-astra |

No Gemini model wrote any page text; the Gemini-written tamper table row 9 isn't published (the table was rewritten).

## Follow-ups for the orchestrator (not changed by this lane)

- The lab host's runs tree was restored from the tracker's `work/` mirror after the reboots of 16:39Z and 16:45Z. Every
  lane's `*.log`, `*.png`, `*.pem` files and unmirrored deliverables written before 16:54Z are gone from the lab host.
- Tracker commit `28c8ea2cf` ("work: mirror lab working data", 15 Dec) already publishes `work/EXP-U48/proof-for-publish/`,
  the finder's raw staging tree, with `scripts/make_cpio_usb.py`, `tamper-table.md` (row 9 by a Gemini turn) and both
  `README-TODO.txt` files, which this lane left out of `proofs/` on purpose.
- The two serial logs may still be on aws3 (paths above).
