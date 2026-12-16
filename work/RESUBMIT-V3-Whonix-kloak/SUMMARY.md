# RESUBMIT-V3-Whonix-kloak: SUMMARY

Lane model: Claude Opus 5.5 for every assistant message (105 at the time of writing: 17 on
the direct Anthropic route, the rest on the AI-gateway Anthropic route after a provider
failover; no refusal fallback, no other family). Fable 5.1 did not answer the writer
gate, so Opus 5.5 wrote the code and every text here.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/kloak#60](https://github.com/Whonix/kloak/pull/60) | rewrite (old patch author unrecorded; check moved into the two existing collection filters) | 1 fix commit `bbf2b204`, tree `63321de2` (kloak keeps tests in dist-ai, so no test commit) | `1 file, 11 insertions(+)` -> `1 file, 6 insertions(+), 2 deletions(-)` | py_compile, bandit, black, pylint same on base and head; .deb built from base and head, installed in a Debian 13.8 KVM guest, 5 cases x 3 arms (base, head, revert) | `proof-for-publish/Whonix__kloak__60-r2/` | `JUDGE-QUEUE/items/RESUBMIT-V3-Whonix-kloak-PR-60.json` (pr-revision) |

## Steps and models

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no record ties the finding to a session) |
| earlier verification (12 Dec proof of the old commit) | Claude Opus 5.5 (L5-e2e-whonix), Gemini 4 Carbon (L5b); advisory reviewers Claude Fable 5.2, Gemini 4 Carbon |
| decision, code, commit message, tests, end-to-end runs, proof README, FACTS, push.md, item | Claude Opus 5.5 (this lane) |
| review | council by GPT 6.3 Astra: round 1 plan, round 2 patch, round 3 shape (ship, tree 63321de2), body item round 1 prose; no earlier pre-posting review recorded |
| text (PR body) | Claude Opus 5.5 in prose_writer.py's clean session; cut-only round by GPT 6.3 Astra; checklist removal, trailer order and disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | `[bug:low]` kept as filed; the judge of the #59 edit (Claude Opus 5.5) agreed |

## Proof folder to publish

- `proof-for-publish/Whonix__kloak__60-r2/` (README.md by Claude Opus 5.5, `kloak-e2e.sh`,
  `logs/{base,head,revert,build,lint}`). `git check-ignore` on every file: no ignore
  rule matches (the `.log` files hit only the `!proofs/**/*.log` allow rule). No lab host
  names, IPs or instance IDs in it. Its link goes where body.md says `PROOF_URL`.

## Results in one line each

- Base and revert packages: newline in the socket name writes `KLOAK_WL_INJECTED=...`
  (profiles enforcing); newline in `XDG_RUNTIME_DIR` writes `KLOAK_XDG_INJECTED=...`
  (scanner profile in complain mode).
- PR package: the file isn't written in either case; real labwc, alone and with both
  hostile listeners in the same tty1 session, gives the clean file, kloak holds the
  keyboard and `hello` reaches foot; a named `wayland-labwc` socket is still picked.
- One base-package run of the mixed case found the keyboard free 5 s after the restart
  (clean file, kloak running); the revert run of the same package held it. Start-up
  timing on the base package, stated on the proof page.

## style-check answers

- commit message: 0 failures, 0 warnings. Shape: 0 failures, 0 warnings (8 changed lines).
- body: 0 failures, 3 warnings (`lead`, `T1 framing_opener`, `W12 possessive`), kept so
  the final body stays the prose round's exact cut text; reasons in
  `COUNCIL/RESUBMIT-V3-Whonix-kloak-PR-60-body/round-1/RESPONSES.md`.
- proof README: 0 failures, 2 warnings (W11 on the line with the script's three
  arguments, which a reader must type, and on the file-link list).

## For the orchestrator

- prose_writer.py added the Whonix PR-template checklist with "Legal agreements accepted"
  checked. I removed it before the prose round: it accepts legal terms on the user's
  behalf, and the current PR body doesn't carry it. If the user wants the template
  checklist on Whonix PRs, that is their call.
- The held #59 issue-edit (`RESUBMIT-V3-ISSUES-other-5-kloak-59`) links the old proof
  folder `Whonix__kloak__60`, which describes the old commit. When it's re-judged, its
  #60 link should point at `Whonix__kloak__60-r2`.
- `council.py` caps rounds per item ID, so the body round ran as item
  `RESUBMIT-V3-Whonix-kloak-PR-60-body` (as the onion-grater lane did).
- Cleanup: the Debian guest, its disk overlay, the downloaded image, the SSH key and the
  seed web server on the lab host are gone (ports free). Lab capacity: aws3 and aws4
  didn't answer SSH and e2e1 said CAPACITY WAIT, so the 3 GiB guest ran on the lab host,
  where the 12 Dec run of this PR also ran.
