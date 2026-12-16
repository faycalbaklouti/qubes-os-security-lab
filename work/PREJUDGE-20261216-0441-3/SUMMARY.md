# PREJUDGE-20261216-0441-3: summary

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL; no refusal fallback answered in this session). Skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication (04:44Z). I wrote none of these patches or texts and changed none of them. Final live read of every PR: 04:54Z (timeline API plus `git ls-remote` for the head). The GitHub snapshot was from 04:07Z.

| Item | Decision | Reason | style-check (FAIL/WARN) |
|---|---|---|---|
| RESUBMIT-V3-core-agent-windows-PR-20-revision | hold | Tree 8e31a0db was written only by lane RESUBMIT-CODE-core-agent-windows on aws4, which times out and left no readable transcript, so its authorship can't be verified. Lane RESUBMIT-V3-core-agent-windows should rewrite the change in its own session and add the per-step model section to the proof page. The orchestrator also has to accept voiding omeg's approval, which sits on the current head (the executor holds such a push by itself). | body 0/1 (W11, the allow-list of schemes); commit-msg 0/0; shape 0/1 (size 39, reason in DECISION.md) |
| RESUBMIT-V3-core-qubesdb-PR-88 | post | Opus 5.5 code from a readable transcript, shape round ship on tree f8f46463, body is the clean cut text minus a sentence the reader skipped, and the claims are on the proof page. I checked the counter's invariant in the daemon. Two minor points don't block: the disclosure is two sentences, and the proof page's count of 278 messages differs from the transcript's 97, all of them Opus 5.5. | body 0/0; commit-msg 0/0; shape 0/1 (same-stmt: `discard_data_and_send_error()` is the file's existing idiom) |
| RESUBMIT-V3-dist-upgrade-PR-26 | post | Fable 5.2 code from a readable transcript (attempt-3), shape round ship on tree d307e4e6, body is the clean round-3 cut text minus a sentence the reader skipped, and the four security grounds lead. | body 0/0; commit-msg 0/1 (S11 on `--all`, a command option, false positive); shape 0/0 |
| RESUBMIT-V3-gui-agent-linux-PR-280 | hold | The commit message has a broken wrap ("But the GUI" alone on a line), and the executor would re-sign it verbatim. Lane RESUBMIT-V3-gui-agent-linux should rewrap it (the tree stays b69eff53), rebuild the bundle and add the missing RESPONSES.md for round 3. | body 0/1 (T1 opener, acceptable); commit-msg 0/0; shape 0/0 |
| RESUBMIT-V3-openqa-tests-qubesos-PR-70 | hold | The body still contains the literal `PROOF_URL`, and the executor posts the bytes as they are. The proof page's model line is the old 14 Dec form and doesn't name this text's writer and critic. Lane RESUBMIT-V3-openqa-tests-qubesos should insert the permalink, update the model list and re-queue. | body 0/0; commit-msg 0/1 (the `api:` prefix, on the kept commit); shape 0/1 (size 73, explained) |
| RESUBMIT-V3-qubes-release-PR-38 | post | Opus 5.5 code written from `main` in a readable transcript, every round clean, shape round on tree f125f303, every difference from the cut text documented, and the four security grounds lead. | body 0/0; commit-msg 0/0; shape 0/0 |

## How it was checked

- For each bundle (openqa: the live head), I verified the head, the tree against `tree_hash`, the parent against current `main`, the author identity and the absence of a trailer.
- Authorship: I compared every added line of each final diff with the `edit`/`write` calls in the aws2 transcripts and recorded the model of each call. I couldn't reach aws4 or lanes4.
- The approved body bytes were re-hashed on the lab host just before the verdicts were written. Each body was diffed against its last prose round's cut text, and each difference was matched to that round's RESPONSES.md.
- Proof permalinks exist on the tracker's `origin/main`. For the three posted items, the body's numbers were found on their proof folders.
- Duplicates: I read the open PRs of each repository live (one call each).
- Outputs: `checks/` in this lane dir (style-check outputs, commit messages, timelines, copies of the verdicts).

## Model record

| Step | Model |
|---|---|
| All checks, judgements, verdicts and this summary | Claude Opus 5.5 (this session; every assistant turn) |

No council round was re-run and no subagent was started.
