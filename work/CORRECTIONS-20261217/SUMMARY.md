# CORRECTIONS-20261217: four texts behind the facts

Three tracker pages are corrected in one `docs.patch` for `docs_publish.py`. The fourth item, our issue mirage/qubes-mirage-firewall#238, needs no edit: its live body was already corrected on 16 December, so nothing is queued for it.

## Deliverables

| File (lab host, `R/CORRECTIONS-20261217/`) | What it is |
|---|---|
| `docs.patch` | `git diff` of the three pages on tracker base `b2f2bf43486ef3b8a8ebb0560f8eeb7c26ef2311` (origin/main at 01:23 UTC, 17 Dec), 25 insertions and 21 deletions, no new files, sha256 `72af5ea013aed07c9d8e9e843fcb5c4b0a23f5fb9c95a298c219638358413122` (also in `docs.patch.sha256`). It also applies cleanly on the lab tracker's HEAD `7cad05b7` of 02:00 UTC, where the three files are unchanged. |
| `BASE.txt`, `FILES.txt` | the base commit and the three paths |
| `PLAN.md`, `FACTS.md` | the decisions, and the fact sheet the council read with each fact's source |
| `NOTES.md` | skills and guide lines |
| `STATUS` | one line, written last |

The council record is in `R/COUNCIL/CORRECTIONS-20261217/round-1` to `round-3`, each with SUMMARY.md and RESPONSES.md.

No proof folders, so `proof-for-publish/` is empty. No judge-queue item.

## What changed, item by item

**1. Page 87 (qubes-ansible, a restored `disp-mgmt-<target>` qube gets root).** The Upstream row now names QubesOS/qubes-ansible#60, opened on 16 Dec 2026 at 20:49:44 UTC, and says the Salt report qubes-issues#11412 and its fix qubes-mgmt-salt#50 are open. The pull request also made other lines of the page wrong, and the page's published proof (proofs/QubesOS__qubes-ansible__unique-mgmt-dispvm/README.md, tracker commit dc9003ad) contradicts them, so they change too:

- "The revised patch for submission awaits end-to-end testing", "It awaits end-to-end testing and is unpublished. Only the original patch ran live." and the not-tested bullets "A real paranoid restore in the same run" and "The revised patch, end to end": the pull request's run restored a backup with `--paranoid-mode` (`RESTORE_RC=0`) and tested 1.4.3, main, the branch and main again on bare metal. The two bullets are gone, and the "How it was proven", "Verified fix" and security-grounds lines describe both runs.
- "Root access was confirmed, but theft of variables or secrets wasn't": the restored qube's service logged `archive received from dom0`, `example_var: from-the-inventory` and `id -u in work over qubes.VMRootShell: 0`. A new paragraph after the first run's table says so, and that no run used an Ansible Vault file.
- Classification "MEDIUM (`sec:mid`, as the Salt twin)": the pull request carries `sec:low`, from the priority verdict the orchestrator ruled on 16 Dec at 20:23 UTC (verdict EXP-U45-01-FABLE-A2). The row now states both tags and no rank.
- "The test used a visible qube": the second run listed the restored qube with plain `qvm-ls` but didn't check whether it was hidden, and the text says that.
- "With the tested patch there is no lookup line": the pull request's diff removes the lookup lines too, so this now says "either patch", with the example name from the proof README.
- The Models used line credits the revised patch's live run and the update to Claude Opus 5.5.

**2. Page 67 (xenvbd, a live sector-size change leaks Windows qube memory).** The Upstream row "Not reported yet (15 December 2026)" now links the win-pv-devel report (https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html, sent 16 Dec 20:14:10 UTC, no reply in the archive) and QubesOS/qubes-issues#11420 (16 Dec 21:13:29 UTC). The Fix section said "This audit didn't build or test the three checks" and listed a check ("refuse a sector size above the page size") that is neither in the tested reference change nor in the report. The Fix row and the Fix section now describe the three parts of the reference change from the proof README (tracker commit 1e742f68): the result of build 9.1.0.301, its normal-use checks, what the partial builds did, and the untested lifetime form of part 1 that the report proposes. The Models used line adds "reference change and its test runs by Claude Fable 5.2", taken from the proof README.

**3. Page 34 (Whonix onion-grater, sdwdate, qubes-whonix).** One new table row, Upstream. It links Whonix/onion-grater#15, which reports the `HS_DESC` part of OG-01 for all four opt-in profiles, and the open pull request Whonix/onion-grater#16. It says that #16 has no profile option, unlike the page's patch (the diff has no `own-onions-only`), and that no upstream issue or pull request covers the other findings (docs/submissions.md; anon-gw-anonymizer-config#10 and #11, both closed, were about the default profile's `apparmor-profiles` key).

**4. mirage/qubes-mirage-firewall#238.** duplicate of https://github.com/mirage/qubes-mirage-firewall/issues/238 as edited in place on 16 Dec by done item `RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238` (JUDGE-QUEUE/done, posted 2026-12-16T08:07:32Z). I read the live body through the anonymous API at 01:18:57 UTC on 17 Dec: updated_at 2026-12-16T08:07:31Z, sha256 `9f8ac17bb510b1e3fc765b42f27fd0ac8f8d84bf191e33bc7841960ff842de89`, the same as that item's posted body and the 00:35 UTC snapshot. Item 1 already says "#243 requires both `specialtarget` and `proto` to match", and "I posted the results in #243". There is no "Update (12 Dec)" line and no mention of #242. PR #243 ("Fix speacial and proto", by palainp) is open, and #242 is closed. The same note is among the follow-ups of `SEC-GROUNDS-20261214/SUMMARY.md` (14 Dec), and the 16 Dec item resolved it. No edit was written or queued, because one would duplicate a done item.

## Checks

| Check | 87 | 67 | 34 |
|---|---|---|---|
| style-check `--kind issue`, before | 0 FAIL, 5 WARN | 0 FAIL, 1 WARN | 18 FAIL, 50 WARN |
| style-check, after | 0 FAIL, 3 WARN | 0 FAIL, 1 WARN | 18 FAIL, 50 WARN |
| render_md.py `--check`, after | 0 errors, 1 warning | 0 errors, 1 warning | 0 errors, 3 warnings |

WARN answers. Page 87: "lead: the first sentence names code" is the page's existing security-grounds opening, which a `sec` page keeps first. W11 on line 19 is an existing sentence listing the four qrexec services, unchanged. S6 on the Models used line is the one-line disclosure form, kept. Two long sentences that were outdated (what the security grounds say was shown, and the revised patch's state) are now split, which removed two earlier WARNs. Page 67: S6 on the Models used line, same reason. Page 34: all 18 FAILs and 50 WARNs are in existing text (bold-label lists, em dashes, model names in the Hostile reviews row, the address `<public-ip>` in a replace-ips example, no disclosure sentence). The added row, line 15, has none. Render warnings: page 87's is an existing path in the technical table. Page 67's counts the raw Markdown of the win-pv-devel link (the table had an 80-character run before, now 93), but the phone screenshot shows the link text wrapping inside the cell. Page 34's three are existing.

I looked at the renders: the top tables of all three pages and the changed sections of 87 (Impact) and 67 (Fix) in desktop light, plus the edited tables at phone width (67 and 34 light, 87 dark). Everything wraps inside the page with no sideways scroll. Screenshots are in `/srv/lanes/CORRECTIONS-20261217/render/` on aws2.

Council (prose, cut pass and reader test, critic from another family): round 1 clean. Of 15 cuts, 10 were applied as proposed, 2 with a change (one names "that fix" instead of an unclear "it", one keeps the proof's qualifier "in the ranges it checks"), and 3 were rejected. I also changed two things after the reader's questions: the Classification row no longer states MEDIUM, and #16 is named "the open pull request". Every point is answered in `round-1/RESPONSES.md`. Round 2 was clean too: of 16 cuts, 5 were taken. The other 11 were rejected, mostly as rewrites of accurate existing lines or because they dropped a fact or the agent of a sentence. The reader's question whether the upstream report proposes the tested change or the stricter lifetime form led to new wording in page 67's Fix section. Round 3, the last, was clean with 0 open reader points. The final docs.patch is that round's input byte for byte, and all 19 cuts are rejected with reasons in `round-3/RESPONSES.md`. The round's cut text also doesn't apply as a patch: four cuts replaced text on removed (`-`) lines of the diff, and `git apply --check` fails on it.

The publisher's authorship check (`gemini_text_check.py`, run here on the copy in the lab host's lane dir) prints `OK`. After the last edits I rendered the three pages again and looked at the changed rows and the xenvbd Fix section.

## Follow-ups for the orchestrator (not done here)

- Page 87's file name still starts `87-MEDIUM-OPTIN` while the pull request carries `sec:low`. A rename or re-rank is for the documentation lanes, which handle links and the index.
- Page 67's "Affected versions" row keeps "which commit version <version> was built from wasn't checked". The win-pv-devel mail states as a fact that <public-ip> was "built from db1af4dede92", and the proof README says Qubes builds the package from that commit, but I found no record of a check. Whoever owns the xenvbd item should check it and then align the page or the next mail.
- Page 34 needs the documentation refresh rewrite: its 18 style-check failures predate this lane.
- `docs_publish.py` will commit this patch as "docs: rewrite corrections-20261217 for clarity", because it derives the subject from the lane name. These are corrections, not a clarity rewrite.

## Models

| Step | Model |
|---|---|
| fact checks, decisions, every changed line on the three pages, PLAN.md, FACTS.md, the council responses, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`); this lane's transcript has only `claude-opus-5-5` assistant messages, with no refusal fallback |
| council cut pass and reader test, rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
