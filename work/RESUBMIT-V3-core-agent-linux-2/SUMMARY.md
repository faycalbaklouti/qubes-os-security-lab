# RESUBMIT-V3-core-agent-linux-2: summary (16 Dec 2026)

Brief: bring our open PRs QubesOS/qubes-core-agent-linux#705, #710, #711, #716 and #707 to the standards of 15 Dec, as
their code author. This lane ran entirely on Claude Opus 5.5 (199 of 199 assistant turns in out.jsonl are
anthropic/claude-opus-5-5; Fable 5.2 and 5.1 unavailable at start). Nothing was pushed, posted or mailed. No person
has commented on or reviewed any of the five PRs (hourly snapshot of 07:20 UTC, 16 Dec); main is still 573c5c05.

| PR | Keep or rewrite | Commits | Diff vs main, before -> after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [#705](https://github.com/QubesOS/qubes-core-agent-linux/pull/705) forwarding from uplinks `[bug:mid]` | rewrite (posted code by Gemini 4 Carbon) | 1: f752f1b4 | 3 files +76 -3 -> 3 files +36 -2 | `./run-tests` 35 OK, shellcheck clean; live on bare-metal Qubes OS 4.3.2: official, control rebuild, patched | `proof-for-publish/QubesOS__qubes-core-agent-linux__705-v3/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-2-PR-705.json`, pr-revision, tree 9ffd21e4 |
| [#707](https://github.com/QubesOS/qubes-core-agent-linux/pull/707) printer applet `[perf:low]` | rewrite (posted code had no recorded author); drop-in byte-identical | 2: 45cf8725 fix, 880380d0 test | 3 files +67 -> 3 files +42 | three arms: test alone on main fails, fix 35 OK, series 36 OK; shellcheck clean; the published live Debian 13 run covers the identical drop-in | `proof-for-publish/QubesOS__qubes-core-agent-linux__707-v3/` (to publish, links the published live run) | `...-PR-707.json`, pr-revision, tree 39816272 |
| [#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710) IPv6-disabled rules `[bug:mid]` | rewrite (posted code by Gemini 4 Carbon), same behaviour | 2: 5bfa518c fix, 2e875228 test | 5 files +129 -1 -> 5 files +63 -1 | three arms: test alone on main fails test_00, fix 35 OK, series 38 OK; shellcheck clean; live on bare-metal Qubes OS 4.3.2: official, control rebuild, patched | `proof-for-publish/QubesOS__qubes-core-agent-linux__710-v3/` (to publish) | `...-PR-710.json`, pr-revision, tree a0eb07b6 |
| [#711](https://github.com/QubesOS/qubes-core-agent-linux/pull/711) DNS conntrack `[bug:mid]` | rewrite, reusing d11c2dec (Claude Fable 5.2, lane RESUBMIT-CODE-core-agent-linux-w2b) unchanged | 1: d11c2dec | 3 files +263 -2 -> 1 file +11 -1 | `./run-tests` 35 OK, shellcheck clean (16 Dec); live runs of lane w2b on this exact tree | `proof-for-publish/QubesOS__qubes-core-agent-linux__711-dns-conntrack/` (to publish) | `...-PR-711.json`, pr-revision, tree 326210b1, new title |
| [#716](https://github.com/QubesOS/qubes-core-agent-linux/pull/716) copy errors in a dialog `[bug:mid]` | **held**: rewrite prepared and live-tested, last shape round says shrink | 1: 711bea95 (not queued) | 1 file +18 -3 -> 1 file +12 -1 | `./run-tests` 35 OK, shellcheck clean; live GUI on bare-metal Qubes OS 4.3.2: official, control rebuild, patched | `proof-for-publish/QubesOS__qubes-core-agent-linux__716-v3/` (logs and screenshots, not for publishing yet) | none; reason below |

## Council records (aws: COUNCIL/<item>/round-<n>/, every round with SUMMARY.md and RESPONSES.md)

| Item | Rounds | Last result |
|---|---|---|
| RESUBMIT-V3-core-agent-linux-2-PR-705 | 1 plan, 2 patch, 3 shape (TREE.txt 9ffd21e4) | clean, GPT 6.3 Astra: ship |
| RESUBMIT-V3-core-agent-linux-2-PR-705-body | 1 prose | clean |
| RESUBMIT-V3-core-agent-linux-2-PR-707 | 1 plan, 2 patch, 3 shape (TREE.txt 39816272) | clean, GPT 6.3 Astra: ship |
| RESUBMIT-V3-core-agent-linux-2-PR-707-body | 1 prose | clean |
| RESUBMIT-V3-core-agent-linux-2-PR-710 | 1 plan, 2 patch, 3 shape (TREE.txt a0eb07b6) | clean, GPT 6.3 Astra: ship |
| RESUBMIT-V3-core-agent-linux-2-PR-710-body | 1 prose | clean |
| RESUBMIT-V3-core-agent-linux-2-PR-711 | 1 plan (Gemini 4 Neon; GPT failed), 2 shape (TREE.txt 326210b1) | clean, GPT 6.3 Astra: ship |
| RESUBMIT-V3-core-agent-linux-2-PR-711-body | 1 prose (body and title) | clean |
| RESUBMIT-V3-core-agent-linux-2-PR-716 | 1 plan, 2 patch, 3 shape (TREE.txt 1ece608c) | blocking: shrink |

Each round had one valid critic from another family than the code's author (OpenAI or Google; the code is Anthropic).
The final body of each queued PR is the last prose round's cut text, with the changes listed in that round's
RESPONSES.md (#707: one number corrected to the final log; #710: one offer sentence deleted; #705 and #711: none).

## #716: why it is held

The plan round blocked the posted tree 236b1bcf (Claude Opus 5.5, lane IF2) because it captures the checker's stderr
together with the size. The rewrite 711bea95 keeps the success path as on main and, after a refusal, runs the check a
second time to get the message for the dialog. It works live (zenity dialog with the checker's message, exit 1, no
qrexec call; normal copies arrive). The patch and shape rounds asked instead for one check with stderr in a temporary
file. The shape verdict is shrink, but its own text says the removal alone can't fix the bug, so no removal-only tree
exists. A new design needs a patch round, a new live GUI run and a fourth shape round. Options (a) single run with a
temporary file, (b) the posted tree, (c) this tree: COUNCIL/RESUBMIT-V3-core-agent-linux-2-PR-716/round-3/RESPONSES.md.
Held item RESUBMIT-CODE-core-agent-linux-w2b-716 stays held.

## Which model did what (this lane: Claude Opus 5.5 throughout)

| Step | #705 | #707 | #710 | #711 | #716 |
|---|---|---|---|---|---|
| finding | unknown (RESUBMIT-ATTRIB) | unknown | unknown | unknown | a person (QubesOS/qubes-issues#10621) |
| code | Claude Opus 5.5 (this lane) | Claude Opus 5.5 (this lane) | Claude Opus 5.5 (this lane) | Claude Fable 5.2 (lane w2b), reused | Claude Opus 5.5 (this lane, not queued) |
| verification | Claude Opus 5.5 (this lane, live + CI) | Claude Opus 5.5 (L2, live, 12 Dec; this lane, CI) | Claude Opus 5.5 (this lane, live + CI) | Claude Fable 5.2 (w2b, live); Claude Opus 5.5 (this lane, CI) | Claude Opus 5.5 (this lane, live + CI) |
| review | GPT 6.3 Astra (rounds 1-3, body) | GPT 6.3 Astra (rounds 1-3, body) | GPT 6.3 Astra (rounds 1-3, body) | Gemini 4 Neon (plan), GPT 6.3 Astra (shape, body); RCALW2B-711 earlier | GPT 6.3 Astra (rounds 1-3) |
| text | Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra | same | same | same | none |
| kind judgement | unknown, kept | unknown, kept | unknown, kept | unknown, kept (SEC-KIND-XFAM: bug) | unknown, kept |

Each queue item's `models` field carries the same, with the earlier judge reviews from RESUBMIT-ATTRIB.

## Mechanical checks (style-check), every WARN answered

- Commit messages: 0 failures everywhere. WARN `prefix` on `tests:` (#707, #710 test commits): kept, used by this
  repository's own test-only commits. WARN `prefix` on `qvm-copy-to-vm.gnome:` (#716): used by earlier commits on that
  file.
- `--kind shape`: 0 failures on all five trees. WARN size on #705 (38 changed non-test lines): each family file needs the
  same 5 lines and the hook needs the applied-connection D-Bus lookup the plan round asked to keep; the posted head had
  79.
- `--kind pr-body`: 0 failures on all four bodies. WARN S6 on the disclosure sentence (all): it must stay one sentence.
  WARN T1 on #707 ("In Debian qubes,"): the condition names who is affected; the cut round kept it. WARN S11 on #705
  (two parentheticals naming the groups): the group numbers are what a maintainer compares with the rules. WARN T6 on
  #710 ("This PR compares"): kept from the cut text; the sentence states the change.
- `--kind issue` on the proof READMEs: 0 failures. Remaining WARN: the PR title's `network:` prefix (it is the PR
  title, not an issue title) and identifier density on lines that list files and commits, which is what those pages are
  for.

## Lab hosts

- perf2bm (bare-metal Qubes OS 4.3.2, KSM off): templates e2e-rv3cal2-t-{ctl,705,710,716} and throwaway qubes
  e2e-rv3cal2-*, all removed at 08:05 UTC; /root/e2e/RV3CAL2 and /var/tmp/e2e-rv3cal2-shots removed; START, incident and
  END notes in /root/e2e/SWAP.log; no dom0 package change; LOCK not taken, LOCK.display taken for the GUI runs.
- Incident: a temporary qrexec policy file of this lane (29-e2e-rv3cal2.policy) had an invalid line (`qubes.Filecopy+allow-all-names`
  as the service name) for about a minute twice, from 07:47:25 and 07:49 UTC. qrexec policy evaluation failed host-wide
  then, and one qubes.Notifications call of another lane's qube (e2e-rv3sg2-fc) was refused. The file was removed at
  07:50 UTC, the line fixed (`qubes.Filecopy +allow-all-names ...`, parsed with qrexec.policy.parser before use), and
  the GUI runs repeated. Noted in SWAP.log.
- The dom0 display is shared: another run's qrexec prompt stayed on screen during the #716 GUI runs, so the screenshots
  show that prompt in front of the dialog (#716 is held anyway).
- aws3 and aws4 were unreachable (ssh timeout); builds ran in the Fedora 44 CI image on aws2.

## Tracker notes (nothing queued for them)

- TRACKER-NOTES.md.
