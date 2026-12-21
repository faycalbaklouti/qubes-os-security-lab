# DOCS-ADV67-RECHECK-20261221: summary

Result: advisory 67 now shows the 21 December recheck facts, each with commit links: which `xenvbd` commit each Qubes Windows Tools release ships, that both have the flaw in their source, and that only 4.3.0-1 was tested. `docs.patch` (one file, 36 insertions, 8 deletions) applies cleanly to the base `eed12416` and to the lab checkout's HEAD `5c9e04bb` (checked with `git apply --cached --check`). Nothing was pushed, posted or published.

## Changed file

`advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md`

- Intro: the second paragraph (about 170 words) is split at its existing sentence boundaries into three. 4.3.0-1 is now named as the R4.3 `current-testing` package. Two new sentences say that 4.2.2-1, the newest release in R4.3 `current`, comes from older source with the same flaw and wasn't tested.
- Summary table: "Affected versions" is rewritten (see the facts below). "Fix" now reads "None upstream or in Qubes OS on 21 December 2026." "Upstream" now reads "Neither report had a reply by 21 December."
- "Am I affected?", step 2: the <public-ip> bullet says the 4.2.2-1 driver reports the same version, tells the reader to treat the qube as affected either way, and points to the hashes. The next bullet loses two sentences, one now wrong and one ambiguous.
- New section "Affected shipped packages", in the form advisories 04, 05 and 06 of folder 02 already use. It has a two-row table (commit link and result per release), one paragraph on the pin history with GitHub tree links, and the two SHA-256 hashes with the `Get-FileHash` command.
- "What goes wrong": the lead links `df4cd2c55715` and dates the check. "The pinned commit has the same code" now names `db1af4dede92`. A new paragraph says how `054c2e534d01` differs in steps 1 and 2, with two line links.
- "Models used": one sentence added for this update.

Everything else is byte for byte as before, including the verbatim log block.

## Facts corrected or added, with sources

| Was on the page | Now | Source |
|---|---|---|
| "which commit version <version> was built from wasn't checked" | 4.3.0-1 is built from `db1af4dede92` | Pin history of qubes-vmm-xen-windows-pvdrivers: `db1af4dede92` since e84be89 (18 Aug 2026), through v4.2.1 `b3a10ee` (8 Dec 2026), which `release4.3`, `main` and `master` all point to. The `xenvbd.sys` in the published 4.3.0-1 RPM has sha256 `ab8487bf…`, the tested file. FACTS-55.final.md and the proof README say the same. |
| "This audit didn't read the source of other releases." | The source of 4.2.2-1 (`054c2e534d01`) has the same flaw, with two differences, and that release wasn't tested | RECHECK item 55 and FACTS-55 (version picture), plus this lane's reading of `054c2e534d01`: `frontend.c:1837` (re-read while Active), `:857` (zero only logs), `ring.c:757-763` (unconverted, live `SectorSize`), `target.c:241` (extent only), `adapter.c:1622` (blob identical to `db1af4dede92`) |
| "The current Qubes PV driver package pins … `db1af4dede92`" | Says which release pins what. "Current" was ambiguous, because R4.3 `current` ships 4.2.2-1 on `054c2e534d01`. | Pin `054c2e534d01` from 1ad9328 (7 Mar 2025) until e8097df (15 Apr 2026); tag `R4.3.0` = `388c821c173f` (version 4.2.0). The installer's `R4.3.0` tag = v4.2.2-1 (20 Nov 2025). |
| R4.4 not mentioned | The R4.4 development branch pins `db1af4dede92` | The `main` branch = `b3a10ee`; RECHECK item 55 says "R4.4 (main) not fixed" |
| "(checked on 15 December 2026)" | Master still `df4cd2c55715` on 21 December 2026 | `git ls-remote` of xenbits xenvbd.git, 21 Dec |
| "Version <version> … Qubes Windows Tools 4.3.0-1 ships it. The qube is affected." | Both 4.3.0-1 and 4.2.2-1 install a `xenvbd.sys` of version <version>, but different files, so the version doesn't tell them apart | New, from this lane: both RPMs downloaded from yum.qubes-os.org on 21 Dec and unpacked (ISO, bundle, `installer.msi`, cabinet). 4.2.2-1: sha256 `2630fc97…`, 105992 bytes. 4.3.0-1: sha256 `ab8487bf…`, 105592 bytes. |
| (none) | The 4.2.2-1 driver contains log messages found in `054c2e534d01` but not `db1af4dede92` | `strings` on the 4.2.2-1 file: "Target[%d] : Invalid SectorSize!" and "xenvbd\|__ReadDiskInfo:". `git grep` at every pin shows only `054c2e534d01` has both. |
| "Fix: None upstream." | None upstream or in Qubes OS on 21 December 2026 | RECHECK item 55 (R4.3 and R4.4 not fixed); R4.3 repositories on 21 Dec: `current` 4.2.0-1 to 4.2.2-1, `current-testing` adds 4.3.0-1, `security-testing` none, no r4.4 tree |
| "Neither report has a reply yet." | "had a reply by 21 December" | win-pv-devel December archive (msg00083 has no follow-up); GitHub API for qubes-issues#11420: 0 comments, labels by andrewdavidwong on 17 Dec |

REVIEW.md (item 55) calls 4.2.2-1 "affected". FACTS-55 removed that as unproven, and the page follows FACTS-55: same flaw in the source, not tested, so whether it leaks the same way is unknown. The sentence on qubes-issues#11361 is still correct: marmarek closed it on 11 Dec with "Batch hypercall series is in process of upstreaming, we'll update once it's fully there", and the pins haven't changed since.

## What I couldn't verify

- The xenbits gitweb links (three commit pages and two line links at `054c2e534d01`). xenbits uses Anubis bot protection: `curl` gets the challenge page (HTTP 200, so a status check proves nothing), and the render tool's headless Chromium gets "Access Denied". So I checked the commits and line numbers in a git clone of the same repository (`pvdrivers/win/xenvbd.git`). The URLs use gitweb's standard form, the same form the planned #11420 body already uses. A judge with a normal browser may want to open them once. The two GitHub tree links returned 200 with real content.
- Which exact PV driver commit each Windows tools build used: there is no build record. It follows from the pin history and the release dates, and the strings in the shipped files back it up. The page states that evidence and claims no more. The council reader asked about exactly this in all three rounds, and RESPONSES.md answers it.
- Whether 4.2.2-1 leaks memory the same way: not tested, unchanged scope. The page says "unknown". A run of QWT 4.2.2-1 on the same setup would settle it (PRIORITY.md, item 55).
- The 4.2.2-1 hash is that of the file in the package, not of an installed copy. For 4.3.0-1, the package file and the installed, tested file have the same hash, so the installer copies it unchanged.

## Checks

- `render_md.py` before: 0 errors, 1 warning. After: 0 errors, 2 warnings. Both warnings measure raw link markdown in table cells: `[win-pv-devel](…)` on line 11, which was already there, and ``[`db1af4dede92`](…)`` on line 57, which is new. The rendered cells show 12-character link text, and the phone screenshots show no sideways scroll. Fixed during the pass: a three-column version of the new table overflowed on the phone, so it became two columns with the commit first. A 461-character table row was shortened.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: final 0 failures, 1 warning. The WARN is S6 on line 121, the "Models used" sentence, unchanged from the published page, which has the same WARN. It lists the models per step in one disclosure sentence, as the page format requires. Fixed along the way: a FAIL "public IP address '<public-ip>'" (a false positive; fixed by writing "version <version>") and two W11 warnings in the pin paragraph. The remaining `[low]` INFO items fit their rules: S3 passives with the topic as subject, W7 "It" for the previous main clause, and W3 on line 117, which was already there. Full output: `style-check.txt`, `render-check.txt`.
- Renders in `renders/`: before and after desktop light, before and after phone light, and after desktop and phone dark. I looked at desktop and phone, light and dark. The page has no `<details>` folds.

## Council

`PLAN.md` lists options A, B and C and chose B, with the tracker's own convention as evidence. Three prose rounds ran on `docs.patch`, each with FACTS.md and four screenshots as context. Records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/DOCS-ADV67-RECHECK-20261221/round-{1,2,3}/` (SUMMARY.md, RESPONSES.md, cut and reader answers).

| Round | Result | Cuts | Decision |
|---|---|---|---|
| 1 | clean | 15 | 8 taken (1 in part), 1 rewritten more precisely after the reader's question, 6 rejected (5 unchanged sentences, 1 heavy subject) |
| 2 | clean | 13 | 5 taken as given, 1 in part, 7 rejected; one edit to keep the table rows parallel, reviewed in round 3 |
| 3 | clean | 9 | 2 taken as given, 7 rejected; final text = round-3 input plus those 2 cuts, so no unreviewed wording |

In every round the cut critic and the reader were GPT 6.3 Astra, and the diff size stayed at 36 insertions and 8 deletions.

## Models (from the transcripts)

| Step | Model |
|---|---|
| Source checks (xenvbd at three commits), packaging history, package unpacking, list and GitHub state | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 99 of 99 assistant messages in this lane; Fable 5.2 was unavailable at lane start, per family.note) |
| Text of the update | Claude Opus 5.5 |
| Prose council, rounds 1 to 3 (cut critic and reader) | GPT 6.3 Astra (`openai/gpt-6.3-astra`; council.py runs critics with `--no-model-fallback` and counts an answer only when every message came from that model) |

The page's disclosure line: "Update of 21 December 2026: source and package checks and text by Claude Opus 5.5, review by GPT 6.3 Astra."

## For the #11420 edit (queue item XEN-QI-55-edit, lane XEN-QI-W-55)

The planned body cites this page for the version facts. Each is now on it:

- 4.3.0-1 built from `db1af4dede92`: the "Affected shipped packages" table and paragraph.
- The R4.4 development branch pins `db1af4dede92`: that paragraph and the "Affected versions" row.
- 4.2.2-1 in `current` uses `054c2e534d01`, whose source also re-reads the sector size while the disk is connected: the table, the paragraph, and the new paragraph in "What goes wrong" (with the `frontend.c#l1837` link).
- No reply by 21 December: the "Upstream" row. Master is `df4cd2c55715` on 21 December: the "What goes wrong" lead. The commit's own date (11 Nov) is on the linked xenbits commit page, not in the page text.

Once the publisher applies `docs.patch`, the issue lane only needs the new advisory permalink in `planned/body.md` (its notes, hold-fix attempt 3). One suggestion for that lane, outside this one's scope: its release line says "xenvbd version <version>", and 4.2.2-1 reports the same version.

## Follow-ups (other pages, not changed here)

- `README.md` line 184 and `advisories/02-outside-threat-model-worth-fixing/README.md` line 44 mention only 4.3.0-1. They aren't wrong. The next docs refresh could add that 4.2.2-1 in `current` has the flaw in its source.
- No proof folder is needed. Every new fact comes from public sources (xenbits git, the two GitHub repositories, the yum.qubes-os.org packages). NOTES.md lists how each was checked.

## Files in this lane dir

`docs.patch`, `BASE.txt`, `FILES.txt`, `renders/`, `SUMMARY.md`, `NOTES.md`, `PLAN.md`, `FACTS.md`, `style-check.txt`, `render-check.txt`, `STATUS`.
