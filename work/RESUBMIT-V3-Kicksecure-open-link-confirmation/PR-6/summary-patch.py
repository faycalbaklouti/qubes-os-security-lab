L = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Kicksecure-open-link-confirmation"
p = f"{L}/SUMMARY.md"
s = open(p).read()
s = s.replace("container harnesses (7 argument cases, TemplateVM redirect)",
              "container harnesses (8 argument cases, TemplateVM redirect)")
s += """
## Hold of 16 Dec answered (body-r2)

The pre-judge held the item because the final body had a clause about browser options passed on purpose (`x-www-browser --new-window <url>`) that no critic had reviewed and no run had shown. I followed ORCHESTRATOR-DECISIONS.md (2026-12-16T12:03Z):

- Run: I added one case, `--new-window https://example.org/`, to the container argument harness. It ran on the same `debian:trixie` image with the same base and revision trees (commit `41ff6c8e`, tree `85d18851`). On the base, the stand-in browser gets `[--new-window] [https://example.org/]` and the exit code is 0. With this commit the exit code is 1, the browser isn't called, and the `Link Confirm Open ERROR` dialog appears. On the proof page, `logs/argument-cases-container.log` now has 8 cases and `argument-cases-harness.sh` has the new case. The README table says 8 cases. `check-ignore` printed nothing for any file. The 7-case log and the old body, FACTS.md, proof README and queue item are kept in `PR-6/prev-r3/`.
- Text: FACTS.md has the fact and the run. `prose_writer.py` (claude-opus-5-5) regenerated the body (`PR-6/body-writer.md`). I edited it before the round: trailer order, the testing fold, the Qubes decisive-lines fold and a new container fold for `--new-window`, and the disclosure sentence. Then one cut-only round ran: `COUNCIL/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6-body-r2/round-1`, GPT 6.3 Astra, 8 cuts, reader clean, RESPONSES.md written. `PR-6/body.md` is that round's `cut-body.md` byte for byte (sha256 `504810f0...`), with nothing restored. The plan note is `PR-6/PLAN-body-r2.md`.
- Unchanged: the code, the commit, the bundle, the tree and the title, so plan round 1 and shape round 2 still apply.
- Style-check on the final body: 0 FAIL, 3 WARN. The `lead` WARN fires because sentence 1 names `-`. This is the behaviour itself, and the sentence names no file or function. The two W11 WARNs: line 3 names `xdg-open`, Python's `webbrowser` and `qubes.OpenURL`, which are the three callers a maintainer checks. Line 5 names `preparation()` and the dialog title, which a reviewer looks for in the diff. The cut round kept both sentences. Proof README (`--kind issue`): 0 FAIL, 0 WARN.
- For the judge: the proof folder changed (README, harness, container log), so publish it again before PROOF_URL is replaced.

| step (body-r2) | model |
|---|---|
| `--new-window` run, FACTS.md, proof README update, pre-round edits, RESPONSES.md | Claude Opus 5.5 (this lane, `PI_MODEL=claude-opus-5-5`) |
| body regeneration | Claude Opus 5.5 via prose_writer.py |
| cut and reader round | GPT 6.3 Astra |
"""
open(p, "w").write(s)
print("ok")
