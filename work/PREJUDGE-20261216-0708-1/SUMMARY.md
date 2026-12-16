# PREJUDGE-20261216-0708-1: verdicts

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every message of this session; no refusal fallback). Checked 16 Dec 2026, final live read of each PR (anonymous timeline API plus `git ls-remote`) at 07:18Z. skills loaded: qubes-submission-council, qubes-description-quality, qubes-code-quality (with the qubes-antievilmaid and qubes-app-linux-img-converter guides) 2026-12-16T07:10Z.

| Item | Decision | Reason | style-check (FAIL/WARN) |
|---|---|---|---|
| RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14 | post | The earlier hold is fixed: the linked proof page (tracker 41496d65) now has a "Models used for each step of BawdyAnarchist/quBSD#14" section that matches the item and the transcripts. Code, council, text and tag all check out, and nobody else has acted on #14. | body 0/2, commit 0/0, shape 0/0 |
| RESUBMIT-V3-Kicksecure-systemcheck-PR-8 | hold | The new body adds the Kicksecure template's "- [x] Legal agreements accepted" box, which agrees to the organisation's Terms of Service, Privacy and Cookie Policy, E-Sign Consent, DMCA and Imprint on the user's behalf. The live #8 body doesn't carry it, and lane RESUBMIT-V3-Whonix-kloak removed the same box for that reason as "the user's call". Lane RESUBMIT-V3-Kicksecure-systemcheck should drop the checklist (or leave the box unticked) and run one cut-only prose round on the result, unless the orchestrator records the user's decision to accept these terms in ORCHESTRATOR-DECISIONS.md; code and everything else passed. | body 0/3, commit 0/0, shape 0/0 |
| RESUBMIT-V3-Whonix-kloak-PR-60 | post | The rewritten commit is smaller (6+/2- instead of 11+), has a clean three-round council ending in a shape review on 63321de2, was written and tested end to end by Claude Opus 5.5, and has a clean body without the legal checklist; nobody else has acted on #60. | body 0/3, commit 0/0, shape 0/0 |
| RESUBMIT-V3-Whonix-onion-grater-PR-16 | post | The earlier hold is fixed: the item now has a title_file with "Restrict HS_DESC events to the client's onions and lookups [sec:mid]", the commit subject plus the tag that SEC-KIND-XFAM confirmed, reviewed in its own title council. Code, body and proof all check out, and nobody else has acted on #16. | body 0/0, commit 0/1, shape 0/2 |
| RESUBMIT-V3-antievilmaid-PR-49 | post | The Gemini-written head is fully replaced by three small Claude Opus 5.5 commits in the repository's Extract-then-fix style; they reuse anti-evil-maid-lib, pass CI's shellcheck commands one by one, and were tested stock against branch in an AEM-configured VM. Council and text are clean, and nobody else has acted on #49. | body 0/2, commits 0/0 x3, shape 0/0 |
| RESUBMIT-V3-app-linux-img-converter-PR-27 | post | The revision narrows #27 to the one-line `mv -fT` fix (the unrelated `--` change went to a tracker note), written and tested stock/patched/reverted on bare-metal Qubes OS 4.3.2 by Claude Opus 5.5. Council and text are clean, and nobody else has acted on #27. | body 0/0, commit 0/0, shape 0/0 |

## What every item had in common

- No comment, review or label by anyone other than faycalbaklouti on any of the six PRs (snapshot 06:16Z and live timeline 07:18Z); every PR head equals the item's expected head; no item has a reply_file.
- Every bundle verifies, its head tree equals `tree_hash`, and the last council round's input patch applied to the base gives exactly that tree. All commits are authored and committed by faycalbaklouti noreply, with no Co-authored-by or Signed-off-by trailer, and merge cleanly onto the current base.
- Every body equals its last prose round's cut text except for the published proof permalink in place of PROOF_URL and, for quBSD-14 and onion-grater-16, the restored what-was-shown facts that their RESPONSES.md document.
- Every lane transcript on aws2 (and every prose_writer MODEL.txt) is Claude Opus 5.5 only. lanes4 doesn't resolve, but none of these lanes ran there. Every linked proof page has a "Models used for each step of <PR>" section matching the item's models record.

## WARN answers

- quBSD-14 body: W12 and S11 are on the sentence that quotes the broker spec, which is the security grounds and has to quote it exactly.
- systemcheck-8 body (held anyway): `headings` are the Kicksecure template's checklist headings; `lead` is right, because sentence 1 restates the title in code terms and a rewrite could open with the effect; S6 is on the disclosure sentence.
- kloak-60 body: `lead`, T1 and W12 are all on sentence 1 ("On Wayland, ... NAME=value ..."); the effect is still stated first, and `NAME=value` is the exact thing a maintainer looks for in the EnvironmentFile.
- onion-grater-16 commit: S11 is on the option name `--complain`, not a dash. Shape `size` 84 lines is explained in its DECISION.md (the smallest per-session filter), and `same-stmt` is the file's existing chained `response_rewriter` idiom.
- antievilmaid-49 body: S6 and W11 are on the first paragraph, which must name the exact hostile labels (`aem/../../../lib`, `../qubes`).

## Hold: Kicksecure/systemcheck#8

The new body adds the Kicksecure PR template's "- [x] Legal agreements accepted" box. Ticking it agrees, for the user, to the organisation's Terms of Service, Privacy Policy, Cookie Policy, E-Sign Consent, DMCA terms and Imprint. The live #8 body has no such box, and no rule or recorded decision covers it. The sibling lane RESUBMIT-V3-Whonix-kloak removed the same box from kloak#60 for this reason and left it to the user (its SUMMARY.md, "For the orchestrator"). To unblock it: lane RESUBMIT-V3-Kicksecure-systemcheck drops the checklist (or leaves the box unticked) and runs one cut-only prose round on the result, or the orchestrator records the user's decision in ORCHESTRATOR-DECISIONS.md. Code, council and everything else passed.

## Model record

| Step | Model |
|---|---|
| all checks, verdicts, this summary | Claude Opus 5.5 (this session) |

No council round was re-run, and no subagent was started. No item, body, bundle or other lane's file was edited, and nothing was created under claimed/, held/ or done/.

## Style-check outputs

Full outputs are in `style/` next to this file (`<id>.body.txt`, `<id>.commit-<sha>.txt`, `<id>.shape.txt`).

### RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14

```
body:
    WARN W12 possessive: [high] line 1: "A malicious program in a jail's focused Xephyr display can read tex..." -> keep one; turn the rest into `of` phrases or compounds
    WARN S11 parenthetical: [high] line 1: "The broker's spec says the host-keyboard check "prevents a maliciou..." -> keep one, move the rest out
    result: 0 failures, 2 warnings
shape:
    result: 0 failures, 0 warnings
```

### RESUBMIT-V3-Kicksecure-systemcheck-PR-8

```
body:
    WARN headings: 2 heading(s) outside folds and code (first: 'Mandatory Checklist'); a PR body is plain paragraphs
    WARN lead: the first sentence names code: 'Remove five `NOPASSWD` rules unused by systemcheck.'
    WARN S6 long_sentence: [high] line 46: "Written with AI assistance: AI agents found the leftover rules, wro..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
shape:
    result: 0 failures, 0 warnings
```

### RESUBMIT-V3-Whonix-kloak-PR-60

```
body:
    WARN lead: the first sentence names code: 'On Wayland, a newline in the compositor's runtime dir or socket name a'
    WARN T1 framing_opener: [high] line 1: "On Wayland," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W12 possessive: [high] line 1: "On Wayland, a newline in the compositor's runtime dir or socket nam..." -> keep one; turn the rest into `of` phrases or compounds
    result: 0 failures, 3 warnings
shape:
    result: 0 failures, 0 warnings
```

### RESUBMIT-V3-Whonix-onion-grater-PR-16

```
body:
    result: 0 failures, 0 warnings
shape:
    WARN size: 84 changed non-test code lines (above 30 needs a written reason, C3.1)
    WARN same-stmt: usr/lib/onion-grater:763 `response_rewriter = _response_rewriter` written 3 or more times (C3.7)
    result: 0 failures, 2 warnings
```

### RESUBMIT-V3-antievilmaid-PR-49

```
body:
    WARN S6 long_sentence: [high] line 1: "At boot, a stick labelled `aem/../../../lib` makes seal write the f..." -> split after the main clause; one proposition per sentence
    WARN W11 identifier_density: [high] line 1: "At boot, a stick labelled `aem/../../../lib` makes seal write the f..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 2 warnings
shape:
    result: 0 failures, 0 warnings
```

### RESUBMIT-V3-app-linux-img-converter-PR-27

```
body:
    result: 0 failures, 0 warnings
shape:
    result: 0 failures, 0 warnings
```

