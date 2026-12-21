# DOCS-PROOF-X0020-20261221: proof page for the Xen PAE PDPT read

The tracker has a new proof page for the Xen per-file review finding X44-0020-01, merged with its variant V-002-01: `proofs/xenproject__xen__pae-pdpt-page-overrun/README.md`. The four PAE test logs it quotes ship with it, because they aren't in the tracker anywhere else. Everything is in `docs.patch` against base `6395a7678ea9f858fbbacefe4b89eefb7089a2fe` (BASE.txt). It applies cleanly there and on GitHub main `5b54687a32004d601eb13208aa6fb8cfdfdca12f` (both checked with `git apply --cached --check`). Nothing was committed, pushed or posted.

## Files (FILES.txt)

| File | What it is |
|---|---|
| `README.md` | The new proof page: lead (what breaks, who can trigger it on Qubes OS, what was and wasn't shown, no fix yet), Results (five-arm table and one fold with the decisive log lines), Test setup, Why it happens, Affected versions, Not tested, Steps and models (table in a fold), disclosure sentence |
| `logs/run1/pae-l3-run1.log` | Copy of `R/XL-003/logs/run1/xl003-pae-l3-run1.log` (boot 1) |
| `logs/run1/pae-l3-smoke.log` | Copy of `R/XL-003/logs/run1/xl003-pae-l3-smoke.log` (trial run, boot 1) |
| `logs/run2/pae-l3-run2.log` | Copy of `R/XL-003/logs/run2/xl003-pae-l3-run2.log` (boot 2) |
| `logs/run3/pae-l3-run3.log` | Copy of `R/XL-003/logs/run3/xl003-pae-l3-run3.log` (boot 3) |

The log copies differ from the lab files in five lines each (10, 12, 18, 20, 24), and the page says so. The replacements are `xl003-` to nothing, `/root/xl003/` to `/root/test/`, and `XL-003 X44-0020-01 / V-002-01: ` to nothing. A grep of the published copies for `xl003|XL-003|X44|V-002|e2e-|aws|ip-10|qubes-lab|/srv` finds nothing. Line endings are kept: the console lines end in CRLF as captured, and `.gitattributes` has no eol rule for them.

## Where this differs from the brief, and why

- **The decisive lines can't come from `work/XL-003/`.** The brief asked for them byte for byte from the mirrored log files under `work/XL-003/` at a fixed commit, with the full logs linked there. Those files are in the tracker at no commit. `.gitignore` line 14 ignores `*.log`, and only `proofs/**/*.log` is re-included (line 31). `ops/tools/work_mirror.py` copies only the extensions in its `TEXT` list, which has no `.console`, `.stream` or `.xl-dmesg`. `work/XL-003/logs/` holds only the X44-0011-02 IRQ dumps.
- **So the logs ship in the page's own folder.** The page publishes the four PAE logs in `logs/`, as most `proofs/xenproject__xen__*` folders do. The fold quotes the published boot 1 log byte for byte: lines 1-2 and 22-34. The serial CR line endings aren't carried into Markdown. The lines are equal to the lab original too, except line 24, the scrubbed title line.
- **Links:** the logs are linked relatively, so they resolve at the commit that publishes them. The lab notes (`work/XL-003/LAB.md`) are linked at the fixed commit `5b54687a3200`, which is on GitHub main.
- **No test program or dom0 script on the page.** The fact sheet's "How to check a fix" says "The test program and its dom0 script go on the proof page". This brief says to leave out code that reproduces the bug, so neither is on the page or in the folder. For the record, the tracker mirror has the dom0 and lab scripts under `work/XL-003/scripts/`, but not the XTF test sources (only `scripts/xtf-tests/XTF-COMMIT`).
- **Logs not published:**
  - The serial log `com1-boot.log` holds SSH host-key fingerprints and the dom0 disk's LUKS UUID.
  - `lab-boot-1.log` holds the lab host's private host name.
  - The boot logs and `.stream` transcripts mix in the other finding and our lane name.
  - The facts only those files hold come from the linked lab notes (next section).

## Facts corrected or added, with sources

| Fact on the page | Source |
|---|---|
| Upstream staging is now `28bd01fa26a3` (21 Dec, 10:20 +0100), not the judge's `4d908c5ec815`. Its four new commits don't touch the walker. The macro (`guest_pt.h` line 174) and the unbounded read (`guest_walk.c` line 229) are unchanged | `git ls-remote https://xenbits.xen.org/git-http/xen.git` and a shallow fetch, 21 Dec about 11:00Z |
| stable-4.20 `fd2ecf4e2b7b` and stable-4.21 `5304bfb1577b` checked at today's heads (the fact sheet used an 11 Dec copy): same macro, unbounded read at `guest_walk.c` line 225 | Blob-less depth-1 fetch of those heads |
| master `4d908c5ec815`, stable-4.22 `59e7e3917930` and stable-4.19 `f671f965a517` are the heads the judge checked | Same `ls-remote`, same fetch |
| qubes-vmm-xen main `9b0525df4bcc` and release4.3 `60777e871b5a` unchanged. No patch there mentions `guest_l3_table_offset` or `guest_walk`. QubesOS/xen dev-qubes still has the macro at line 174 | The lab host's clones, fetched 10:30Z |
| All four runs, the boot 1 trial run included, printed the same five arm lines. LAB.md says this only for the poll lines of the trial run | `logs/run1/pae-l3-smoke.log` lines 26-34 |

I didn't use xenbits gitweb: it now shows a bot check, so I used git over smart HTTP instead.

## Not verified here (kept from the records)

- **From the lab notes, not from a published log:**
  - KSM off on the KVM host.
  - The Xen banner `debug=n`.
  - The CPU model.
  - The order-1 allocation.
  - The page links the notes at `5b54687a3200`.
- **From the judge's fact sheet, not re-checked:**
  - "Releases 4.19.6, 4.22.0 and 4.22.1 have the code".
  - The macro history (since 2008, commit `c7b0916019`).
  - "No XSA covers it".
  - The Qubes OS defaults: PAE CPU flag, `CONFIG_COMPAT`, HAP.
- **R4.3:** the code is the same, but it wasn't booted. The page says so.

## Duplicates

None. I checked:

- The tracker at the base: `proofs/`, `advisories/`, `advisories/retracted/`, `docs/submissions.md`.
- GitHub main since the base: two commits, an ops sync and a work mirror.
- The JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs.
- The GITHUB-SNAPSHOT index (taken 10:52Z).

None of them has a page or item for this finding.

## Checks

- **style-check** (`--kind issue --repo faycalbaklouti/qubes-os-security-lab`) on the final README: 0 failures, 0 warnings. My answers to the INFO prompts:
  - S2, line 3 ("A guest kernel in 32-bit PAE mode"): seven words, and the subject is the attacker, so I kept it.
  - W3 "have no fix": the brief's own words.
  - W7 "It", line 78: refers to "The walk", the previous main clause.
  - S2, line 80: a short subject before a colon list.
  - W3 "did every step": the standard disclosure sentence.
- **style-check on earlier drafts:**
  - 20 `model-name` FAILs on the visible model table. Fixed by folding the table, as the sibling page `pt-irq-device-intx-bounds` does (the checker skips folds).
  - One S6/W12 WARN on a sentence the splitter read across "P2M.", which I rewrote.
  - One W11 WARN on a sentence with six branch hashes. The hashes moved into the versions table.
- **`render_md.py --check`:** 0 errors, 0 warnings.
- **`renders/` on the lab host:**
  - `README-after-desktop-light.png`, `README-after-phone-light.png` and `README-after-desktop-light-folds-open.png`, from the final text.
  - The README is a new file, so there is no before (`README-before.txt` says so).
  - The four logs are plain text and have no render.
- **Renders I looked at:** desktop and phone, light and dark, folds closed and open.
  - The results table and the versions table both scrolled sideways on the phone in earlier drafts. I redesigned them until they fit 390 px.
  - The fold's code lines still scroll inside their code block, because they are log lines and can't be wrapped.
  - The council's round-2 cut broke the lab-notes link. I repaired it and checked the HTML anchor.
- **Internal names in the README:** none in the visible text. The only internal name is `XL-003` inside the lab-notes URL path (`work/XL-003/LAB.md`), which can't change without moving the tracker's work folder.

## Council

| Round | Critic (both passes) | Result | Responses |
|---|---|---|---|
| 1 | openai/gpt-6.3-astra | clean, 0 open reader points, 16 cuts | 13 accepted, 3 accepted in part (`Xen:` H1 prefix kept, "no fix yet", "No fixed build exists"). Four skimmed sentences kept as required facts, three deleted. The HVM/PVH question is answered in the fold |
| 2 | openai/gpt-6.3-astra | clean, 0 open reader points, 7 cuts | All 7 accepted. The broken link in cut 5 was repaired. The disposable-name remark was rejected (Qubes default names) |
| 3 | openai/gpt-6.3-astra | clean, 0 open reader points, 7 cuts | None taken. Round 3 is the last round, so the reviewed input ships byte for byte: `docs.patch` equals `round-3/inputs/docs.patch`, sha256 `ce3f8de116c1370f...`. Cut 2 would also add a [high] W12 warning. The reader's checks (page adjacency, every default qube, upstream status) are answered from the lab notes and the fact sheet |

Records are in `/srv/lanes/council/DOCS-PROOF-X0020-20261221/` on aws2 and in `COUNCIL/DOCS-PROOF-X0020-20261221/` on the lab host. Each round has its own RESPONSES.md.

## Models

| Step | Model |
|---|---|
| This lane, every step: reading the records, transcript model counts, the upstream re-check, the log copies and scrub, PLAN.md, README.md, renders, checks, RESPONSES.md, this summary | anthropic/claude-opus-5-5. All 94 assistant messages in `out.jsonl` were on it when I counted at delivery, with no fallback. The writer gate picked it because Fable 5.2 wasn't available at the start (`family.note`) |
| Council critic, rounds 1 to 3 (cut and reader passes) | openai/gpt-6.3-astra |
| Steps shown in the page's model table | From the lane records, checked against each lane's transcript (assistant `message_end` events) |

The page's model table follows the judge's table:

- **Finding:** Gemini 4 Neon, 38 messages.
- **Verification:** Claude Opus 5.5 57, then Gemini 4 Neon 58, then Gemini 4 Carbon 8.
- **Second verification:** Claude Opus 5.5, 127.
- **Lab test:** Claude Opus 5.5, plus Gemini 4 Neon and Gemini 4 Carbon in messages 20-39 of attempt 3. Those turns read the inputs and the source, and Carbon closed "Plan smallest test per lead".
- **Triage:** Claude Opus 5.5 for setup, then Gemini 4 Neon 21 for the real work.
- **Triage review:** Gemini 4 Neon, 29.
- **Judge:** Claude Opus 5.5, 65.

Two records differ from the transcripts:

- XV-002B's own SUMMARY says 447 assistant messages, while its transcript has 127 assistant `message_end` events. Both are all Claude Opus 5.5, and the page gives no counts.
- XL-003's own SUMMARY credits the test plan to Opus. The transcript shows the Gemini turns planning first, so the page follows the judge.

A later 12-message Gemini 4 Neon run in XL-003 only reformatted three heading lines of LAB.md and rewrote STATUS. Gemini 4 Neon is already named in the lab row.

No step was checked by a person.

## Follow-up for the orchestrator

- **Work mirror:** it can't carry a lane's `.log` files (tracker `.gitignore`) or its `.console`, `.stream` and `.xl-dmesg` files (the `work_mirror.py` `TEXT` list). A proof page that needs lane logs has to ship them itself, unless those rules change.
- **Publishing:** apply `docs.patch` as it is (five new files). The logs must keep their bytes.

## Skills

skills loaded: clear-human-communication, qubes-description-quality, qubes-code-quality (with `references/repos/xen.md`), qubes-submission-council 2026-12-21T10:47Z (NOTES.md). No context compaction happened in this lane.
