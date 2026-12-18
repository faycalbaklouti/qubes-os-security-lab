# POSTJUDGE-20261218-0034-1

skills loaded: qubes-submission-council, qubes-description-quality (sections 2-6), qubes-code-quality (C8, repos/qubes-core-admin.md) 2026-12-18T00:38Z

| Item | Decision | Reason | style-check |
|---|---|---|---|
| PERF-855-BEN-qubespr (new-pr, draft, QubesOS/qubes-core-admin, "Speed up PCI and block device listings [perf:low]") | post | ben-grande asked for this PR against QubesOS on #855 and ben-grande/qubes-core-admin#1 (17 Dec 10:08/10:14Z). That is still the last word from anyone but us at 00:41Z. The bundle, the tree (shape round 4: ship), the carried commit, the body and the title are all verified, and every claim is on the published proof page. | pr-body 0 FAIL / 11 WARN; commit-msg 0 FAIL on all 11 (4 prefix WARN); shape 0 FAIL / 4 WARN |

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-855-BEN-qubespr.json (body sha256 b20584d1..., head 1e010a23, tree d6eadb98, draft, carried_commits as in the item).

## What I checked, independently

- Bundle in a fresh clone of upstream: sha256 8c77e7d0... It requires fb2b66d8, which is main's head (git ls-remote at 00:41Z). Head 1e010a23 has tree d6eadb98. There are 11 commits, no merges and no trailers. Ten are authored and committed by faycalbaklouti's noreply address. 67641c4c (author Ben Grande) matches fe4b39ea on refs/pull/855/head: author, raw date, message sha256 and verbatim patch-id 91d72953 are the same, and fe4b39ea isn't on main. dff244b4 is ours, with Ben's message plus the credit paragraph, as the 17 Dec 23:53Z orchestrator decision says. The branch is absent on the fork, and no PR exists from it.
- The body differs from the last council artifact (COUNCIL/PERF-855-BEN-qubespr-reply/round-2/cut-body.carry.md) only by the PROOF_URL fill and one restored clause, "the detach is accepted". The cut's "detach succeeds" is contradicted by the proof (the unplug doesn't complete, on main too), and RESPONSES.md records the restoration. The title and the dff244b4 message are the council's cuts byte for byte.
- The proof README at permalink 49dfa04c equals the lane's current copy (sha256 2ca2afeb...). Every number in the body is there, and the unit counts are in unit/modules-per-commit.log and unit/suite-*.raw. I diffed results/: the qvm-block, qvm-pci and qvm-usb outputs and every checks-* file are byte-identical between stock and the branch.
- Council: every round's RESPONSES.md exists. For body rounds 1-2 they are on aws2 under /srv/lanes/council/PERF-855-BEN-qubespr-body/; they were never copied to the lab host's COUNCIL dir, which is a sync gap and not a missing answer.

## WARN answers (style-check outputs: style-check-judge.txt, style-check-shape.txt in this dir)

- pr-body: the lead names `qvm-block ls`, the user-facing command that is slow. T1 "On main," sets the baseline. There are two W12 possessives in the visible text, and S6/W12 (x7) fall on the one-sentence disclosure, whose form is fixed. All of these were answered by the lane, and changing them would need another prose round for no gain in clarity.
- commit-msg: the prefixes `vm/adminvm:`, `ext/block:` and `ext/pci:` are used in the repository's history, and the guide lists `ext/block:`.
- shape: size (147 non-test lines, 84 of them Ben's two commits, the rest what he asked for). same-stmt (adminvm.py declares fixed properties with setter=forbidden, as the file does). old-tests (the sda-only get_qdb fixture generalized, no assertion removed). private (`_libvirt_domain` mocks, as the module's existing tests do).

## Notes

- This is a non-security item, but it is the maintainer's explicit request ("priority": "maintainer"), and the orchestrator released its holds at 00:32Z. So the non-security pause and the one-open-PR pacing don't hold it back (rule 7a).
- No priority-judge verdict exists for #855. I agree with perf:low, but I'm a Claude model like the lane, so this is not a second family's judgement of the priority. Low is the lowest tag.
- lanes4 doesn't resolve. That wasn't needed, because all PERF-855-BEN transcripts are on aws2.
- No mail items in this batch.

## Models, per step (from the transcripts)

| Step | Model |
|---|---|
| Block commits 0007-0010 and their tests (attempt-1, 1955 assistant messages) | Claude Fable 5.1 (claude-fable-5-1) |
| Other commits of ours, rebase of Ben's commits, re-authoring, tests, benchmarks, proof page (attempts 2-5 and current) | Claude Opus 5.5 (claude-opus-5-5) |
| PR text | Claude Opus 5.5 (prose_writer.py, model=claude-opus-5-5) |
| Plan, patch and shape critiques; prose cuts and readers | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| This judgement | Claude Opus 5.5 (anthropic/claude-opus-5-5, every assistant message of this session) |
| Gemini | none |
