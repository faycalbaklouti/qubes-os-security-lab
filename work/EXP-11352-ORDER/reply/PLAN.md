# PLAN: replace our comment 7695607994 on QubesOS/qubes-issues#11352 (answer to ryrona2)

## Problem
ryrona2 asked whether traffic can leak while sys-firewall starts or shuts down: is the firewall service started before
any client qube, and are all clients shut down before it stops, even in corner cases. Our comment 7695607994 gave run
counts that don't answer this (the client kept running, so client start/stop order was never tested), mislabelled a
failure on every start, and claimed "no connected qube can cause that failure" without showing it.

## Facts the reply rests on (FACTS.md has file:line; ANSWER.md has the live counts)
- Start: when sys-firewall is halted, a client's start waits for it to finish starting; when sys-firewall is already
  booting, dom0 starts the client right away and attaches it to the booting sys-firewall.
- Shutdown: dom0 refuses a shutdown without `--force` while a connected qube other than a preloaded disposable runs
  (also `qvm-shutdown --all --exclude ...`); `--force`, `qvm-shutdown --all` without `--exclude` (what dom0 runs at
  system shutdown) and a poweroff from inside sys-firewall don't wait for the connected qubes; `qvm-kill` destroys
  the domain. `--all` and a real system shutdown were not run (shared test machine); B5 runs the same forced path
  (qvm_shutdown.py#L77) on a qube and its firewall qube together.
- On a successful start, sys-firewall installs its default-drop tables before forwarding comes on; at shutdown it turns
  forwarding off before it removes them. Scope: stock Linux sys-firewall, IPv4 tested live, IPv6 from code only.
- Fail-open cases: qubes-firewall failing to start (on every start: unfiltered until fixed; once: until systemd's
  restart 5 s later creates the tables; both measured live with an early-attached client), and `systemctl stop` or
  `restart qubes-firewall` by root in sys-firewall (this issue, not a start-up or shutdown race).
- Not shown and so not claimed in the reply: that no client qube can make qubes-firewall fail. The proof page states
  only what was checked (the inputs `firewall.py` reads, a client stress run during rule changes).

## Live test matrix (bare-metal Qubes OS 4.3.2, stock packages, KSM off)
Observable: probe packets (allowed UDP, forbidden UDP to two hosts, forbidden TCP SYN, every 20 ms, new flow each)
arriving at the upstream qube, plus the firewall qube's own log of `ip_forward`, tables and interface counters.
Start: client started 0-10 s into the firewall qube's boot (10 runs), the same with the firewall's start stretched to
15 s by a `qubes-firewall.d` hook so the client is certainly sending first (5), disposable firewall qube (5), client
started while the firewall qube shuts down (5), injected start failure once and on every start (1 each).
Shutdown: plain (refused), `--force` (8), poweroff inside (5), `qvm-kill` (5), client and firewall qube together with
`--force` as `--all` does (5); after each, the firewall qube starts again with the client running (reattach path).
Run time: restart x5, SIGKILL x3, a Python exception, reload x10; netvm change to a fresh firewall qube (5) and back to
one holding the client's old rules (10); client stress during rule changes (2).
Contingency (stop rule): any forbidden packet in a start-up or shutdown case reverses the answer; the plan comes back
to the council before anything is edited, and the finding is reported with its trace. Untested cases are named on
the proof page (IPv6, real `--all` and system shutdown, a client that exhausts sys-firewall's memory).

## Content of the reply (no word target; tightened by the D0 checks)
1. The verdict for ryrona2, scoped to a qubes-firewall that starts. 2. Where dom0 doesn't enforce each order (a qube
started while sys-firewall still boots; forced shutdowns, `--all`, a poweroff inside). 3. The mechanism, one sentence
each for start and shutdown, unit names linked to their lines. 4. The exception: a failed start (#2248), plus a clause
for the manual stop/restart this issue is about. 5. What ran and what didn't, in one sentence, with at most two
counts labelled as on the proof page. 6. The proof link. 7. `Written with AI assistance.`
Terms: "a qube connected to sys-firewall" (dom0's wording, net.py#L428); "no packet that the qube's rules block got
through" instead of "leak-free". The old sentence "no connected qube can cause that failure" is left out.
A claim table (reply sentence -> run case and counts, or code permalink) goes into reply/CLAIMS.md with the draft.

## Options
A. Edit 7695607994 in place: answer first in plain prose (the two orders, then what keeps traffic in), the fail-open
   cases, one sentence on what was run, one link to the proof page with the full case table, code links and per-run
   counts. No table in the reply; no word target, tightened by the D0 checks.
B. Edit in place with the full case table visible: complete, but buries the answer.
C. Leave 7695607994 and post a new comment: notifies ryrona2 again, but also every subscriber, including the reporter
   who refused AI discussion, and leaves the wrong answer visible unless it is edited too.

## Trade-offs
- A keeps one comment in its current state (AGENTS rule 4, D2.9); an in-place edit sends no new notification, so
  ryrona2 sees the corrected answer only on the page (the lane brief asks for an in-place edit; the judge may decide
  otherwise if ryrona2 has replied by then).
- B answers every corner case on the page but hides the answer; C adds noise and leaves a wrong claim in place.

## Maintainers' preference (evidence)
- qubes-description-quality D5.1 (answer first, a few sentences, one reference) and D6 9a (every number in the visible
  text appears on the linked page); project replies are short (core-team issue replies median 32 words, ISSUES.md).
- Readability: Marek on our text, "it's really hard to read" (https://github.com/QubesOS/qubes-core-vchan-xen/pull/48);
  ben-grande, "reading descriptions feels like a burden" (https://github.com/QubesOS/qubes-core-admin/pull/905);
  marmarta praising a concise AI-assisted description (https://github.com/QubesOS/qubes-manager/pull/470); reply
  sizes in PRS.md section 5 (maintainers' and regular contributors' p90: 62 and 90 words).
- Maintainers answer with "a link to the commit or the doc" (https://github.com/QubesOS/qubes-issues/issues/11046),
  so the mechanism sentence links the QubesOS unit lines; the proof link carries the runs.
- Disclosure: `Written with AI assistance.` as the last line (AGENTS.md rule 7); no model names in public posts
  (AGENTS.md rule 4).
- The reporter wrote that they won't discuss with machines (comment 7691049352), so the reply addresses only ryrona2.
- ryrona2 said fail open or closed doesn't matter if start-up and shutdown are leak safe; the reply ends on the case
  where it does matter (a failed start, tracked in #2248), without arguing for a direction; no PR offer (D5.1). The
  reply doesn't say what kind a #2248 fix is (that issue carries the maintainers' `security` label).
- Pre-edit gate (for the judge): re-read the live thread; if anyone replied to or quoted 7695607994, don't overwrite it.

## Choice
Option A, plain prose, written by Claude Opus 5.5 from FACTS.md and ANSWER.md after the live runs; proof page written
by Claude Opus 5.5 with role names only, published by the judge; the reply's single link is the published README
permalink (placeholder `<PROOF_URL>` until then).

## Decisions after round 2
- Disclosure: the 14 Dec rule (global AGENTS.md rule 4, description-quality D6 row 12) requires the steps and models on
  a comment; the reply ends "Written with AI assistance (code analysis, tests and text by Claude Opus 5.5; review by
  GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2)." (models from the transcript and the council folders).
- Writer: the brief named Claude Opus 5.5 and predates the rule that names Claude Fable 5.2 first; the text is Opus's,
  the disclosure says so, and the queue item asks the judge to decide whether a Fable writer pass is wanted.
- The shutdown count's label covers what ran: "23 forced shutdowns, poweroffs and kills of the firewall qube with the
  qube connected" (README row changed to the same words).
