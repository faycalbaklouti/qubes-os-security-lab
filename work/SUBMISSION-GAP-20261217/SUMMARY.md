# SUBMISSION-GAP-20261217: summary

Done. TABLE.md records where each of 98 security findings stands, with the verdict behind each kind and the link or reason for each status. briefs/ holds five writer-lane briefs for the open items. Nothing was posted, mailed, pushed or queued, no queue item was changed, no subagent was started, and nothing went to Matrix.

## Result

| Status | Findings |
|---|---|
| Open, brief written | 5: EXP-U49-02 (zpool import), EXP-U50-01 (#6768 comment), EXP-U39-09 (Xen MSI-X stale entry), EXP-U48-01 (fwupd jcat PR), S16 (split-gpg #11398 PR) |
| Held | 12: three Xen mails held by the user's 15 Dec pause; the igb RFC waiting for a mail judge; five community issues waiting for their judge; SecureDrop and SeaBIOS, blocked by Claude declines; the forum guide, which needs the user |
| Submitted, still open upstream | 54 |
| Mailed as security reports on 10 to 12 Dec | 13 |
| Fixed, closed or already reported upstream | 14 |

Declined by Claude's cyber safeguards and still blocking: D1 SecureDrop report, D2 SeaBIOS report, and the body rewrites of qubes-issues#11363, #11413, #11325 and linuxboot/heads#2280 (D3 to D6). D7 (#11362, not security), D8 (EXP-U50 tracker pages) and D9 (QEMU reproducer) are listed too.

## Briefs

| Brief | Suggested lane | Starts when |
|---|---|---|
| briefs/EXP-U49-02.md | EXP-U49-02-FABLE-A2 | now; its queue items wait for the pause release |
| briefs/EXP-U50-01.md | EXP-U50-01-FABLE-R6 | after the orchestrator writes GRANT-ROUND-6 |
| briefs/EXP-U39-09.md | EXP-U39-09-COUNCIL | now |
| briefs/EXP-U48-01.md | EXP-U48-01-FABLE | now |
| briefs/S16-split-gpg-11398.md | SPLIT-GPG-11398-PR | now; its queue item waits for the pause release |

Each brief names its evidence, the channel and the duplicate search to run first. They follow the SEC-WRITER template (tracker ops/tools/SEC-WRITER.template.md) with the writer rules of 15 and 16 Dec.

## Sources and checks

- GitHub: tracker docs/submissions.md (16 Dec 21:03 UTC) and GITHUB-SNAPSHOT (16 Dec 23:32 UTC). All 77 of our GitHub items cited in TABLE.md are in one of them, with matching titles and tags. The other 7 references are items by others, taken from queue records and the snapshot's linked items.
- Mail: ACTIONS.md (lane copy of 17 Dec 00:15 UTC). The win-pv-devel December archive shows the xenvbd report. The virglrenderer-devel archive has no posts after September 2026. The lore links come from SEC-SEND's checks of 13 Dec and weren't fetched again.
- Queue: a full index of JUDGE-QUEUE (668 items: 428 done, 238 held, 2 open) with the held reasons of every item that names a sec tag.
- Lanes: SEC-SEND, SEC-KIND-SWEEP-20261214, SEC-KIND-XFAM, SEC-GROUNDS-20261214, PRIORITY-REJUDGE-20261215 and the per-item PRIORITY lanes, the EXP-U30 to EXP-U66 finders and verifiers, COMMUNITY-SEC-DRAFT, XEN-KITS-PUBLIC, EXP-U39-XEN-FABLE, JQ-MAIL-XEN-U39-R, QSTUB02-REPRO, REV-1041-BEN and the writer lanes named in the tables.
- Advisories: every advisory folder, scanned for sec tags and Upstream lines. All 13 advisories of the mechanical list are mapped at the end of the Not counted section.

## Style check

`style-check --kind issue` on TABLE.md and each brief: 0 table errors (all 9 tables in TABLE.md have the same column count in every row). It also reports FAILs of four classes: disclosure, model-name, internal (lane IDs, lab host names, paths, queue vocabulary) and run ID. The checker is built for texts sent to upstream projects. These files are internal records that must name lanes, hosts and models for the orchestrator and the writer lanes, and none of them is posted, so those FAILs are expected and stay. The one FAIL of another class (an unfilled-looking placeholder in briefs/EXP-U50-01.md) is fixed.

WARNs, one answer for each class:

- S6 long sentences and semicolons: the lead and the channel paragraph of TABLE.md were split after the first run, and the semicolon list of advisories became a small table. The rest are rule lists in the briefs written in the SEC-WRITER template's own semicolon style, and table cells that join two facts. They stay.
- S11 parentheticals and W11 identifier density: these lines give paths, commands and queue IDs that a lane must type or find, so they stay.
- W12 possessives: "#6768's", "fwupd's" and similar name the thing a lane looks up. They stay.
- lead (first sentence names code): the brief's TASK line names the bug by its command (`zpool import -a`, `update-heads`), which is what the lane searches for. It stays.

## Model record

| Step | Model |
|---|---|
| Survey of lane records, queue, advisories, action log and snapshot; list of findings; link and status checks; TABLE.md; declined list; the five briefs; this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5): all 275 assistant messages of this lane's transcript, at the last count, with no refusal and no fallback model |
| Finding, verification and kind of each security item | Not redone here; each row names the lane whose verdict it uses |
| Style checks | style-check tool, no model |

No code was written, so the code-writer rule wasn't involved.

## Notes for the orchestrator

- The 15 Dec pause on new threads (ops/tools/hold_new_submissions.sh) still holds EXP-U39-XEN-FABLE-mail-02 and -08 and EXP-U56-F01-WRITER-A2. The 16 Dec 18:51Z release covered the four XEN-KITS mails and EXP-U41-02. I found no record of why these three were left out.
- The five community reports of COMMUNITY-SEC-DRAFT are written and council-clean, but their queue items still carry the 14 Dec held notes, and no record of the judge JQ-COMMUNITY-SEC exists.
- Leftover lab material named in two briefs: /srv/e2e/u49f (3.8 GiB) on aws3 from EXP-U49-02-FABLE, and the VM u39xf on aws3 from EXP-U39-XEN-FABLE.
