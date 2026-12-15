# Facts for the text of QubesOS/qubes-doc#1787 (revision of 14 Dec 2026)

For the prose step. Each line is one fact with its placement: V visible, F fold, P proof folder only, X drop; the letter in brackets is the reason a visible fact has (S symptom, C cause, W why this fix, T verification, L limit, R reference). Every number is in the file named with it. `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md` stands for the proof folder once the judge has published it: `proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/` in the tracker; in this lane it is `proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port/`.

## The change as it is now

- Commit `a7918c812f266cea01c90695e00db3c5a89345bb`, tree `a21020259af9b1281331ed85d577d952d69df073`, parent main `43dfee9c`. One file, 2 insertions, 2 deletions: `*` becomes `+444` in the policy rule of example 1 (line 217) and of example 2 (line 251) of `user/security-in-qubes/firewall.rst`. Nothing else changes. The two sentences the earlier head added after example 1 are gone.
- Commit subject: "Limit qubes.ConnectTCP examples to one port". Suggested PR title: the same words plus ` [sec:low]`. The title now on the PR is "Firewall: limit the qubes.ConnectTCP examples to port 444 [sec:low]".
- Kind and priority stay `sec:low` (judged on 14 Dec by the verifier lane and the second-family review; nothing in this revision changes the grounds).

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | The firewall page's recipe for opening one TCP port to another qube opens every port: with the `*` argument in its policy rule, the client qube can reach any service that listens on localhost in the target qube. | V [S] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/README.md`, first paragraph |
| 2 | Who: users who followed example 1 or 2 of "Opening a single TCP port to other network-isolated qube". | V [S] | page, lines 204-263 |
| 3 | Security grounds, attacker: a compromised client qube (the page calls it `untrusted`); it controls only its own qrexec calls. | V [S] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/README.md`, grounds section |
| 4 | Security grounds, boundary: the qrexec policy in dom0 between two qubes; the rule was meant to open one port. | V [S] | same |
| 5 | Security grounds, precondition: the user followed the recipe, and the target qube runs a second service on 127.0.0.1. The stock Fedora 44 app qube in the test listened on no 127.0.0.1 port (systemd-resolved listens on 127.0.0.53 and 127.0.0.54, which the service doesn't reach). | V [S] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/logs/connecttcp.txt` lines 30-33 |
| 6 | Security grounds, shown: on Qubes OS 4.3.2 a service on port 8443, named in no policy rule, answered `untrusted`. | V [S] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/logs/connecttcp.txt` lines 41-75 |
| 7 | Cause: the rules of examples 1 and 2 use `*` as the argument, which matches every port. | V [C] | page at main, lines 217, 251 |
| 8 | Second effect of the same rule: with example 1's rule above it, example 3's `+445` rule never matches; port 445 was answered by `mytcp-service` instead of `mytcp-service-bis`. | V [C] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/logs/connecttcp.txt` lines 96-114 |
| 9 | The change: both rules use `+444`, as example 3 uses `+445`. | V [W] | diff |
| 10 | With the change dom0 refused port 8443 under example 1's rule and under example 2's rule (`denied by policy /etc/qubes/policy.d/90-default.policy:22`). | V [T] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/logs/connecttcp.txt` lines 116-174 |
| 11 | Examples 1 to 4 work with the change; example 4 after its lines were put into `rc.local` and the qube was restarted. | V [T] | lines 116-229 |
| 12 | With the change reverted, port 8443 answered again under both rules, and port 445 went to `mytcp-service` again. | F | lines 231-278 |
| 13 | Where it ran: Qubes OS 4.3.2 on bare metal, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, three throwaway qubes on `fedora-44-xfce`. | V [T], release only; versions F | lines 2-28 |
| 14 | The documentation builds as Read the Docs builds it, with 0 warnings on main and with the change. | F | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/logs/sphinx-build.txt` |
| 15 | Not tested: Debian templates; the `sys-gui-vnc` setup that `gui-domain.rst` sends to this section. | V [L], one of the two at most | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/README.md` |
| 16 | `r4.3` has the same file (blob `7db65f79`); the commit applies there unchanged. | V [R] | lane log `logs/ci-build.txt` and the check in NOTES.md |
| 17 | No issue exists for this; nothing to reference. | X | search of 14 Dec, 14:10 UTC |
| 18 | History: the examples were written for the R4.0 policy files; commit `86502a39` (2022) turned them into lines of one file, where the first match wins. | P | `context/EVIDENCE.md` |
| 19 | With the page's rule dom0 also allowed a call to port 22, where nothing listened. | P | lines 41-75 |
| 20 | The run was repeated three times with the same results; only the third, under the test host's lock, is published. | X | lane log |

## Folds (one per run, each summary says what it proves)

| Fold | Lines of `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/logs/connecttcp.txt` |
|---|---|
| Page as written: port 8443 is reached under example 1 and example 2, and example 3's port 445 goes to `mytcp-service` | 2-114 (environment, qubes, listeners, services, the three "Page as written" sections) |
| With this change: port 8443 is refused under both rules, and examples 1 to 4 work | 116-229 |
| Change reverted: port 8443 is reached again, port 445 goes to `mytcp-service` again | 231-278 |
| Documentation build: 0 warnings on main and with this change | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md/logs/sphinx-build.txt`, whole file |

The log is 290 lines; with all four folds the body stays far below GitHub's 65,536-character limit.

The four folds are ready in `PR-1787/traces.md` (16,160 characters), cut from the published logs by these line ranges with `scripts/make-traces.py`. The summaries are suggestions for the prose step.

## Model record for the `Models used:` line

| Step | Model | Source of the record |
|---|---|---|
| finding | recorded as a Claude model, lane EXP-U28 (13 Dec) | `JUDGE-QUEUE/done/EXP-U28-qubes-doc-connecttcp-single-port.md` says "audit and verification by Claude models (EXP-U28, EXP-U28-ver, Fable 5.2)". The lane's own files name no model and its transcript is not on aws2 or the lab host. The judge has to read it from the workstation's session store before the line is written. |
| verification | Claude Fable 5.2 | EXP-U28-ver `SUMMARY.md`, section "Model": "Every step was done by `anthropic/claude-fable-5-2`"; the re-run of 14 Dec 15:05 UTC is this lane, see next row |
| patch | Claude Fable 5.2 | this lane, `/srv/lanes/RESUBMIT-CODE-doc/out.jsonl`: every assistant message so far is `anthropic/claude-fable-5-2` (count in SUMMARY.md, taken at the end) |
| review | Gemini 4 Neon (review of 14 Dec, lane EXP-U28-DOC-GEMINI-REVIEW, 23 of 23 messages); GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (council rounds on plan and patch); the shape round's critics | lane transcript; `council/RESUBMIT-doc-1787/round-*/SUMMARY.md` |
| text | the model of the prose step | to be filled by that step |

Claude Opus 5.5 wrote the body that is on the PR now and committed the first head (judge session JQ-EXP-U28-DOC). Neither is part of the revision, so it has no step in the line.

## Notes for the text (from council round 1, about the body now on the PR)

- "examples 2 to 4 work" contradicts its own fold; it is examples 1 to 4 (fact 11).
- "a stock app qube runs none" is broader than what was shown; use fact 5.
- Say that the attacker is a compromised qube.
- The body doesn't mention the example 3 effect, which is the point a documentation reviewer can check by reading the page (fact 8).
- Sentences the critics marked: two relative clauses between subject and verb in the grounds sentence; "This needs the recipe and a second service in that qube; a stock app qube runs none."; "This pins examples 1 and 2 ..."; a semicolon joining two results.
- Nothing about the removed sentences, earlier heads or who wrote what goes into the text. The page's qube names are fine in the visible text; the test host's names appear nowhere.
- Last lines: the `r4.3` clause, the `Models used:` line, then `Written with AI assistance.`
