# PLAN: QubesOS/qubes-core-agent-windows#20, body-only edit (item RESUBMIT-V3-core-agent-windows-PR-20-body)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-windows, writer while Fable access is constrained).

## What is decided already

- The orchestrator (ORCHESTRATOR-DECISIONS.md, 16 Dec 09:42 UTC): omeg approved head `5c563688` on 10 Dec 18:49 UTC, so the approved commit stays and nothing is pushed, as for gui-agent-windows#15. The held pr-revision item stays held. The only new thing is the PR description.
- Head `5c563688657892d5c1a22113f1dbcbfcf3779dec`, tree `3209f9b6`, one commit on `main` `02d51a15`, +72 -10 in `open-url.c`. omeg's one review point (`DWORD err = win_perror(...)`) is in it. Since the approval, nobody has commented or reviewed, so no reply is owed.
- Kind tag `[sec:mid]`, unchanged (SEC-KIND-XFAM judgement of 14 Dec, qubes-issues#11363).

## The problem with the posted body

The body predates the 15 Dec rules. It has testing in visible text under a `### Tested` heading, a six-row table, two screenshots and about 120 lines of raw logs in folds. It ends with a bare `Written with AI assistance.`. It also says `release4.3` cherry-picks cleanly, which its proof page doesn't show.

## Options

1. Leave the body as it is. Rejected: it breaks the 15 Dec rules (testing as bare visible text, full logs instead of decisive lines, no disclosure sentence), and the orchestrator asked for a new body.
2. New body for head `5c563688`, linking the proof page that tested exactly that head (tracker `65c536021`, `proofs/QubesOS__qubes-core-agent-windows__20/`). **Chosen.**
3. New body linking the proof of the unpushed rewrite (`20-rewrite`). Rejected: that page tested tree `8e31a0db`, not the code on the PR.

Maintainers' preference, with evidence: marmarek in the status room on 15 Dec wanted a concise what-and-why for the package maintainer and testing in its own bold fold. The repository's merged PR bodies are short: the examples are 2 to 17 words (`examples/ex10.md`, `ex16.md`, `ex17.md`). omeg reviewed the code, not the text, so a shorter body costs him nothing.

## Shape of the new body

- Title: unchanged (`open-url: open only http(s)/ftp URLs, bound line length [sec:mid]`, the commit subject plus the tag), so no title_file. It goes into the prose round as the title.
- Visible text: the security grounds first (attacker, boundary, precondition, what was shown), then the cause in one sentence, then the change in behaviour terms, with one clause on the behaviour change (URLs with literal spaces or non-ASCII are refused).
- Bold Testing and verification fold: four or five sentences (where it ran, what was sent, before, after with normal use, not tested) and the proof link. The full-screen before/after screenshot pair from that page goes here, because it shows Calculator and cmd.exe started by the request.
- One plain fold with the decisive lines: the stock run's NUL-terminated calc.exe request with exit 0 and the Calculator process, and the same request on this head with the refusal and exit 87. Full logs stay on the proof page.
- `Fixes QubesOS/qubes-issues#11363`, then the disclosure sentence, which the lane adds from its records.

## Steps

1. A plan round on this file (`--kind plan`), then RESPONSES.md.
2. FACTS.md for head `5c563688`, with every fact taken from the diff, the commit message or the proof page at `65c536021`.
3. `prose_writer.py --kind pr-body` with FACTS.md, the approved head's diff and three of the repository's merged PR bodies.
4. One cut-only prose round (`--kind prose`), with the title. Take the cut text and restore only a required fact. RESPONSES.md.
5. style-check `--kind pr-body`, then queue a `pr-body-edit` item with `pr_head_seen` `5c563688` and a `models` record with one key per step.

## Council records

The two body rounds under this item name were written for the superseded revision body (tree `8e31a0db`). They move to `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20-revision-body/`, so this item's rounds start at round 1. `MOVED.md` in this item's folder records the move.

## Defect check of the approved code (orchestrator's condition)

I read `5c563688` in full. `ReadUrlLine()` stops at the first newline or EOF and refuses NUL bytes, an empty line and lines over 4096 bytes. The buffer is `BufferSize + 1`, so the terminating NUL always fits. `IsAllowedUrl()` checks the three prefixes in any letter case and then every byte. Every return path frees the buffer, and the `ShellExecuteA()` failure path returns a non-zero code. I found nothing that users would hit, so there is no FACTS-defect.md. Two small points stay as they are, because nobody asked about them and they change no behaviour. First, a request that contains a NUL byte is logged as "empty or oversized URL request". Second, the commit carries a tool `Co-authored-by` trailer, which only a push could remove.

## Choice after plan round 1 (GPT 6.3 Astra, 16 Dec)

Option 2, as the critic also chose. Changes from round 1: three plain trace folds (before, after, normal use), the title and the disclosure in the prose round, and PROOF_URL in the body so the publisher links the page that carries the per-step models. Answers are in round-1/RESPONSES.md.
