# Claim table for reply.md (each visible sentence -> its evidence)

Proof page: proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown/README.md (published by the judge;
`<PROOF_URL>` in the reply is its permalink). AGENT/ADMIN/CLIENT permalinks as in FACTS.md.

Start count (corrected in round 6): of the 20 start-up runs, 16 began while the firewall qube booted and 4 after it had
finished starting (start-timing.txt in the proof folder). Every count below, quotes of earlier drafts included, was
updated to 16 in place.

| # | Sentence (short form) | Evidence | Same label on the proof page |
|---|---|---|---|
| 1 | dom0 doesn't enforce either order, but with a `qubes-firewall` that starts, no blocked packet got through while sys-firewall started or shut down in our tests | code: ADMIN qubesvm.py#L1453-L1460 (start), net.py#L411-L431 + CLIENT qvm_shutdown.py#L77 (shutdown); runs: 16 starts while the firewall qube booted (A1 7, A2 5, A3 4; 4 more A1/A3 starts came after it had finished) and 23 shutdowns (B2 8, B3 5, B4 5, B5 5), 0 / 0 / 0 each; failed-start runs A5 are the stated exception | README "Results" rows 1 and 4 |
| 2 | dom0 starts a qube right away when its net qube is still booting | code: qubesvm.py#L1453-L1460, #L2501-L2526; runs: A1-A3 events ("qvm-start client returned" before the firewall qube's start returned; A2-d0 by 12.8 s) | README "What the code does", the bullet linking qubesvm.py lines 1453-1460; runs/*/events.log |
| 3 | dom0 refuses a plain `qvm-shutdown sys-firewall` while connected qubes run; `--force`, `--all` (system shutdown) and a poweroff inside don't wait | code: net.py#L411-L431 (refusal unless force; preloaded disposables excepted, on the proof page), qvm_shutdown.py#L77, qubes-core.service#L13; runs: B1 (refused), B2 (force), B3 (poweroff inside), B5 (forced together) | README "Results" rows 4 and 5; "What the code does", the bullets linking net.py lines 411-431 and qvm_shutdown.py line 77 |
| 4 | Inside sys-firewall, `qubes-network` turns forwarding on only after `qubes-firewall` has created its drop-by-default tables, and turns it off before `qubes-firewall` deletes them | code: AGENT qubes-firewall.service#L5, #L8; firewall.py#L350-L354, #L650-L680; network-proxy-setup.sh#L19; qubes-network.service#L10-L11; network-proxy-stop.sh#L3-L7; firewall.py#L682-L687; runs: A2 slow-start logs (ip_forward 0, tables present, packets arriving); console stop order 46 of 46 | README "What the code does", the bullets linking the setup script (line 19), the unit file (lines 5-8), the stop script and the console extract; console-stop-order-firewall.txt |
| 5 | If `qubes-firewall` fails to start, `qubes-network` still turns forwarding on, and the connected qubes' own rules don't apply until the service runs (#2248) | code: qubes-network.service#L1-L11 (no Requires), qubes-ipv4.nft#L22-L28, qubes-firewall.service#L10-L11; runs: A5-fail-once 133 / 133 / 27 (until systemd's restart), A5-fail-always 1768 / 1768 / 353 | README "Results" rows "failing to start once" and "on every start"; "What the code does", the bullet linking qubes-network.service and the base ruleset (lines 22-28) |
| 6 | That case, and stopping or restarting the service by hand as in this issue, is where failing closed matters | runs: C1 15 / 15 / 5 in 5 restarts; code firewall.py#L405, #L682-L687 | README "Results" row "restart, 5 times"; "What the code does", the bullet linking the daemon's line 405 |
| 7 | On Qubes OS 4.3.2 with stock packages, no blocked packet got through in 16 starts of a qube while its firewall qube was booting (5 sending before forwarding came on), or in 23 shutdowns of the firewall qube with the qube connected | runs as in 1; env: dom0-env.txt, template-env.txt (rpm -V clean apart from the proxy config) | README "Results": "Starts of a qube while its firewall qube was booting" 16; "of which the qube was sending before forwarding came on" 5; "Forced shutdowns, poweroffs and kills of the firewall qube while the qube was connected and sending" 23 |
| 8 | We didn't run `qvm-shutdown --all` or a system shutdown themselves; both take the same forced path | code: qvm_shutdown.py#L77, qubes-core.service#L13; runs: B5 | README "Results" row 4 ("as `qvm-shutdown --all` does"), "Not covered" |
| 9 | Counts per run, logs and code links are in the test record | proof page | - |

## Revision after round 2 (sentences as in reply.md now)
- S1 "dom0 doesn't guarantee either order. But in our tests, nothing that a qube's firewall rules block got through while its firewall qube started or shut down, unless `qubes-firewall` failed to start." -> rows 1, 5 and 7 above; A5 runs are the "unless" (133 / 133 / 27 and 1768 / 1768 / 353).
- S3 "It refuses `qvm-shutdown sys-firewall` while connected qubes other than preloaded disposables run." -> net.py#L411-L431 (#L420-L424 for preloaded disposables); B1.
- S6 "If `qubes-firewall` fails before creating its tables, `qubes-network` still turns forwarding on, and no qube's firewall rules apply until the service runs (#2248)." -> qubes-network.service#L1-L11, qubes-ipv4.nft#L22-L28 (the base table still drops forwarding to connected qubes and invalid packets; the per-qube chains are what is missing); A5 runs (injected import failure, before init()).
- S7 "Stopping or restarting `qubes-firewall` by hand, as in this issue, does the same." -> firewall.py#L405, #L682-L687; C1 15 / 15 / 5.
- S9-S10 "We tested on Qubes OS 4.3.2 with stock packages, IPv4 only, and a firewall qube set up like sys-firewall. The runs were 16 starts ... and 23 forced shutdowns, poweroffs and kills ..." -> README rows "Starts of a qube while its firewall qube was booting" (16) and "Forced shutdowns, poweroffs and kills of the firewall qube with the qube connected" (23, label changed to match).
- S11 "In 5 of the starts, a `qubes-firewall.d` hook held `qubes-firewall` back for 15 s ..." -> README row "of which the qube was sending before forwarding came on" (5) and "How it was tested", stretched start.
- S12 "We didn't run `qvm-shutdown --all` or a system shutdown, which set `force` like our `--force` runs." -> qvm_shutdown.py#L77, qubes-core.service#L13; README "Not covered".
- Disclosure: lane transcript (out.jsonl and the session file) shows only anthropic/claude-opus-5-5 for every assistant message; council round folders name the critics (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2).

## Final text (round 4) - each sentence and its evidence
1. "dom0 doesn't guarantee either order." -> qubesvm.py#L1453-L1460 (start), net.py#L411-L431 + qvm_shutdown.py#L77 (shutdown).
2. "packets that a qube's firewall rules block never got through while its firewall qube started or shut down, except when I made `qubes-firewall` fail at start." -> A1-A3 (20 start-up runs, 16 while the firewall qube booted), B2-B5 (23): 0 / 0 / 0; A5 (2, injected): 133 / 133 / 27 and 1768 / 1768 / 353.
3. "dom0 starts a qube without waiting when its net qube is already booting." -> qubesvm.py#L1453-L1460, #L2501-L2526; A2-d0 events (client started 12.8 s before its firewall qube).
4. "dom0 refuses `qvm-shutdown sys-firewall` while connected qubes other than preloaded disposables run." -> net.py#L411-L431, #L420-L424; B1.
5. "A forced shutdown doesn't wait for them, and at system shutdown dom0 runs `qvm-shutdown --all`, which forces the shutdown." -> net.py#L425-L431 (force), qvm_shutdown.py#L77, qubes-core.service#L13; B2.
6. "A poweroff from inside sys-firewall doesn't wait either." -> the guest-initiated path never reaches qubesd's domain-pre-shutdown check; B3.
7. "When `qubes-firewall` starts successfully, `qubes-network` turns forwarding on only after its drop-by-default tables exist." -> qubes-firewall.service#L5-L8, firewall.py#L350-L354, #L650-L680, network-proxy-setup.sh#L19; A2 slow-start logs.
8. "At shutdown, `qubes-network` turns forwarding off before `qubes-firewall` deletes the tables." -> network-proxy-stop.sh#L3-L7, firewall.py#L682-L687; console 46 of 46.
9. "But `qubes-network` doesn't require that start to succeed." -> qubes-network.service#L1-L11 (no Requires=).
10. "If `qubes-firewall` fails before creating its tables, forwarding still comes on, and no qube's firewall rules apply until it starts (#2248)." -> qubes-ipv4.nft#L22-L28; A5.
11. "On a stop or restart by hand, as in this issue, `qubes-firewall` deletes its tables while forwarding stays on." -> firewall.py#L405, #L682-L687, #L696; C1 15 / 15 / 5.
12. "I tested IPv4 only, on Qubes OS 4.3.2 with stock packages and a firewall qube set up like sys-firewall." -> dom0-env.txt, template-env.txt, qubes-env.txt.
13. "The start-up results come from 16 starts of a qube while its firewall qube was booting." -> README row "Starts of a qube while its firewall qube was booting | 16".
14. "In 5 of those starts, a `qubes-firewall.d` hook delayed `qubes-firewall` so that the qube was already sending before forwarding came on." -> README row "of which the qube was sending before forwarding came on | 5"; A2 fw-end.txt slow-start logs (833-1939 packets over 5.1-11.8 s with ip_forward 0).
15. "The shutdown results come from 23 forced shutdowns, poweroffs and kills of the firewall qube while the qube was connected and sending." -> README row with the same words | 23 (B2 8, B3 5, B4 5, B5 5).
16. "The failed starts were 2 separate runs in which I injected an import failure into `qubes-firewall`." -> README rows "(injected)" x2; tools/sitecustomize.py.
17. "I didn't run `qvm-shutdown --all` or a system shutdown." -> README "Not covered".
18. "Both force the shutdown, so they should behave like my forced runs." -> qvm_shutdown.py#L77, qubes-core.service#L13 (inference from code, marked by "should").
19. Link sentence -> the published README permalink (<PROOF_URL>).
20. Disclosure -> lane transcript (Opus 5.5 only) and the critics' sessions (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 only).

## Wording after round 4 (same evidence as the final-text list above)
- Paragraph 1 sentence 2 now: "the firewall qube passed no packet that a connected qube's rules block while it started or shut down, except when I made `qubes-firewall` fail at start."
- Paragraph 3 order: start (tables before forwarding), "doesn't require that start to succeed", failed start (#2248), shutdown order, manual stop or restart.
- Paragraph 4 verbs: "I started a qube 16 times ...", "In 5 of those starts, I delayed `qubes-firewall` ...", "I also stopped the firewall qube 23 times with forced shutdowns, poweroffs and kills while a connected qube was sending.", "The 2 failed starts were separate runs ...", "Both use force, so they should behave like my 5 runs that forced a qube and its firewall qube down together." Each number is on the README under the row labels checked by the script in reply/ (all six present).

## Final wording (round 6 artifact; supersedes the round-4 lines above where they differ)
- P1: "But in my tests, while the firewall qube started or shut down, it passed no packet that a connected qube's rules block, except when I made `qubes-firewall` fail at start." -> A1-A3 (20 start-up runs, 16 while the firewall qube booted), B2-B5 (23): 0 / 0 / 0; A5 (2 injected runs): 133 / 133 / 27 and 1768 / 1768 / 353.
- P2: "A forced shutdown doesn't wait for connected qubes." -> net.py#L411-L431 (the check is skipped with force), B2. "At system shutdown, dom0 runs `qvm-shutdown --all`, which uses force for every qube." -> qubes-core.service#L13, qvm_shutdown.py#L77. "A poweroff from inside the firewall qube doesn't wait either." -> B3.
- P4 row 16 (replaces "The 2 failed starts were separate runs ..."): "The failed starts were 2 separate runs in which I injected an import failure into `qubes-firewall`, one failing once and one on every start." -> README rows "`qubes-firewall` failing to start once (injected) | 1" and "failing on every start (injected) | 1"; tools/sitecustomize.py.
- P4: "Both use force, so they should behave like the 5 of those 23 stops that forced a qube and its firewall qube down together." -> README "5 with the qube and its firewall qube forced in one call" inside the 23 (8 + 5 + 5 + 5); inference marked with "should"; qvm_shutdown.py#L77, #L83-L98.

## Round-6 correction (the lines above now say 16 as well)
- P4: "I started a qube 16 times while its firewall qube was booting." -> start-timing.txt (proof folder; logs/start-runs-classified.txt on the lab host): in 16 of the 20 start-up runs (A1 7, A2 5, A3 4) dom0 got the qube's start request while the firewall qube was Transient, 0.1-20.2 s before `qubes-network` finished; in 4 (A1-fw-d6, d8, d10, A3-dfw-d6) 1.1-5.1 s after it had finished. README rows "Starts of a qube while its firewall qube was booting | 16" and "Starts of a qube 1-5 s after its firewall qube had finished starting | 4"; runs.md labels from summarize.py, which reads the state in each run's events.log. The 5 delayed starts (A2) are among the 16.
- P1's zero result covers all 20 start-up runs and the 23 stops (0 / 0 / 0 in each); the reply counts only the 16 as tests of the start-up order.
- P4: "Both use force, so they should behave like the 5 of those 23 stops in which I forced a qube and its firewall qube down together." -> README "5 with the qube and its firewall qube forced in one call" (B5).
