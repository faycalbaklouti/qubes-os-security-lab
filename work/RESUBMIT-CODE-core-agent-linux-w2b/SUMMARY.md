# RESUBMIT-CODE-core-agent-linux-w2b: summary (15 Dec 2026)

Brief: bring our open PRs QubesOS/qubes-core-agent-linux#711, #712, #714, #715 and #716 in line with the rules of
14 Dec, as their code author. Every PR has a decision, a clean shape round on the tree that would ship, and a queue
item. No person has commented on or reviewed any of the five PRs (GitHub snapshot of 13:08 UTC on 15 Dec: only the
Codecov bot), so every item has an empty `not_before`. Nothing was pushed, posted or mailed from this lane.

| PR | Keep or rewrite | Diff against main 573c5c05, before and after | Tests | Proof | Queue item |
|---|---|---|---|---|---|
| [#711](https://github.com/QubesOS/qubes-core-agent-linux/pull/711) DNS conntrack `[bug:mid]` | rewrite | 3 files +263 -2 -> 1 file +11 -1 | `./run-tests` 35 OK and CI's shellcheck line on main and on d11c2dec; live on bare-metal Qubes OS 4.3.2: released package, the commit, control build of v4.3.48, NetworkManager trigger, Debian 13 net qube with a .deb | `proof-for-publish/QubesOS__qubes-core-agent-linux__711-dns-conntrack/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-agent-linux-w2b-711.json`, pr-revision, commit d11c2dec, tree 326210b1 |
| [#712](https://github.com/QubesOS/qubes-core-agent-linux/pull/712) pacman master key `[sec:high]` | rewrite | 4 files +740 -1 -> 1 file +27 | `./run-tests` 35 OK and CI's shellcheck line on main and on d2ff8498; 11 container cases on the R4.3 and the R4.2 keyring; live on nested Qubes OS 4.3.2 with the published template: control twice, final package (pkgrel 5) with upgrade, second upgrade, restart, app qube, normal user, hand-added key, one transaction with archlinux-keyring, full `pacman -Syu` | `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-agent-linux-w2b-712.json`, pr-revision, commit d2ff8498, tree a65edfa3 |
| [#714](https://github.com/QubesOS/qubes-core-agent-linux/pull/714) IPv6 `meta l4proto` `[bug:low]` | keep (message-only re-commit) | 2 files +5 -5 -> the same tree | `./run-tests` and shellcheck on main and on 1b2fef59; three arms of `qubesagent.test_firewall`; nft 1.1.6 loads the generated rules; the live proof of 12 Dec is for this exact tree | [tracker proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md) (published) | `...-714.json`, pr-keep, commit 1b2fef59, tree ed6659f6 |
| [#715](https://github.com/QubesOS/qubes-core-agent-linux/pull/715) qubes-open desktop entries `[sec:mid]` | keep (tool trailer removed) | 1 file +8 -> the same tree | `./run-tests` and shellcheck on main and on 032b7322; the live proof of 12 Dec is for this exact tree | [tracker proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md) (published) | `...-715.json`, pr-keep, commit 032b7322, tree ed0ed97a |
| [#716](https://github.com/QubesOS/qubes-core-agent-linux/pull/716) copy errors in a dialog `[bug:mid]` | keep (subject shortened) | 1 file +18 -3 -> the same tree | `./run-tests` and shellcheck on main and on 8ea20ab1; stub check of the captured stderr (a limit, recorded); the live proof of 12 Dec is for this exact tree | [tracker proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c5681caf5800eb3e592ca97fe99f939a31dd7141/proofs/QubesOS__qubes-issues__10621/README.md) (published) | `...-716.json`, pr-keep, commit 8ea20ab1, tree 236b1bcf |

All five bundles are one commit on main 573c5c05, authored and committed by faycalbaklouti
<133955468+faycalbaklouti@users.noreply.github.com>, unsigned, with no Co-authored-by trailer (read back from each
bundle on the lab host on 15 Dec).

## Shape rounds on the queued trees

| PR | Council round | Tree | Result | Critics that said ship |
|---|---|---|---|---|
| #711 | RCALW2B-711 round 4 | 326210b1 | clean, 2 valid | Gemini 4 Carbon (the other family), Claude Opus 5.5 |
| #712 | RCALW2B-712 round 6 | a65edfa3 | clean, 3 valid | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |
| #714 | RCALW2B-714 round 2 | ed6659f6 | clean, 3 valid | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |
| #715 | RCALW2B-715 round 1 | ed0ed97a | clean, 3 valid | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |
| #716 | RCALW2B-716 round 2 | 236b1bcf | clean, 3 valid | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 |

Council records: aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RCALW2B-<n>/, every round with SUMMARY.md and
RESPONSES.md; the lane's copies of the answers are PR-<n>/round-<k>-RESPONSES.md.

## Which model wrote what

- #711: code and commit message by Claude Fable 5.2 (d11c2dec). DECISION.md, FACTS.md, push.md, the item and the proof
  README by Claude Opus 5.5 after a provider fallback on 14 Dec.
- #712: Claude Fable 5.2 wrote commit ca6cb7d9 (the design, the block, its comments and the first message). Claude
  Opus 5.5 made the round-3 changes during that fallback and the round-4 changes under the user's writer rule of
  15 Dec (Fable 5.2 and 5.1 unavailable); DECISION.md lists the lines. The answers of rounds 3-6, DECISION.md,
  FACTS.md, push.md, the item and the proof README are by Claude Opus 5.5.
- #714: the tree is the posted one. Claude Fable 5.2 wrote the change again from the problem statement and got the
  same tree byte for byte; the commit message is Fable's.
- #715 and #716: the changes were written by Claude Opus 5.5 on 12 Dec and kept by Claude Fable 5.2 as code author;
  only the commit messages changed (Fable).
- No Gemini model wrote any part of the queued commits or of this lane's texts. The heads now on #711 and #712 were
  written by Gemini 4 Carbon and Gemini 4 Neon; the revisions replace them.

## For the judge

- Non-security revisions (#711, #714, #716): these change our own open PRs and add no new submission. Whether they go
  out now under the user's stop on non-security submissions of 14 Dec is the judge's call; each item says so.
- Proof folders to publish: `proof-for-publish/QubesOS__qubes-core-agent-linux__711-dns-conntrack/` and
  `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/`. Their READMEs pass `style-check --kind
  issue` with 0 failures. The warnings are the PR titles' component prefixes (both) and, for 712, the one-line
  model line.
- The texts (PR bodies) are for the prose step, from each PR's FACTS.md.
- Tracker notes, nothing queued for them: `TRACKER-NOTES.md` (the unused `dns` argument in qubes-setup-dnat-to-ns,
  the two streams of the checker in #716, `echo` of the file name in #715, council slot waits).

## Limits

- #712: no R4.2 template ran live; its keyring ran in the container cases. A key signed only with the published key
  (possible only with the ramfs unmounted) probably loses its validity after the repair; not tested (FACTS.md 16a).
- #714, #715, #716: the live proofs are from 12 Dec on the same trees and were not run again.
- #711: its shape round had one valid critic from another family than the code's author (Gemini 4 Carbon).

## Lab hosts

The private nested lab on e2e1 (/srv/e2e/rccal), used for #712, was removed on 15 Dec: its qemu stopped, no process
names the folder, and the folder is gone (the shared base image is untouched). The bare-metal host's qubes and work
folder of this lane were removed on 14 Dec; aws3, aws4, perf2bm and perf3bm hold nothing of this lane. On aws2 the
lane keeps its own folder and the CI images localhost/rccal-ci-f44 and rccal-ci-f44b for re-runs; its scratch
under /var/tmp is removed.
