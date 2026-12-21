# XEN-QI-W-15 summary

Queued: `JUDGE-QUEUE/items/XEN-QI-15-issue.json`, a `new-issue` for QubesOS/qubes-issues. It is to be created with the "Minor bug report (Markdown template)" (`P: minor`) and carries `"priority": "security"`. The priority judge's row is `R/XEN-QI-PRIO-20261221/PRIORITY.tsv`, item 15.

| Field | Value |
|---|---|
| Title | `PV domain can receive other domains' page-fault addresses on R4.4 with FRED [sec:low]` (the judge's title, unchanged: the council cut nothing from it in either round) |
| Body | `R/XEN-QI-W-15/planned/body.md`, sha256 `947204a3393871db39214cb08edd9ce7b59757de933c8f870200442b05f2bccd` |
| Title file | `R/XEN-QI-W-15/planned/title.txt`, sha256 `cde2a277d781333e328e68ee0a3288a1d55d0197d3b940722e5ed7a4d85f58be` |
| Facts | `R/XEN-QI-W-15/FACTS.md`, an unchanged copy of `XEN-QI-PRIO-20261221/FACTS-15.final.md` (sha256 `53694982...85b4`) |
| Proof | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xen__x86-fred-eretu-event-leak/README.md |
| @ben-grande | not mentioned (upstream Xen code, as the brief and FACTS.md say) |

R = `/srv/qubes-lab/runs/completion-20261212`.

## What the text says

The Brief summary opens with the four security grounds. The attacker controls the kernel of an unprivileged 64-bit PV domain, which is a qube switched to PV mode (not the default) or a PV stub domain. It can receive kernel and user-space page-fault addresses, not memory contents, of dom0 and other PV domains on the same physical CPU. The precondition is Xen 4.22 with FRED in use: the default on FRED-capable AMD CPUs (Zen 6), an opt-in tech preview on Intel, and dom0 and stub domains run in PV mode in R4.4. It was shown in the Bochs emulator only. Expected and Actual give the counts. Additional information gives the cause line in `handle_eretu_event()`, the upstream status with the staging, stable-4.22 and stable-4.21 refs, the 17 Dec report to security@xenproject.org, the `fred=0` workaround and what wasn't tested. There are no exploit steps or code. The only Xen code quoted is the upstream line where the bug sits.

## Models per step (from this lane's transcript and the tool records)

| Step | Model |
|---|---|
| Finding, tests, source check, priority and title | not this lane: the earlier lanes and the priority judge XEN-QI-PRIO-20261221 (see their records). This lane read only FACTS.md. |
| Plan (PLAN.md) | Claude Opus 5.5 (`claude-opus-5-5`; the writer gate moved this lane from Fable 5.2, see `family.note`) |
| Text draft | Claude Opus 5.5 through `prose_writer.py` (`/srv/prose-writer/XEN-QI-15-issue/MODEL.txt`: `claude-opus-5-5`) |
| Author corrections before round 1, the restoration after round 1, the round-2 revision and the revert after round 2 | Claude Opus 5.5 (this lane) |
| Council round 1 (cut and reader on the body and the title) | GPT 6.3 Astra (`openai/gpt-6.3-astra`; council.py accepts an answer only when the actual model matches) |
| Council round 2 (cut and reader on the body and the title) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style check | the mechanical tool `style-check` |

No refusal-fallback model answered any step: every assistant message in `out.jsonl` and the session file is `claude-opus-5-5`. The disclosure line in the body is: "Written with AI assistance: AI agents ran the emulator tests and checked these facts against the Xen sources, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it."

## Council record

- `PLAN.md` has two options (a full six-heading report, or a short pointer issue), their trade-offs, the maintainers' preference with evidence, and the decision at the end (option A).
- Round 1: clean (`R/COUNCIL/XEN-QI-15-issue/round-1/`, SUMMARY.md and RESPONSES.md). 9 cuts on the body, none on the title. I restored one cut sentence, the precondition, word for word. The cut text then failed `style-check` `security-grounds` (missing what they control and what was shown), so I revised two ground sentences and ran round 2.
- Round 2: clean (`R/COUNCIL/XEN-QI-15-issue/round-2/`, SUMMARY.md and RESPONSES.md). 6 cuts on the body, none on the title. The final body is round 2's cut text with one cut reverted to the round-2 input wording ("This can be a qube ..." back to "The PV domain can be a qube ..."), because the "This" made the attacker-role ground ambiguous. Round 2's input and cut hashes are in the item's `council_record`.
- Every cut and reader point has an answer in its round's RESPONSES.md. The reader's answer-6 sentences were kept because they are security grounds or names the brief requires.

## Style check (final body)

`style-check --kind issue --repo QubesOS/qubes-issues --title "<title>" --sec body.md`: 0 failures, 2 warnings.

- W11 on "It runs Xen in Bochs (commit 1a795b1c94c3, `wildcat_lake` model) with `scripts/bochs-xdom-run.sh`, ...": kept, because the brief requires the names of the commands the proof runs.
- W11 on "The tests are XTF PV guests plus a small dom0 program: `pv-ldt-return`, ...": kept for the same reason, and because these names give "the four tests" under Workaround its referent.

## Duplicate check

No duplicate. `docs/submissions.md` (refreshed 04:05Z) and GITHUB-SNAPSHOT (07:41Z) have no FRED or ERETU item. No XEN-QI item is in items, claimed, done, held, parked or prejudge. The two FRED items in the queue are mails to security@xenproject.org (`EXP-U71-ver-fred-pv-ibpb-entry` on another FRED topic, and `EXP-U56-F01-WRITER-A2`), not qubes-issues posts. The judge's qubes-issues search found only the unrelated #11300 and #2442.

## For the judge

- This lane did not open the proof page, as the brief instructs. So please check that every number in the body (12 in 250,000, 64 in 250,000, 32 recorded values, four tests, two tests with `fred=0`) and the Bochs commit are on the linked page.
- Two sentences go a little beyond the fact sheet's exact wording. "so few machines use it today" is drawn from FACTS.md "rare FRED hardware". "unacknowledged as of 21 Dec" stands for FACTS.md "The tracker records no acknowledgement as of 21 Dec".
- Create the issue through GraphQL `createIssue` with `issueTemplate: "Minor bug report (Markdown template)"` and `issueTypeId: "IT_kwDOAJvXVc4AEsbi"`.

## Files

Lab host `R/XEN-QI-W-15/`: FACTS.md, PLAN.md, NOTES.md, author-note-round2.md, SUMMARY.md, STATUS, `planned/body.md`, `planned/title.txt` and `tmp/style-check-final.txt`. Council rounds are under `R/COUNCIL/XEN-QI-15-issue/`. aws2 scratch is under `/srv/lanes/XEN-QI-W-15/` (the same files plus `tmp/`).
