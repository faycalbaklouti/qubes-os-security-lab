# SUMMARY: RESUBMIT-V3-Whonix-whonix-firewall-2

Writer and implementer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). This lane's transcripts have 439 assistant
messages, all from that model, with no refusal fallback. Fable was unavailable at lane start (writer gate, 15 Dec rule).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/whonix-firewall#23](https://github.com/Whonix/whonix-firewall/pull/23) | rewrite | 1 (`39a826a4`, tree `1d327263`; no test commit, because the repository's tests don't run `enable-firewall` and the property needs kernel nftables) | `1 file changed, 20 insertions(+)` -> `1 file changed, 4 insertions(+), 1 deletion(-)` | dry-run suite 95/0 and errexit test on master and on the commit, 14 rulesets byte-identical; shellcheck clean; function arms (master 7, change 1, reverted 7, fallback 7, boot 1 transactions); live run on Qubes OS 4.3.2: stock 95/73, change 0/0/0, master build 55/56 probe packets on the uplink, Tor after every recovery, workstation 7 -> 1 | `proof-for-publish/Whonix__whonix-firewall__23-one-transaction/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-Whonix-whonix-firewall-2-PR-23.json` (`pr-revision`) |

## Why it was rewritten

The open head `2b646a40` wrote the nine lockdown statements twice: once in a heredoc and once as the fallback commands.
It also carried `Co-authored-by: sisyphus-dev-ai`, and its code has no session record on aws2. The revision keeps
`firewall_lockdown()` unchanged. `on_failure()` runs that function with `nftables_cmd="echo"` and pipes its output to
`nft --file -`, with the old commands as the fallback (`PR-23/DECISION.md`). The earlier rework
RESUBMIT-CODE-Whonix-whonix-firewall-w2 reached the same design, but it left no transcript, so this lane wrote the code
again. Only its test kit was reused, adapted to new qube names, with a quoting fix.

## Council record

- Code item `RESUBMIT-V3-Whonix-whonix-firewall-2-PR-23`. Round 1 plan: 3 blocking points, answered by measuring the
  boot-path timing, stating the fallback limit visibly and changing the fold layout. Round 2 patch: 2 blocking points,
  answered by the live run and a reworded commit message; the tree didn't change. Round 3 shape: `ship` for tree
  `1d3272632fc8c6efa5de4444a84ae520116e4954`, recorded in `round-3/TREE.txt`. All rounds were run by GPT 6.3 Astra
  and each has its RESPONSES.md.
- Body item `RESUBMIT-V3-Whonix-whonix-firewall-2-PR-23-body`. Round 1 was cut-only: clean, all 10 cuts taken, no fact
  restored, only the leading blank line removed. RESPONSES.md is filed. The final body and title are the round's
  `cut-body.md` and `cut-title.txt`.

## Style checks and WARN answers

- Commit message: 0 FAIL, 0 WARN. Shape (`--kind shape --git`): 0 FAIL, 0 WARN.
- Body: 0 FAIL, 1 WARN. The W11 identifier-density warning is on the sentence naming `on_failure()`,
  `firewall_lockdown()`, `nftables_cmd="echo"` and `nft --file -`. A maintainer needs those four names to read the
  one-line diff.
- Proof README: 0 FAIL, 9 WARN, all W11, S11 or W12. They fall on the tree hash line, the qube names in parentheses, the
  file list and the test-script names. A proof page has to name these, so I left them.
- The comment-checker hook flagged the usage headers of the lab scripts. Those are internal test harness, not submitted
  code, and each header is the script's only documentation.

## Live run

The first attempt on e2e1-lab2 failed: dom0 had 104 MB free and the gateway never reached qrexec. The qubes and the
policy were removed (SWAP.log END 07:04:42Z). e2e1-lab3 had no internet, so it was not used. The run then went on the
main lab (boot_id bc0c5942) with the throwaway qubes `rv3wfw2-gw` and `rv3wfw2-ws`, shown as `test-gw` and `test-ws` in
the public logs. The workstation needed `qrexec_timeout` 600 to boot. Everything created was removed (SWAP.log END
07:50:34Z: 0 qubes, 0 domains, 0 policy files, kit gone). Stock on that lab is the template's 3:18.9-1. Its lockdown
has the same nine statements as master, so the master-build arm is the exact before/after pair: those two packages
differ only in `enable-firewall`. The probes' own JSON counters weren't written because uid 1000 can't write into the
kit folder. The counts in the proof come from the captures, as the README says.

## Models for each step (also in the item's `models` field)

| step | model | source |
|---|---|---|
| finding | Gemini 4 Neon (forum report by viajred first) | attribution.json (EXP-U15) |
| verification (13 Dec) | Claude Fable 5.2 | attribution.json (EXP-U15-ver, self-report) |
| verification (this lane) | Claude Opus 5.5 | this transcript |
| code (old head) | Claude Fable 5.2 | attribution.json (self-report) |
| code (this revision) | Claude Opus 5.5 | this transcript |
| review (earlier judge) | Claude Opus 5.5 | attribution.json (JQ-EXP-U15-ver) |
| review (this council: plan, patch, shape, prose) | GPT 6.3 Astra | COUNCIL records |
| text (body, title, commit message, proof README) | Claude Opus 5.5 (prose_writer clean session plus this lane), cuts by GPT 6.3 Astra | prose.log, COUNCIL -body |
| kind judgement | `[bug:low]`: Claude Fable 5.2 (EXP-U15-ver), confirmed by Claude Opus 5.5 and GPT 6.3 Astra | attribution.json, round 1 |

## For the judge or the user

- Whonix's PR template has a "Legal agreements accepted" checkbox. The prose writer had copied the template from the
  examples. I removed it, because ticking it is the account owner's statement, the same choice as the PR's current
  body and the other Whonix lanes.
- Duplicate check: our only items in this repository are #21 (issue), #22 and #23. Nothing else covers this change.

## Left on aws2

Scratch under `/srv/lanes/RESUBMIT-V3-Whonix-whonix-firewall-2/tmp/` (checkout, CI trees, logs). No container or VM
was left running.
