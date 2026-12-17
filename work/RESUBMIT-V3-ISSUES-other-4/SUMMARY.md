# RESUBMIT-V3-ISSUES-other-4: SUMMARY

Author model of this lane: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; Fable 5.2 access constrained). Bodies written by Claude Fable 5.1 through `prose_writer.py` (writer gate picked it), edited by me where a fact had to be corrected or restored. Every council round ran on GPT 6.3 Astra.

| Issue | Result | Council | Queue item |
|---|---|---|---|
| [Kicksecure/open-link-confirmation#5](https://github.com/Kicksecure/open-link-confirmation/issues/5) | written (body only; title kept) | plan r1 clean; prose r2 blocking (fix not stated), r3 clean | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-4-open-link-confirmation-5.json` |
| [Kicksecure/privleap#11](https://github.com/Kicksecure/privleap/issues/11) | written (body only; title kept); quoted first sentence kept byte for byte | plan r1 blocking (answered); prose r2, r3 blocking (reader asked for a change); r4 `--kind issue` (granted by the orchestrator) clean | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-4-privleap-11.json` |
| [Kicksecure/sdwdate#60](https://github.com/Kicksecure/sdwdate/issues/60) | written (body only; title kept); fixes two false statements in the live body | plan r1 blocking (answered); prose r2 clean | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-4-sdwdate-60.json` |
| [Kicksecure/systemcheck#7](https://github.com/Kicksecure/systemcheck/issues/7) | written (body and title) | plan r1 blocking (answered); prose r2 clean | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-4-systemcheck-7.json` |
| [Kicksecure/tor-control-panel#6](https://github.com/Kicksecure/tor-control-panel/issues/6) | written (body and title); steps re-run live as written | plan r1 blocking (answered); prose r2 clean | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-4-tor-control-panel-6.json` |

Council records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-other-4-<repo>-<number>/round-N/` (each round has SUMMARY.md and RESPONSES.md). Lane folders: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-other-4/ISSUE-<repo>-<number>/` (FACTS.md, PLAN.md, body.md, title.txt where changed, style-check.txt).

## privleap#11: round 4 (16 Dec, resume)

The orchestrator granted round 4 as `--kind issue`, which gates only on what goes wrong. Round 4 came back clean. The reader still found no change proposed, but that no longer blocks, and ArrayBolt3's fixes are on his branch. I rejected cut 1 because it rewrote the first sentence, which ArrayBolt3 quoted in two parts on 13 Dec. I accepted cut 2, the Expected line. The final body is the round-4 cut text with line 1 restored, as recorded in round-4/RESPONSES.md. Style-check: 0 FAIL, 5 WARN, the same as listed below for the earlier version: the lead, S11 and W11 sit on the quoted sentence, and S6 on the required disclosure sentence. The proof folder `Kicksecure__privleap__issue-11-v3` is not published yet, so the item's `proof` is that folder and the body has `PROOF_URL` once. Round 4 is also the GPT 6.3 Astra entry for this item in the model record below.

## Corrections of the live bodies (facts checked 16 Dec)

- sdwdate#60: the 8-hour grace (e9663cc) is in 3:29.7-1, not "3:29.6-1 and later" (git merge-base against tags 29.6-1 and 29.7-1); the comment on `CONSENSUS_FAST_GRACE_SECONDS` explains consensus publication gaps and doesn't name replay protection or the pool median; "survives reboots of sys-whonix" was not shown (only the bind-dir on the private volume). The old proof README repeats the release error, so the new proof folder replaces it.
- systemcheck#7: five rules, not four; four were exercised. The PR #8 proof README says all five removed commands returned 0 on base; its own log shows journalctl x2 exit 0, apparmor-info exit 1, anondate exit 4, dmesg not matched. The new proof folder states the exact results. Follow-up (not done here): the PR #8 proof README has that overstatement; the PR #8 body is correct.
- tor-control-panel#6: the steps are now runnable shell steps that do what the panel's `tcpl_write_torrc()` does, run exactly as written on 16 Dec as `user` in a throwaway Whonix-Gateway 18 qube on Qubes OS 4.3.2 with the master build (`tcp-write-torrc` SHA-256 `632557d2…`, same as the PR #7 base build). Five attempts were needed: the shipped template has tor-control-panel 1:8.3-1 and privleap 3:5.9-1 (no `tcp-write-torrc` action for `user`); the master build installed with `dpkg --force-depends --force-breaks` and the old anon-connection-wizard privleap file moved aside (duplicate action `tor-config-sane`). All of that is in the log and the README. The low-priority reason now rests on anon-gw-anonymizer-config's postinst (adds `user` to `debian-tor` for control-port access), not on the sandbox SETCONF baseline.

## Proof folders for the publisher

Under `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-other-4/proof-for-publish/`, each with a README.md written by Claude Opus 5.5; every body has `PROOF_URL` once, for that folder's README:

| Folder | Files |
|---|---|
| `Kicksecure__open-link-confirmation__issue-5-v3` | open-link-e2e.txt, browser-dashdash.txt, firefox-createprofile.txt (byte copies of the 12 Dec run) |
| `Kicksecure__privleap__issue-11-v3` | rerun-16dec.log (new), before-base.log (byte copy) — for the held item only |
| `Kicksecure__sdwdate__issue-60-v3` | sdwdate-harness.log, sys-whonix-live.log, test_replay_floor.py, sdwdate-floor-clamp.patch (byte copies; SHA-256 equal to the run's working files) |
| `Kicksecure__systemcheck__issue-7-v3` | before-base.log, after-head.log (byte copies of the PR #8 proof logs) |
| `Kicksecure__tor-control-panel__issue-6-v3` | live-16dec.log (new), pr7-before-base.log, sandbox-runs.log (byte copies) |

`git check-ignore` against the tracker: no file is ignored (the only hits are `!proofs/**/*.log` re-includes). Version strings that look like addresses (`Brave Browser <public-ip>` in browser-dashdash.txt, `tor <version>-…` in pr7-before-base.log) are already published in the tracker. The throwaway qubes were removed (`removed tcp6-repro-rv3`…`rv3e`, `removed privleap11-rv3`); the two shared templates used (`whonix-gateway-18`, `whonix-workstation-18`, the PR #7 test template `e2e-l5-gwt`) were not modified.

## Style-check WARNs on the final texts (0 FAIL on all five)

- All: S6 semicolon and long sentence on the last line: the required `Written with AI assistance: …` form.
- open-link-confirmation#5: W11 on "Adding `--` before `"$@"` would not be enough …": the two identifiers are what the sentence is about.
- privleap#11: lead names code, S11 and W11 on the first sentence: the maintainer quoted it, so it is kept byte for byte.
- sdwdate#60: lead names code (the first sentence names sdwdate and its status word `slow`); W11 on the mechanism sentence (the function name is how a maintainer finds the cause); S6 semicolon in step 2 ("…; run sdwdate once").
- systemcheck#7: lead names code (the sudoers path says which file); W11 on the privleap-config sentence and the list of the five rules (what a maintainer greps for); S6 semicolon on line 1 (two clauses about one config file).
- tor-control-panel#6: lead names code (the helper's name is the subject of the bug); W11 on the cause and Actual sentences (the two checks and the option are the observable names); S6 semicolons on line 3 (pointer to #7) and in Expected (two expected results).

## Examples used for the writer

No Kicksecure repository here has three answered issues by other authors, so the writer got three Kicksecure issues that the maintainers answered: privleap#4 (same repository for #11), kicksecure-base-files#2 and tb-updater#42 (files in `examples/`).

## Model record (this lane, from my transcript and the council records)

| Step | Model |
|---|---|
| Fact checks against master, tags and branches (git), proof-page audit | Claude Opus 5.5 |
| Live re-run tor-control-panel#6 (throwaway Whonix-Gateway 18 qube) | Claude Opus 5.5 |
| Live re-run privleap#11 (throwaway Whonix-Workstation 18 qube) | Claude Opus 5.5 |
| PLAN.md, FACTS.md, RESPONSES.md, proof READMEs, queue items | Claude Opus 5.5 |
| Issue bodies (clean context, `prose_writer.py`) | Claude Fable 5.1 (all five) |
| Factual corrections and restorations after writer and cuts | Claude Opus 5.5 |
| Council: plan critique (r1), cut-only critique and reader test (r2, r3) | GPT 6.3 Astra |
| Earlier steps (finding, verification, original text) | from `RESUBMIT-ATTRIB/attribution.json`, copied into each item's `models` field; `unknown` where it says so |

No refusal fallback answered in this lane: every model entry in the lane transcript (out.jsonl) is claude-opus-5-5, and all five writer runs report model=claude-fable-5-1.
