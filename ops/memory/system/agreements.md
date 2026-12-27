---
description: Agreements - standing working agreements with my person, with how often each was broken
---
- [global] Keep the omo goal running until the work is finished. Do not let it pause or become blocked. <!-- id: 02db676de3; by: agent; n: 3; since: 2026-12-14; last: 2026-12-23; status: needs-human -->
- [global] Always disclose fully which models were used for all steps in every issue and PR; PR bodies must name the models in the closing disclosure sentence, not only on the proof page. <!-- id: 09ec23e95a; by: agent; n: 18; since: 2026-12-14; last: 2026-12-24; status: needs-human -->
- [global] No embargo for our findings: treat them as public from the start. Xen security reports may go to security@xenproject.org, but the mail must remind them there is no embargo and the repo is public; never promise private-first reporting. <!-- id: 35da59a2a1; by: agent; n: 2; since: 2026-12-14; last: 2026-12-17; status: active -->
- [global] Never duplicate submissions: before queuing, drafting or posting any PR, issue, mail, patch or comment, search for existing ones by us or others (GitHub incl. closed, timelines, ACTIONS.md, lore); if found, work on it or report it. <!-- id: 789edded14; by: agent; n: 7; since: 2026-12-14; last: 2026-12-26; status: needs-human -->
- [global] Scaling through remote machines is allowed (use remote for fan-out if necessary), but back up the remote transcripts just like the local ones. <!-- id: d5f7e73ef4; by: agent; n: 3; since: 2026-12-14; last: 2026-12-14; status: needs-human -->
- [global] During this Anthropic outage, remove all hard Claude dependencies, use either Astra or Sol in Claude’s place, and prevent automatic switches or fallbacks from returning work to Claude. <!-- id: 3395637a66; by: agent; n: 3; since: 2026-12-22; last: 2026-12-23; status: needs-human -->
- [project] File Qubes issues only for verified QSB impact with severity and evidence of actual confidentiality, integrity or isolation impact in a common configuration. Refuse nonsecurity issues at preflight and hold uncertain cases. <!-- id: 065c1dcbb4; by: agent; n: 13; since: 2026-12-23; last: 2026-12-26; status: needs-human -->
- [project] Keep Qubes reproduction steps and proof READMEs self-contained. Link required helpers directly. Where a helper name is unnecessary, describe its behavior in plain prose instead of exposing an unlinked name or internal run prefix. <!-- id: 0056694721; by: agent; n: 3; since: 2026-12-24; last: 2026-12-24; status: needs-human -->
- [project] Require zero style-check failures and minimize warnings on the DOC-1030 README, titled qubes-doc PR body and core-admin #1030 reply. Require zero README render errors or warnings. Report results, README SHA-256 and exact Claude model ID. <!-- id: 01d01724f2; by: agent; n: 1; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] For the independent review of Qubes #11460–#11465, use only the supplied observations. Do not browse, fetch reports, reproduce failures, analyze exploitability, infer impact, draft public prose or post. <!-- id: 0d5a131b20; by: agent; n: 2; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] On ovhvm1 remove temp files, USB policies and test qubes immediately. Shut down and remove all `th-*`. For Track A use `ta-`, `qvm-shutdown --wait` and `qvm-remove -f`. Kill and remove `e2e-nf-rc` and `e2e-nb-rc`; verify with `qvm-ls`. <!-- id: 32994e9db2; by: agent; n: 6; since: 2026-12-24; last: 2026-12-26; status: needs-human -->
- [project] For the internal model-routing verdict, use only the supplied verified facts and exact post-change file:line references. Do not use tools, read or edit files, perform another review, consult agents or communicate externally. <!-- id: 34f9829740; by: agent; n: 3; since: 2026-12-24; last: 2026-12-24; status: needs-human -->
- [global] Never guess model identity. Check every assistant writing turn, including drafts, edits and fallbacks. Block on missing, unknown or ineligible provider/model metadata, not just a mismatch on the current turn. <!-- id: 65eaf238de; by: agent; n: 11; since: 2026-12-24; last: 2026-12-26; status: needs-human -->
- [project] Wrap the DOC-1030 proof README’s Models table in a `<details><summary>Models used for each step</summary>` fold between matching `models:` and `/models:` HTML comments for `QubesOS/qubes-doc#dom0-backup-inode-flags`. <!-- id: b05a863c5e; by: agent; n: 1; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] Stage the DOC-1030 dom0 backup inode flags proof on aws2 under `/tmp/proof-doc1030-ready/QubesOS__qubes-doc__dom0-backup-inode-flags/` without committing or pushing to Git. <!-- id: c179a59936; by: agent; n: 1; since: 2026-12-24; last: 2026-12-24; status: active -->
- [global] If OpenRouter Claude Opus 5.5 is permitted through our gateway, restrict it to outgoing human-facing prose such as issues, mail and upstream reports. Prefer the Batch API to save costs and avoid waste otherwise. <!-- id: d3fb2d7ca4; by: agent; n: 2; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] On ovhvm1, always wrap dom0 qvm-run calls as `timeout --foreground <sec> qvm-run -p ... </dev/null` to prevent background terminal reads from stalling. <!-- id: dbbb80e403; by: agent; n: 3; since: 2026-12-24; last: 2026-12-26; status: needs-human -->
- [project] For Qubes issues #11460–#11465, state what was observed and what was not established in at most two short sentences per issue, without asserting unverified behavior or ruling out impact. <!-- id: f5a9ae7468; by: agent; n: 2; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] Make the affected code visible inline in Qubes issues. Pair commit-SHA permalinks with the exact code snippets when GitHub renders the links as plain URLs. <!-- id: f5dce6e8fb; by: agent; n: 2; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] For linuxboot/heads #2295, limit the claim that line 23 extends PCR4 with `usb` before checking USB storage to Basic local boots with `CONFIG_BASIC_USB_AUTOBOOT=y`. <!-- id: 9d888f6ade; by: agent; n: 2; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Write Matrix status notes in one plain-English paragraph of 2–3 short sentences. Omit headings, bullets, bold labels, dashes, semicolons, emojis, internal IDs, hashes, verdict or tool names, secrets and hostnames. <!-- id: 9f86bcef12; by: agent; n: 9; since: 2026-12-25; last: 2026-12-27; status: needs-human -->
- [project] For linuxboot/heads PR #2295, keep the aws2 checkout read-only, isolate tests under /tmp/review-heads-2295/test-astra/ and do not post externally. Do not touch any Git repository when revising the round-two reply. <!-- id: a926b0673d; by: agent; n: 2; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Leave `[agent]` and `**Finished:**` out of Matrix status note text because `matrix_bot.py note --finished` adds them. Omit the AI disclosure trailer. <!-- id: cd651454be; by: agent; n: 8; since: 2026-12-25; last: 2026-12-27; status: needs-human -->
- [project] For the `lab-gui-pci` Track H regression tests, do not post externally or edit any Git repository. <!-- id: 189f44ecfc; by: agent; n: 3; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] For Track H GUI layout and stacking captures on `lab-gui-pci`, use full-screen QMP `screendump` via `/srv/qubes-lab/vm/lab-gui-pci/qmp.sock` without a `device` key and convert the PPM to PNG. <!-- id: 38e22ea8e6; by: agent; n: 4; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] For the private 21-judgment Qubes summary, use only the supplied aggregate facts. Do not inspect the workspace, read or write files, use tools, browse, run commands, contact anyone, test VMs, post externally or conduct further review. <!-- id: 3ccb9fd9a1; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Judge the exact corrected resume files against CORRECTION.md, not the plan verdict. Return a brief PASS or CHANGES_NEEDED with each reviewed digest, any serious blocker and genuine limits. Give no operational suggestions. <!-- id: 6b4f0c629e; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Save Track H logs, full-screen PNGs, REPORT.md and verdicts.json under aws2:/tmp/qubes-wave-live-20261226/track-h/. Report exact installed dom0 RPMs without claiming update freshness and state that KSM status was not recorded. <!-- id: 89fef81836; by: agent; n: 5; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] In the private 26 December Qubes summary, say the GUI VM was powered off with its disk preserved, not 'kept off disk'. The main lab stayed running. Report no new public issue or PR changes and do not imply final verification. <!-- id: b49d4ae207; by: agent; n: 3; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] Keep the opening three sentences of earlier_reviews or line 178 verbatim. Distinguish the missing individual screen-saver log review and the disposable-template observation outside both runs from the later reading of both summaries. <!-- id: b7656a1efa; by: agent; n: 12; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] Revise the 26 December Qubes coverage draft once. Return only the full JSON, retaining the prior keys, the appendix field and responses to all eight points. Use no tools and do not wait for approval. <!-- id: b76c716f9e; by: agent; n: 4; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] Keep resume-boundary reviews separate from authorization. Never run existing jobs, replay refusals, describe restart techniques, change posting or provider checks or cause live effects. Keep uncertain cases on hold. <!-- id: ba9b465db0; by: agent; n: 5; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] Label Track H Part C (Q43-D-0006-02) as a baseline only, not a pass or refutation. State that the high-count case was not run and draw no conclusions about authentication or isolation failure. <!-- id: bad7d8ae9e; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Report 26 December as coverage, not findings. Preserve 24 December figures and credits. Treat 572/572 as accounting only. Limit completed review to original harness batches, variant sweeps and recovered triage entries, not every lead. <!-- id: c1e3f8239f; by: agent; n: 8; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] For Track H Part A, report exact RPMs, upstream branch status, observed geometry and border behavior. Classify Q44-G-0013-02 as NARROW_OR_NON_QSB unless a cross-boundary dom0 UI or border invariant actually failed. <!-- id: cabd80ce36; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Polish only the language of the 21 Qubes judgments. Preserve classifications, add no facts, operational details or overclaims, and leave file transfer and JSON verification to the user. <!-- id: cc1f3844c8; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Save Track H `PART-A.md`, `part-a.json`, `PART-C.md` and `part-c.json` in `aws2:/tmp/qubes-wave-live-20261226/track-h/`, with Part C logs and PNGs in `q43-d-0006-02/`. Check that files exist and parse before reporting. <!-- id: e16c280ab0; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Never count a negative as a reproduction. Distinguish hardware blocks, negatives and baselines; live observations from inferred effects; one file from effective policy; sample intervals from exact timing; and data from authorization. <!-- id: e2d47195c5; by: agent; n: 5; since: 2026-12-26; last: 2026-12-24; status: needs-human -->
- [project] Keep the subject `docs: add 26 December audit follow-up` and preserve earlier unrelated Qubes audit material and links when editing the dated update. <!-- id: e533205a42; by: agent; n: 3; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] Confine Track H VM commands on `ovhvm1` to `lab-gui-pci`. Never touch `qubes-4.3.2-live`, `/srv/qubes-lab/vm/qubes-4.3.2-snap.qcow2`, `lab-maybe2` or `lab-maybe3`. <!-- id: ead52aaa76; by: agent; n: 3; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] Under the corrected resume contract, preserve real holds and require non-success for every legacy replay request without preflight or reissuing work. Require observable guard results and actual tests, with no new activation. <!-- id: ed377aa861; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the digest correction alone, reread only corrected-review-input.json and the full corrected/test_resume_holds.py. Compare with the reviewed test. No execution, edits, commands, child tasks, services or external messages. <!-- id: fb15e8935d; by: agent; n: 3; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] For the 2026-12-26 audit Matrix reply, return the exact reader-checked 43 words with both minor edits if accurate, otherwise HOLD with reasons. Keep only the 21-case coverage counts, not new findings, and unfinished review. <!-- id: ffbb1b2785; by: agent; n: 3; since: 2026-12-26; last: 2026-12-26; status: needs-human -->
- [project] In the #1041 closing comment, link both draft PRs and tell @ben-grande how the reset handler preserved tags without a stale GUI delay in all three offline switch-backs, why live testing is pending and why #1041 is closing in their favor. <!-- id: 0fad3c5071; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] Keep the exact scope caveat in qubes-core-admin#1011: the check blocks concurrent disposables sharing a manual IP but only runs at start, missing simultaneous starts and later IP or net qube changes. <!-- id: 1263c22aef; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] In the deferred-template README, source the patches from signed commits da33e923ed7b and ac029b45b231, blobs 9a0f8da77b58 and 752c3b443a16 from harness logs, and trees from code-review.md. Say signing changed neither blobs nor trees. <!-- id: 141e8b43dd; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] Link both numbered patches, live-qubes-4.3.2.log and code-review.md in the Files section of the qubes-core-admin#1011 proof README. <!-- id: 1ce5c96f5e; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] Lead both #1011 PR and proof with why duplicate IPs behind one net qube replace the first qube’s firewall rules in IP-keyed QubesDB and how the fix works. Keep the commit table, base, tree, signing key, exact error and limits in the proof. <!-- id: 2bc93cc45b; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] In #1011 PR and proof, label main (8e45f31d198d) above the unannotated failure block. Follow it directly with the passed/skipped table: main 117/8, 923082c07ede 117/8, 50b3bd5b39f3 118/8. Cover black, pylint and mypy in Testing and proof. <!-- id: 3526537bc1; by: agent; n: 3; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] In #1011 keep all eight exact credits in the README Models used fold. Name models only there and in the supplied one-sentence closing disclosures. End the README outside the fold and the PR identically, stating there was no check by hand. <!-- id: 4528e3f1ba; by: agent; n: 3; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] For both #1041 add-on PRs, follow 1–2 short what-and-why paragraphs with a bold Testing and verification fold, plain trace folds, Fixes #11418, Related to #1041, the paired PR link and the AI disclosure, in that order. <!-- id: 4dd8117be5; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] Assemble #1011 without tools. Return only reply.md, pr-body.md and README.md blocks for the three-file revision, or just the latter two for the final pass. Preserve verified drafts outside requested edits. Do not invent claims. <!-- id: 6a65541adc; by: agent; n: 4; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] For all three #1011 texts, omit semicolons, em dashes, bold-headed bullets, emojis, chatbot formulas, internal hostnames, lane IDs, KSM and “shape review”. Omit force-push history from the PR. Require zero style-check failures. <!-- id: 98f9c1b93f; by: agent; n: 3; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] For @ben-grande’s inline thread discussion_r5008021134 on qubes-core-admin#1011, change only the reply’s signed-commit sentence to say “923082c07ede for the fix and 50b3bd5b39f3 for the test” and use the supplied reply disclosure. <!-- id: a12ea5e4fb; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] Use the exact B1 model table and closing disclosure in the deferred-template proof README, including separate step credits and no hand checks. Keep all model names inside the Models used fold or the closing disclosure. <!-- id: ad90344a4e; by: agent; n: 5; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] Draft the paired #1041 Whonix and Kicksecure PR bodies, core-admin closing comment and proof README from the supplied facts only. Use no tools and return only the four named Markdown file blocks. <!-- id: c769ed2029; by: agent; n: 3; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] Keep both #1041 add-on PRs in draft until R4.4 dom0 or openQA verification. Distinguish offline dispatcher tests from live verification and state that shipped Qubes OS 4.3.2 lacks active_template. <!-- id: ca6d8c0bdc; by: agent; n: 5; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] For all four #1041 texts, keep the supplied AI disclosure to one sentence of at most 35 words without semicolons. Name models only in the Models used fold or the closing disclosure. <!-- id: cde7ea04f3; by: agent; n: 3; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] Keep code identifiers out of the Whonix PR opening sentence. Omit semicolons, em dashes, bold-headed bullets, emojis, internal hostnames, KSM and “shape review” from the PR and core-admin #1041 reply. <!-- id: d0b81395ea; by: agent; n: 5; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] In whonix-pr-body.md, reproduce the supplied stock WKC traces for both directions between Fedora and Whonix-Workstation and the patched after.log lines verbatim in three separate plain folds. <!-- id: dd5fa1beb6; by: agent; n: 4; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] Include the verbatim IPv4 and IPv6 refusals, qvm-ls --prefs results and negative controls 10.137.0.212 and fd09:24ef:4179::fffe in the qubes-core-admin#1011 proof README. <!-- id: f55b51a4ae; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] In the #1011 proof, document the 4.3.2 packages and test qubes. State the v4.3.51 hunk was applied in dom0 without rebuilding the RPM or running main live. Show shared IPv4 with a halted peer as starts, rc=0 in both columns. <!-- id: f585a7525d; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
- [project] For the Kicksecure PR and proof README, lead without code identifiers. Leave core-admin unquoted in paragraph two. Avoid semicolons, em dashes, bold-headed bullets, emojis, internal hostnames, KSM and “shape review”. <!-- id: f5f2e8c0ea; by: agent; n: 6; since: 2026-12-27; last: 2026-12-27; status: needs-human -->
- [project] In #1011 keep the bold Testing and verification fold and proof link, then four verbatim trace folds without synthesized shell comments. Place `Fixes QubesOS/qubes-issues#11365` below all folds directly above the disclosure. <!-- id: f9e4084a9c; by: agent; n: 2; since: 2026-12-27; last: 2026-12-27; status: active -->
<!-- agreement-event: 0078c794f5844eebc864d279103e5828f7cb2f90d65d92ad172bc69531d53b60 -->
<!-- agreement-event: 00f009ee750649c0d5f980b137aceefc29369a6aa46df91798eaf6e79cae163d -->
<!-- agreement-event: 00f30966df65f921e3d4ece805d7188be1d762cd21bb150c3d9c2e6fde6139e3 -->
<!-- agreement-event: 00ff79a252e81c2002232b73650f429ec094331a07859955c60d06c22d918593 -->
<!-- agreement-event: 01908325b2871d51d18f664bcbbcffe5cd49493c968f9545f3677c62a88cbaf4 -->
<!-- agreement-event: 0237a4a56a9eac88d7ae3c6648db3df564e7d79cb701390576d38cc4934b34fc -->
<!-- agreement-event: 028291cc22a5dc91b030e1df44f1d2d1e1feda3e8fae3331ec76ecb9b53a7d3c -->
<!-- agreement-event: 02d645f8057c4bb9ccebe828fa638e7f768d384baca873f54e7496bd1d677216 -->
<!-- agreement-event: 0311687ba357828d2f6deeabda7dee99d5de8514b9aa9d22cb5f3644e7eaa967 -->
<!-- agreement-event: 0350568b6b0b58a2cf1692d3f2161dbe6f4d030a85240e254fff1d2e5e18b882 -->
<!-- agreement-event: 0356161b5ab54f7a05be49d8ca1c4cb37c3558ca1fbb0e58b50bcee1315109f3 -->
<!-- agreement-event: 036214d7488ea2fa3afa86911999f70f03773664fe9deaa51e4f1bd082fe487e -->
<!-- agreement-event: 0397bc3f444222c1b91d4f9ee65331c827682bf24277397bcb166116516460f4 -->
<!-- agreement-event: 0457396a8798013390f87c0344373ce645b722de4e5929fe9b642b5d446ffc0e -->
<!-- agreement-event: 055142eb905e642bf809c01957d9f833d33052cf9d342a3cece9655d5822b65a -->
<!-- agreement-event: 0709a08ff91122db23bf4eccf709d24bb5d4fe26b098af5a0912c0429a19ff07 -->
<!-- agreement-event: 077e57cbd34b297052225a9073ab39f1ee3f45d5a3191f7d428f1b01cc9e63b2 -->
<!-- agreement-event: 07fdbcdada3196bb3a21288ca3127cfe4c80bdd42dfe15399a375d641921d148 -->
<!-- agreement-event: 080f92d6f7f223445d0f20195ce20e70c075a58bec6886e33afe899ffaac8286 -->
<!-- agreement-event: 08197620b15448b24347fdccb933765e4f49c2cbe84d22d8c1c96b677430f684 -->
<!-- agreement-event: 089df7f31a1b5663eb89b3ea552ba18b2391543f6ffc00e248211bd880dc7743 -->
<!-- agreement-event: 08cd969d97bbbdd96280d3e82fde9fc0560fc9f575d03b676e299610b30d4b6a -->
<!-- agreement-event: 08e28fd634b454305f6bbb9dcbbeead9a6a4eaf3aaf5121b31748c2ea06e918f -->
<!-- agreement-event: 09801ee472b84a641d75944d4bb725e25d47c809c294a00e1c8ca6117b6e16cd -->
<!-- agreement-event: 0a13173f7ab7baa32f09c93ca274d53d85cfc7ac332386fff6943e6710fc31d3 -->
<!-- agreement-event: 0a2ad2fc7534d6bd822bca550051f375cf67b2eab3afe21cc2835d481e53040f -->
<!-- agreement-event: 0a5d903fadca0825bb17a04dbf527dfb0862afa773060680a453acf7e35c4f5e -->
<!-- agreement-event: 0a819547686f3d847beabf094be92157c56fe59d3987dca7f53fba4d07ae76f8 -->
<!-- agreement-event: 0a8200ca8a4eb541be822edc92fbbdb216331158928cb2347ffb6d58f110bb71 -->
<!-- agreement-event: 0c18ae2723f8623ae0c81b77af977da0c276cd310b16b0ee99f1e55171a6dc4e -->
<!-- agreement-event: 0ca08cf47020d60d1482429d92d939fab5cedd19f94829e7ee0305088c1533c6 -->
<!-- agreement-event: 0ce5328edd7d0af9fc082dff32f1047136d33b059b29d6fa006c86f602812571 -->
<!-- agreement-event: 0e0a8be36b2c922508fdc8520f4c3b0015a7860b71ad376715feb7083e77c384 -->
<!-- agreement-event: 0e34684d4ca5c3c8a46d85dab2607655033c3ab122ce3208853324dd6f8911c2 -->
<!-- agreement-event: 0e5685dc4bd645df81e97946f59f27db33341f7ffd9dae80ef7a76b5b895b22b -->
<!-- agreement-event: 0e6367aca0a69a743c1e33a07d9e90733a9c2ac4199b14393a47d8152b47dc9c -->
<!-- agreement-event: 0ebe574e283b6498eee6f03db4a5f654c8e01743f50fba05baca9a4c7419239d -->
<!-- agreement-event: 0eefb7a1511e1d69f3e302ac07ccb4bdb46699b2cc36db726f2d03b9ccb66579 -->
<!-- agreement-event: 0f9c9289562fb7ffd851fa3bdc61ac2b5edb4e238bc4e16a8d7010196498e6b6 -->
<!-- agreement-event: 0fd181e4fc19c7fddf5eea8299daf08471641f1c01b2299536f0772f22cfe025 -->
<!-- agreement-event: 0feacfc386e169ad6306713259a59d2b7fb27f3ba8c51af7aa7ae4e0f51ccea6 -->
<!-- agreement-event: 10628a17075100a1d0c7e70bee6690fe45e06e66dc4db3e7009ff44e63fa9bd1 -->
<!-- agreement-event: 106a5e129303474afdd08d775c0fa4cd4e3af27631b14ab1bae1c57bb6246725 -->
<!-- agreement-event: 10c3fbab79c57aa5e302fb321af8ffb08a504a1631d5c17085fcfc34bdf4c01f -->
<!-- agreement-event: 110adeb551d829aef34dd692364a38948b25a1c1bf030aeab9376dbe002c978c -->
<!-- agreement-event: 111e523c8d00c3b97930e09e9d885cdf0107d4740f5f226b224b89ce2c01402b -->
<!-- agreement-event: 113d234a937f0fca8c2b47d78ff36abf3fdefb8401bfe2785ba1c5a330a1cab5 -->
<!-- agreement-event: 11758a57347d14a7168044a5f20137e7b56fdc7c47bb6349748df7d6a11039e6 -->
<!-- agreement-event: 11dc6b9b1c83306bf0b89cf8d2a8b18626af5ae61f6991827533680e5f0861f7 -->
<!-- agreement-event: 11fd61e091e39e9f21ad0f5e3094987b7aec00812a2dab7a39e9133650a0b9b9 -->
<!-- agreement-event: 1222f2fa3211be34fadd02efad14b632dbba7106b977d0cd242422fe52ae8d01 -->
<!-- agreement-event: 125d3a72063892d430a7b2187eebb1e55a733d2c9195dd2f4715d573a346abd7 -->
<!-- agreement-event: 1297b5e82ec8bab392d3627d00ba04e38d2225d887f028b62138113b9d9363a4 -->
<!-- agreement-event: 12e9842c759523fd628a1c280f2b2806b36042d12a169065ae545d6aa18dd0d6 -->
<!-- agreement-event: 13b2565b918deff41de84afce5c1c2adc73c35885052f178832181aa695b0c82 -->
<!-- agreement-event: 13d4e73c54ec654f58e645daef1664191e92bb7402f0450ed758236e90322312 -->
<!-- agreement-event: 14ad75d95f841b02bcf4724430d69868cd613a0247ba5a2035b1c65456d0ea13 -->
<!-- agreement-event: 14c69ef49e34d01c25937c5b01aecf52b32a0428bb09f0f5aa0bb0e500417aee -->
<!-- agreement-event: 152502f1b09de72bf721c859456342fcd4b82ce124a041d839dc4d887445c666 -->
<!-- agreement-event: 15e34b734c8b9d67941e12d5383d8208fb239a9a590b1c85b5bef971b74620ed -->
<!-- agreement-event: 15f0ea77e721d938b2697d1f1159697ca18d4175b3fa7bff21097b868e0ead3b -->
<!-- agreement-event: 1674176b5e7474f62a66b3eb693e11de8f80ecb946778b25c9208e19feabf262 -->
<!-- agreement-event: 167be6bb38eb46d193d75955b09be6417b00f67386941aa886383a9803007c0b -->
<!-- agreement-event: 16adfa8690d3cbb6e522e473904877fc717d8a6ee153d172b1170d5edf07c444 -->
<!-- agreement-event: 16df1466372ac5a36cc41b804a3c8ec4bb7040a195dc1a225f5dd7f68a74c80d -->
<!-- agreement-event: 1713429ff8f737bca3cd6ba3a52c25c6976d3dc172838f1c382b12c56061b8ec -->
<!-- agreement-event: 1717f16f3b106dac0ad2897d3092809c48c13757ec4eb194f58ef5edae322035 -->
<!-- agreement-event: 173521f99712ce58786416a15cdf40f4ba3314990698cb1ecad3496b57018c26 -->
<!-- agreement-event: 1746c9966c4305a25c059aed2b64754a9746a3c571939a73f4fcf2056d6e9a78 -->
<!-- agreement-event: 1787315307c9da06bcd06ecd3c2e12b19235412963eb4612791704b4815f68c4 -->
<!-- agreement-event: 178c2617ff92dc29332b98709de023461fd3936bb430bc9f57813bcc26e1d47c -->
<!-- agreement-event: 17d806e47aa5bea70e30ceef82495687a402a99b29ebe95b19b1ec6a95e61b2b -->
<!-- agreement-event: 183b174649ed6be13c1ad911bcaa7bf7acd8f73e196c15b3aff20dc6d2a467a4 -->
<!-- agreement-event: 185db8bcf3e8042d5e9065d6b34e326c87d52e9b38ecd670f7632abb4808051f -->
<!-- agreement-event: 1892d6d58b60ce6b86cd36300f946c971edebc6bb0ede9fc7f8a2672025be6d1 -->
<!-- agreement-event: 18da4b052a901227824118bf18a8b70d089b17a7a6682745dea3ff7f92cf07ec -->
<!-- agreement-event: 18e47e3063372941b3fad57c159e4caf5e878360cc2ef9fb7ebf60fb1faa9a64 -->
<!-- agreement-event: 1a0e5b78a06bbc215c429e46d4e2f90bdb8c645d108dda125a9f2851eb1be270 -->
<!-- agreement-event: 1a21ea644197b2275ddd962c2c317d58297c8ed78620e77dfd9207ccbe4ac880 -->
<!-- agreement-event: 1a6772397852676c9307c39c66729ec9ba241488b5b0aea9d79c2a34115994a3 -->
<!-- agreement-event: 1b65179c84abd55759fc3b4cf7cd3094756078992ce837cc5e5059c84028383b -->
<!-- agreement-event: 1bbb2f5f3150517d5db2d3d77c3444f4e0252664ad909e51373fdbbc3ff25930 -->
<!-- agreement-event: 1cc6f2cd25f121e413d8c3b52688ff484788889d03b021d619f51e056b0313a8 -->
<!-- agreement-event: 1cd0ef8de4079fcf93e4cc108fd7087efd3346efd6d0bd86c78badfbd13647f0 -->
<!-- agreement-event: 1ce9f6c51b5e316f1fd94450f4cb28044498249adeead9c79a74692aa58d4384 -->
<!-- agreement-event: 1d28c0b8cb1f0f976557a78301c8eb510e12374a6b851e0fea5dcc323ad6d81a -->
<!-- agreement-event: 1d5e659aa94ee51db2364a94dfe4d73b496a50ba2ce0d8822f0d4883d0b71359 -->
<!-- agreement-event: 1de50b561320d12ff4d4d845804c451abe14e8ed5595bc9b28ca8eb900334eb6 -->
<!-- agreement-event: 1e372bc855b00fe1ca036fcd31140a6c1fa01e78f0fdb9f5f150c0cea563eae6 -->
<!-- agreement-event: 1e4644f1aadfb8f128558af58ddaa4912b2514b6a69beb58d1e7e4a915d06271 -->
<!-- agreement-event: 1e56d3e36ff951c2d5732704b29df25ce53142e835ab7dc81ea0620d22126587 -->
<!-- agreement-event: 1faafe2dc2b77837ca52bce697e121c259f0aeff8373c812e6ebf68b282730ab -->
<!-- agreement-event: 1fb60d7ed2f75c463f1b6ca9c96639427bcb48038d53c224816e2975321a8590 -->
<!-- agreement-event: 1ff77b1a95b59477b7eaa329ddea9c0c3e0ea1a66bdf9b257de70170931f913b -->
<!-- agreement-event: 2067e4bfb5f48aee1ecca4cb0eaf03b97019fb193d68c3c9347b90e48f147373 -->
<!-- agreement-event: 2089762a8a590bb5a6eef7eae422e6c623b1a346564a9217eb61e49cbed0c1db -->
<!-- agreement-event: 216e7edb6ccf6bad7bb13b8a53e365e7bd2a0cb5931917a16a8d8c7490e9fad8 -->
<!-- agreement-event: 21a125a299376fb01140ef7aba28832f6a819dcd1f0642d9db2bc6b618e1ed94 -->
<!-- agreement-event: 22a10139dbcde5a2409acaeca44a108e20ba47f8e93c1eec118a55cc784f174b -->
<!-- agreement-event: 22cb20dd1b67901d17939caf6b459d1614dda240c735c1ae9000b2f42e59ac76 -->
<!-- agreement-event: 23327173df9d6b162f5ff96f698f234475f0db381c4d646f81ee04aa4211494f -->
<!-- agreement-event: 236c2394e4fd4aa55ca51df0d5ae95daffa375cdef15274dfc451ddd47d4f757 -->
<!-- agreement-event: 23c7cf5afa81a7579b6b13c6025a3e2d5771dd22d744a7a0074184fe0ab64dba -->
<!-- agreement-event: 259a4de55c38703f9733ca2169dbefbc290d740b383ead88275c1538768d14a3 -->
<!-- agreement-event: 259f53dabd5e5c67b1b7b7ea0c11178ace5003c5dab27ba331e60fe3bbeb75eb -->
<!-- agreement-event: 25ad6e1c0c30a053b703a4fc652978e3584adbb1a2cfeace119223f963a680f6 -->
<!-- agreement-event: 25bc8df27e15d7174801b5776c04792faf33d82f584101ef869dbc10aa488115 -->
<!-- agreement-event: 267331dc196055979ea0661c9d2b83ce0613790269cf5f4cd61627f642c2cdce -->
<!-- agreement-event: 26d47e937420f38472767b159ece11367005cea66b49fa4c75b145e5ae7887bc -->
<!-- agreement-event: 275e3d1ff78d56a7171fe21c060a79a390ebb40b712be0dadce5b98ef9cd8bd2 -->
<!-- agreement-event: 297d87b7e98675a4e77b5946c00f29dc7e8db9acc3149d64a123d084cba5efee -->
<!-- agreement-event: 297f8388f9833cef7af523692fda3bc65b5f5c9f8f86e8eacd78f47052f21d52 -->
<!-- agreement-event: 2b34d65d9ecb21402dd859c8976f64a3f8e1ad27560efb764b67e978ed138fe9 -->
<!-- agreement-event: 2b7ef59aa62ebbed800e4cebe978f365d5f7534c65f80b0243d4d585f43eaae4 -->
<!-- agreement-event: 2c63670a9642035999c4d41be702f642c2c41affe74208b755cb511136bade6c -->
<!-- agreement-event: 2db76b41aa1281b9742d108481eace8dae5f88bd692b48bf77eb63555bc6cc54 -->
<!-- agreement-event: 2eae15b3c04f6cd6caa2b3b70358d13c794fbfa9387b481f18e97b5f2ff91e81 -->
<!-- agreement-event: 2eea27ff8ed0bc0ff78189021cd96cf456be4d21cc4d09d7a0d1f959b92779ba -->
<!-- agreement-event: 2efd4cd22eac53515f0711c6a71fc1794de129a65f0f69d43c17d4bb327a86c4 -->
<!-- agreement-event: 301e8efba1a4928df432149c0c6e1b9fb6cc6a6d6ecb6a6cc54af9fe52de7e35 -->
<!-- agreement-event: 30433dcdcd64ec76739ab18c1a145a72660dddaa028fd7edc9a098dc095da9f8 -->
<!-- agreement-event: 313d4945915fed1554f028589dc89300ac655649f1787118500b5546e7d8edb3 -->
<!-- agreement-event: 315764ae39f97d1a783ccd3dafa798bfd806ff61280b2df198b24ee0f928d4fd -->
<!-- agreement-event: 31e95bc725a8a2d8fc7aad8f03575e0ae518af65dee2a08d05c3767886a1fe2c -->
<!-- agreement-event: 3276ce4d8e09ebe2a50f14b58ddd0c5d8ad357cdbd33203714fa95c345e199fc -->
<!-- agreement-event: 32b32d591a3d906c923e4b8ba63aeb9a77b316a8958dbb1cd92e81f7042c755f -->
<!-- agreement-event: 331512d86cbe235d76fdbb70e08bf844b8f8424bee1e3bce9fcf4965cd64a8ef -->
<!-- agreement-event: 333b8c7b29c1739abd0c88e1f8ccf99ad2add340c5f83806e0817a0f42ef44ef -->
<!-- agreement-event: 339bf8942be87397e196f86e63ba33e9a7fb2b9e7c2094222429d0ac698bc8aa -->
<!-- agreement-event: 34304187c3141c202953b1b1b985aacc510ef497330f5faca630cf58c0efa800 -->
<!-- agreement-event: 345ad82de3345d5c305bf3361d75d78a7432bdf7f93452d242be88fd7ee1717e -->
<!-- agreement-event: 3481df847cab52244deb58bd022b78217e430d934d6c6226be98e80140b49268 -->
<!-- agreement-event: 34925a40f2c184ba85dd03f57fb4142db378f3963e547d75dd2f1c15699275a6 -->
<!-- agreement-event: 349aa590c2f13315b93e657a5c6367ae5856c8d37391a3b8f6db0139f499cd3c -->
<!-- agreement-event: 34b8661d25c450a5fb3d84a591d83724ae8fce58903149d753fe6fbb48f84a29 -->
<!-- agreement-event: 34e7a2202fa4638aa99b53c1bc9b3fc7268257a4750de43ec26f3579f447a4bb -->
<!-- agreement-event: 367dd55ccc3ec2ca50def2d645d597cd14bcb5b4d3d257279a92fbe1322dbb3c -->
<!-- agreement-event: 36807f72e14e1268b3862a706715cbedd1089ef7e691868287b56905ded7ccb0 -->
<!-- agreement-event: 368ec4dd4bce262ef2e075c4c043e3deb646028b244a521a2a4b69b7f0bbba15 -->
<!-- agreement-event: 36c12f0a5eb8a2e3b0c897f491e7449739addddeae121878e2bee504096fe4e6 -->
<!-- agreement-event: 3813fb58d3e278dfb692b1339bcd0f1278d4c36fd2115c7fb37b2ea28efccd7a -->
<!-- agreement-event: 39307df900bc915a35b7da03194730c6a3ef750e4a1bd5b936f202c91c3a46b5 -->
<!-- agreement-event: 396bf4a5ff7998f087b18176e67577b482a199ec791bfe1c97d602049bd68c4b -->
<!-- agreement-event: 39878a229855da091f9f6ed025f371cebe7cc6722147fdb44fe087b31114ec73 -->
<!-- agreement-event: 3a54193bcc1748749c64b09db90c2926acbf424f4ae0dc9efd940251cf8364ab -->
<!-- agreement-event: 3a80c4ab125df24c3f3463fbb67170fa07ba36c4bd28b909afcd09b905b1959c -->
<!-- agreement-event: 3b3146d58ceaddec02cf00ab5a61b209e0950786dfdd00e4131e809a966c497f -->
<!-- agreement-event: 3b8a154474f5072cbd2f8ae228d1aac5a14078da1fc3c561f8941cb22f523004 -->
<!-- agreement-event: 3c7244ec6cc7a58a7285fc4d37f41743d51babd97300d05f3864cd90006fc373 -->
<!-- agreement-event: 3c99685465c3de46c07b83a3838718447acea782b186455305f71b9e360665a1 -->
<!-- agreement-event: 3cdc92b0ae7a9fdc92d8cee6e9ec8b1e61a0e8e1730348c538dc6c8c0942dbfe -->
<!-- agreement-event: 3d2f497e4d6687cafdc9df54d191678b728782c9e4c5d28db1a057561fdbbdef -->
<!-- agreement-event: 3d5c21f1c0003dfeb093ba1e0cbf893737517ba45c75c9dffe4f1acb17a5a6ad -->
<!-- agreement-event: 3d81ec8f411defe3b014e9d586ad0059705fe1c84693b89418d9184e7d2653ba -->
<!-- agreement-event: 3da3ac86e4596232cfd24e578ad2ff71cb0fc790b7e4a55990a7db9938e15dae -->
<!-- agreement-event: 3e3c0a60fbef1c5fe0ce408ca438e41b6cd9acc7efd1902e3a1bc0ed305760fe -->
<!-- agreement-event: 3e48eed5b91ee05adcdb447ba6bb0846bba24bfb739b719a072951d7b1d16692 -->
<!-- agreement-event: 3e6819d5e5197b2a24b0729deceee969f4e4a8c289c4df86e4c7de7b13145109 -->
<!-- agreement-event: 3f54a0aca459c1b453c712465312b6eed605b4f1a53a80753e7011d3dc76ce9a -->
<!-- agreement-event: 3fe39acfcff61759486f146b374a14421feeaf868e7b26fe68c0b65ca7476e86 -->
<!-- agreement-event: 40030484e9755e8b460876055fca453a14da836d4a8825e3158698f2c4c64e3e -->
<!-- agreement-event: 40089b9f5848b8d4226c9d599de0cc59d9597a270781fb0d94aa6278df98ed1e -->
<!-- agreement-event: 40578b0914d3c87fa2c884ebd7c6a67eb7aa4ce21512eeb240379999431abc46 -->
<!-- agreement-event: 4091efd9576dfdc9d004b262caa41926da0d63ba7882e04f8086cfbae45ca5ab -->
<!-- agreement-event: 40bb3ecfc54ceb1936e7cb743182e1b2a29c94264389252dd00ba60a985833e6 -->
<!-- agreement-event: 4126276eaef443224e9a297ffcb1fd6dfd06a0dc9fc70f3ab2f86f683d620e54 -->
<!-- agreement-event: 41627caa48626259925a2a5ce2afd7e5524f074407f6abcc9cd50ff90713849f -->
<!-- agreement-event: 422965b820f783e798c2d275424976dace64ecc2be7dd7f7fd154fc5061932ee -->
<!-- agreement-event: 424d1e364c73682f1395a6cc4b5c30d941db4f7139dd0a45115a9939671c7064 -->
<!-- agreement-event: 4386eb7a981626aa328d85466d8ad19b0e84b22b6f633ae9934ff1defbd6ad4e -->
<!-- agreement-event: 445b87cb7705f7d96dc6fcf4d0d6bf8949d9a3af6fe4ff2dd53e4411fcd5efba -->
<!-- agreement-event: 44ab9c6871311ae1e15dd23ee28bd34768b558c0a0af9a28ba4077810be63b9f -->
<!-- agreement-event: 44d099e1532a147ef2d0cc472e02ffdb197c17acbc8a5c621679434c6bd455c3 -->
<!-- agreement-event: 451f993de3a07aadfd95e941a101ff94413a7a64836df8abed5b3db387fd078d -->
<!-- agreement-event: 456e2ec515934c0e15fb4264630a08aac9555bbea1797249ebdd53f0d5745507 -->
<!-- agreement-event: 461df3d2ed40574d3fa871d5faa0866f644bc07979ad69acedf565be9f0b2b08 -->
<!-- agreement-event: 468626acf3927549422eedfc9310768c255ce2c390acb46417293603482739b6 -->
<!-- agreement-event: 4782b659173f46a9155f4c279536fc6ce226b1bc7e93e78d4881f82cb3d13c22 -->
<!-- agreement-event: 478b1694baf3a37c65bab6e38cb5fd52b95267cf77cbd8c712b01771a847b57b -->
<!-- agreement-event: 4820bed548fee102994e5149f15835357a49aa9828252331e1870ee73a468379 -->
<!-- agreement-event: 485db34cabcb5329a8c3c34d1e20fdb3ff77ac71c84bc2177fd7f82793117034 -->
<!-- agreement-event: 4887e07abd8b24d3156b232467a9252f18015dfcc25db3fecbf3f3cbb5394fbb -->
<!-- agreement-event: 48a66c9de392bc401adca4722fcd2dfa6368f288657e772d5b2bf70d6f7c1995 -->
<!-- agreement-event: 499790e4311ea010685691a5ea9cd7c6ca664aaab675c20ec00b6218437741a3 -->
<!-- agreement-event: 49d888daa3d9beb188db1a798067352d0313e004fa56a8852351c20160ce189d -->
<!-- agreement-event: 4a5655b8cab795d07c2e0a60811567310842b5239478398b903bc63de07f4c40 -->
<!-- agreement-event: 4b07898c1013ed22ce98764106219a480a0d65f5e83d92675d64484fce4ecc0b -->
<!-- agreement-event: 4b11e5919612bff1b88ea6a3d73c66e900c508e691418c7febc5a407e1e8662f -->
<!-- agreement-event: 4b36126fcb7470410d0756f8bb1e8b4ebfe0077c7d6a403cca1ab606a471e545 -->
<!-- agreement-event: 4b48d0ea0859f856706e6f913245c2145ad0cf3befa33eb1971fa4355d52eba6 -->
<!-- agreement-event: 4b8233997d345408134018712e5e1d25841209ec7ea307379016c8db842a27fb -->
<!-- agreement-event: 4b8705b9e5c60c31c5b03267c7b955747cee877a8a8b735f1bc466248db156ba -->
<!-- agreement-event: 4bb0ed68576f727636ba6818505cf79cd4ad117e61876895ebccae58292c970f -->
<!-- agreement-event: 4c6aac5dae0a11ccecd3614242385f258368125a3ca2c3fb98d35c26785a72c0 -->
<!-- agreement-event: 4d98dea917cc586aa8b58d8fe6e534fd9194ae16984d80f74366e39a626e410e -->
<!-- agreement-event: 4dcf9658c096d88f535801684670032e1a11730d0324d90e9a0bc075d99b2d14 -->
<!-- agreement-event: 4dd230f275225c61afbc302a60233f0adcf95ad7e57b1945d5c0452488598753 -->
<!-- agreement-event: 4e312d982d6452b115cd567cacc0f5aeb58b216bcbbed8103a7227d331251cd7 -->
<!-- agreement-event: 4f523dd70763da0289e041fc42b7a7098ccd48bb67610261c68e8d424512d17e -->
<!-- agreement-event: 4f5d0b7c66204550b914424e9b2b08561c8d5283d84e02ca91b87d414a11107d -->
<!-- agreement-event: 4f62226d66d2b858d8773119cb09da9f87fccc5e85aa307ecd1efc75828820ad -->
<!-- agreement-event: 4fe3e79879582c5d9f97b334434129c0b6e6452d28331aed4060ab5ce7e96f99 -->
<!-- agreement-event: 5134bf8af3d464d4bc072b1f6e629de41b5d32a0ae4d7e16d47577a9586ab0e8 -->
<!-- agreement-event: 51ce96a6a297f4f7465a8870cfdaf61f78c830a58b00cf5bf652da758ee9f085 -->
<!-- agreement-event: 51ef09534d139f1b6202ad3d17c539bedbb33239a324ba2983206c46ef355163 -->
<!-- agreement-event: 52255e3d0b5fb8b6dc2ae6de4f5f38346df2f6bcba7e94bb8f5361609a93824e -->
<!-- agreement-event: 5286c5662fee6ef0c4d65ba9fc3cd24523a2e347939b46618ec03d49bf186479 -->
<!-- agreement-event: 52d97002d26b031cdc62b2405c5ba8b7179945a76f02dbe78cfaa004790e9589 -->
<!-- agreement-event: 52d98c6a5d7e044d01ef8ef9ea4c70edab4829f0674d00c09d8d53b00d78cf91 -->
<!-- agreement-event: 52da4d16b935d262964e77b00cb96c1e4c5c6b1c4321ac3f6a40baa3fe2d1c23 -->
<!-- agreement-event: 536145c5b069194d8eb8410c074deef31072ce33f5933ac05a1e23683c51d53e -->
<!-- agreement-event: 537aa7f04cfb21caad0cc407d3a5a489427cd45794d6cf6b871c0aa6d9546376 -->
<!-- agreement-event: 5486f30619a5236f6969a86106987fd9f41e36c0c77eefa9ddfffb1741b2e7ec -->
<!-- agreement-event: 5496eb8c8d16e787e580bc248acf23fd470070247fc826c608664b8e9bc18fc3 -->
<!-- agreement-event: 5506f7052bbf47730b8a0136bc8a6e1fd87ee89069c54cc816145007d2808a56 -->
<!-- agreement-event: 553200355d08324ed35408bc570f211cfc60dc10bbe9480b1f551b5714941d80 -->
<!-- agreement-event: 553fab6fa494a343f63b0568aaf4b7ddd2936b544f5cddc6c9e777ef6a6d4f5e -->
<!-- agreement-event: 56074f73d6cc778ce8d7dcb89f40bab907f95c85213bf598d52ec793d962aed0 -->
<!-- agreement-event: 562d15658d68491c6b8a7be521eba44f54e6a58fa9175c51f9c47c6f86192eb3 -->
<!-- agreement-event: 5645a9f52c8d0c9cdd945c4b8294b3df95f3d4983d199db886b179ed2656fe16 -->
<!-- agreement-event: 56936f257663f15cc3a39920932c1518648bb4d1bbec8c552fe3c1dc32a4181f -->
<!-- agreement-event: 5798c72bcd05a6f3907d294bc975a81c99b2d61707bced598cb10f67b7daf73f -->
<!-- agreement-event: 57be18216fed125fcadc6d11db45980b134342bea2cc8f423633e1d244542c31 -->
<!-- agreement-event: 57c47a5c3e267ecf433d92f7c3b5cebe926a04a2aba3fee5b500fbff836eac1c -->
<!-- agreement-event: 583bfdc4a32d97e0cf2b41e8559b0a627a786d39e9f56d3bd75d52d0f75c902a -->
<!-- agreement-event: 59142867f6af56d0b1e47d011ba890516450089daf0bcf96c8552d88c7fafd93 -->
<!-- agreement-event: 5a18540be70c6fe760cecc072c8b779909bdd6e50f69c96a12f2b96e091462c7 -->
<!-- agreement-event: 5a6d3da1e10c4cf09890f01e21dd7e33e8b6802e9665f22a204b6dd35c588e47 -->
<!-- agreement-event: 5adba949d89b8b8a1f5bb15fea56d9767f1283c6a5b3a86b4b570ffd7a5dc371 -->
<!-- agreement-event: 5bda713f36faa0bad352f77f3f1ee6ed5982af6a360a2d8b7db5a3987e96b30e -->
<!-- agreement-event: 5d268e5d06da2694e9dc17e9f5ed9167f63b6b2e4efe7574bb358b3ab7ba7fa0 -->
<!-- agreement-event: 5d508bdd58322f68ce2a6d30030e9b15bd9511ce6dc6695b76a0a69ab8063339 -->
<!-- agreement-event: 5dc184f220b9dd3f47c6822d00fa0da0df20dc1838cd135f61ded8bb9d3e4a1f -->
<!-- agreement-event: 5f3710d4789e32b3687e0a385636e42cd0c4d9bf0114922b1ac174562f7d8f57 -->
<!-- agreement-event: 5f4b7352e5dd9869c9388ff1c66982b71fec7224d16ced2155fc170f5d880ff1 -->
<!-- agreement-event: 5fd9bc1a377e6f262f746e1bdcd9688730f074d7fdbc6bfd1752fff013641c45 -->
<!-- agreement-event: 611fed543fb3648ce4b5e46b7dc5d7033d522bde2e8b9f150acd2210c551c6a3 -->
<!-- agreement-event: 612e528ee32b06152de7d00328b0ab9154299c2e27c8a799b62ac5c85722a2ab -->
<!-- agreement-event: 613b07f3fa44ac1438f5ba6a3eda4b907db0f38639bf266590a821c4533ac4bb -->
<!-- agreement-event: 623365bd5791020071fe36404b726495f83b357072677d9464bcb9fd5925d3ea -->
<!-- agreement-event: 624aa6b043861bd1d93ed0fe804a839818ad8896e3754365e491fdbdb34471bc -->
<!-- agreement-event: 626beeb870f9de581847bc9bd964583dc2ee1f32eef1464a88f559b1089f8ba9 -->
<!-- agreement-event: 62c5ebc17cf1d7a49dbd330e84daac606f95fbcc88b1f41c285760792c39e7fd -->
<!-- agreement-event: 63496956fa2eab570d3c81a13107d7d06644f328223f84d214ec28b3fa672f05 -->
<!-- agreement-event: 634deb8086e56f2b4d57776949aae00ed4df59ec8d19a237c2d0d646bfb0c7b3 -->
<!-- agreement-event: 63a16d2271613dd135bfc3097a6e3198a1be9136fb011fd36ecce27e83501ea6 -->
<!-- agreement-event: 63af3c6053d9175a0b796c408a047f62581ae2bb06abbc49e3ee7a896aab3304 -->
<!-- agreement-event: 63e3bd7bca67a96e5a6bfd9e14ef45344cc672f11c9554d586218621dcba75fb -->
<!-- agreement-event: 6468f6f559baeffb346ff890245e4cb9a182f12e1aa0e816d42d81e75ee26bc4 -->
<!-- agreement-event: 64af3e556e0b1150b262c6acf6d60543e4c94833491d63caa11d2396d06841a0 -->
<!-- agreement-event: 64f1fb632d72c95010f63e28ab11242e588696b4b81e6ab89f038e907d4f5939 -->
<!-- agreement-event: 6527e8bc069853628cab41ff1e3839b3a077b55ce4dfa1385fb2444f77a6c66b -->
<!-- agreement-event: 65982893f35cfbc5e36404b9c6f4f4af1067e7d605b618245bf46f74be5f3c30 -->
<!-- agreement-event: 667d63af5b75be49ac2a6227dafc490cd7e1733c9d43d51693fe33a32f8313eb -->
<!-- agreement-event: 66c0e0c765950b9180336616812152df6f253b18269db79b7d797423c261ea87 -->
<!-- agreement-event: 66f66dd7b7899118fe050a0a44cd1f5d7ff5d3b7d3a10318d93e7bf1e0ee7cfc -->
<!-- agreement-event: 6722cd9f4249a8fef5fd05d97e43035f1a850456f29984167987e76716385f68 -->
<!-- agreement-event: 67430a4d8165aa5a19ad512e09f573ea86a05f5cfb9e4080cc8de46a73a09c9d -->
<!-- agreement-event: 6754cab5bb200087dc04255bef823e1cf8605e4ee9f865088b8953e70f22ca71 -->
<!-- agreement-event: 67cd542c8d8ba41b669953a129955bed61fe27d9ae8034de3bf09a697115e78f -->
<!-- agreement-event: 683b7e3670e16faf271c9cd3cbeabac8e81137875ae065031b22f4df52319ad2 -->
<!-- agreement-event: 68fd23d188427b89549f224a51b9de272126ebd757acc354a10be3ec6c983b51 -->
<!-- agreement-event: 6995115ae00580bd8e73a73a3e1b9468463c41260f0ff54e160274a583cba7ef -->
<!-- agreement-event: 69c81f97a1d215af60076a446791a07fb5864be6c5838df8d385c3f9f5f52744 -->
<!-- agreement-event: 6a7ffbf3cd2dc1ab7d76fb1c8d0a5344d7f04411ade495a12c001627c3d37b80 -->
<!-- agreement-event: 6b30efbfa82fb905e19ad667d184bf18a09402d944694d049cea14ca0d25d58f -->
<!-- agreement-event: 6b79f5caf75fbf3fd79edd897b52dbf1d9a1f76769c630be255de6e84b7925ad -->
<!-- agreement-event: 6b9180f19e9f08cbc766071e24f37944b0be96f1ff4ae7c9e253df86f0dc5fbe -->
<!-- agreement-event: 6c1d64b5e796572ced3f3cf6c6be84247a1aa1ac1bc6714558642f0f5167251d -->
<!-- agreement-event: 6ca291ba808cf97b657fe80985a285600656c008f8492e506508600d6fd6206c -->
<!-- agreement-event: 6df7d54725a90e1f3b6703946c927d586df1965f546030dbe85435f421e08820 -->
<!-- agreement-event: 6eb47a313992782d4ab4cf75a7580acddd92f006f0d575b57b155a78e170ade3 -->
<!-- agreement-event: 6ecdfc0026689b9bdc4ab7c1f8f73ceeb83f0c63302f60fe17ee6b141219de19 -->
<!-- agreement-event: 6ee999738f928cbaa015990bd0df204d123331e9693c32981d26d65fdf7be527 -->
<!-- agreement-event: 6f2c2d253cb35d31ba7c57715365a12be96a3dba1fc66d1bc6bfc325f3c4900c -->
<!-- agreement-event: 6f58a17f1037c56236304ada7256430a97023b08277e1e14db599dbf66e22587 -->
<!-- agreement-event: 6fb9e83353111b62191a81c3fa3b23dfe5416e5894325cd1607dc00a7327eff6 -->
<!-- agreement-event: 6fcd9535be77daca76c5d4518429f33601cb728e881d3fbb21d37387b5b49515 -->
<!-- agreement-event: 70347a3849eb3a535de91ab976b603ea10bbe414949df963f16f705f4763e977 -->
<!-- agreement-event: 708798986b3e0a4058265969e32df599337a333c4b6e95a87c8e3f205f92ae70 -->
<!-- agreement-event: 7225f273854451940585377f5b7114513771353949cf132cf189c743c94622cf -->
<!-- agreement-event: 7268e92cf08ccd9f576c1c85a3e8e9ff9111d317334d819f82d947fd9d0ac5e5 -->
<!-- agreement-event: 73222c7c8230d0d3568c88db1065561a3d166cfe9bb6dcb73ba2df4328993faf -->
<!-- agreement-event: 7397bd2dd397f4bd9eae4e11c61fda5f01e247547d941c043c9ca69902954130 -->
<!-- agreement-event: 73b81b12c27b943cef3a32519b56b462f396cf9e956c28e9f3f3f30a41c57379 -->
<!-- agreement-event: 73c8b4a4bd152e45d884c295cdd2256b0cd0fa4392398a236f8ef22ab51b2f4e -->
<!-- agreement-event: 74fd8158090735028beebf344ec74e6347e402b9affc34fa7cd54d86d865ff71 -->
<!-- agreement-event: 762c39263baa514fee4b2e024bbb86bac87364bd3b0e90128a743501c9003ecf -->
<!-- agreement-event: 76340a35a7282086d8038053a39c7ae077585558dbacb974758976a44419e19d -->
<!-- agreement-event: 763594ad6947fd682e3f13a4f45d22edefdad862ec617b42607751d19557bb6b -->
<!-- agreement-event: 765112518cc0f4f3f901f02c2a8e89e69e589be2e7b6ad2caea8c39e575d8da9 -->
<!-- agreement-event: 778e9427a281980b831800c380a8f10ed379c3250d1b372057247e74ce3b0100 -->
<!-- agreement-event: 78849cd7b8d94135792a998ccaa4ce723b10f6dfa33da67f7f4ca8b119a5e2ec -->
<!-- agreement-event: 78d8f3939fcc12c1791eebca8b1954d1df0bfee1046d6681c4b2c40ceb468f66 -->
<!-- agreement-event: 79ce431ba85d27273bc8a50a1292111ac4829c65e8302c7bf92a6065a9c66c79 -->
<!-- agreement-event: 7ac095a13705ec9f9b17cc0367945266713203107249fb3a0fa9e760ba962209 -->
<!-- agreement-event: 7b3b35043a711b53aeb80e53dfee9a5ea1b874a81fb1621e5383e1af54bccac3 -->
<!-- agreement-event: 7c87fb913693524c9d2e1ed615598e5c2294b1c533eeef4058d65db1908b4cb4 -->
<!-- agreement-event: 7cde7b9b8fe5bda46ebb364e3939a6baf8aa2b7f0e2671e6ed65740b55104627 -->
<!-- agreement-event: 7cef4d5fbaea1a3c18c4e78d2d90c21efd229bee3c00234dfcdc637e8ea7955c -->
<!-- agreement-event: 7cf0ca7bf533755d47388593d49fa29a2915db08dc03661064e220c939cffa9f -->
<!-- agreement-event: 7d09d97323f6c7e49c9cf1b446a983f1c10071c6d49801bbae7767aceaff15e1 -->
<!-- agreement-event: 7d11f3993fd9a094ffb27ad3ca7fd427fc1ce55d53d22b401b094b4edddb0c78 -->
<!-- agreement-event: 7d9045e309801464f5141011b6df2d05c70075a9091b670561a7c23a5d8d4968 -->
<!-- agreement-event: 7dab52add0eaf609477f6df420b324a58f38732e1b6be55297f54455a0f13005 -->
<!-- agreement-event: 7e1624bd9c27fb7426845cc114c5024cd6b1891c491149ac12e384a96d7211d0 -->
<!-- agreement-event: 7ea3befc2efa5b050d3a52804d933f864ab69d6163936c5ebd2e3dea4aa1b69c -->
<!-- agreement-event: 7eda320a30550804d65dac981cb907add12546295aa66e5148489980ec903747 -->
<!-- agreement-event: 7f19b014addae3ce6bf5c06cb9ba4131c7faf45331d6162188946ffcf8a21786 -->
<!-- agreement-event: 7f7e203fa146185a502b6bb0a1441366f3565974bb3cfc19194efc3aeba55472 -->
<!-- agreement-event: 7ff24ce96759f612660150a5a4c0338cab610beb7d6814aecfc2e0f534a7392a -->
<!-- agreement-event: 80cba2ea438eb0137beb3575b4feb845455fed758f55ae26676f5da12ea93fc9 -->
<!-- agreement-event: 8269d2235ce424f904216ff5291bc30e2a78d1220691d1bb04bc5010bc924a9a -->
<!-- agreement-event: 82c6a24324019ce87a043b7febbf561db848c42c6a75b27f917cce922efaaa3b -->
<!-- agreement-event: 8305be9c851ca81a6928c69420427bd2fe2ad4a2104cc0566d7a62cea240cb20 -->
<!-- agreement-event: 84625b46b5c3321be1988deb8e6ba8e0f22d9b1aeba8b99780f496d0d13a78db -->
<!-- agreement-event: 84dfcf74cabff006b9a8d162b19be9d2cacf09cc4fdb76e21017eaaf2a271fe5 -->
<!-- agreement-event: 86942d3750d6704d6b34d3012a0b9da081bbe8cdb2976ffa42361f3dab45d9f0 -->
<!-- agreement-event: 86a6effdad4d94ad408e69f28ca9a5b91dadd7223baab9002e73f8199ee8766a -->
<!-- agreement-event: 86cc7b6eec8864b93436284495156c375a8bd46e284a55cd40b4b16d8eaa42cd -->
<!-- agreement-event: 86ea68aee6c817e906053ba780663cc45370a384b7a8356da996dc6fe871582a -->
<!-- agreement-event: 87166aae6c663b5a09756f5bd4292015192c6c23af664c08d32ac600ea87a90e -->
<!-- agreement-event: 877c638dd08538b13ebb5771856b18d49cae3f828a4d7cbc5ae7e1e3b92f5681 -->
<!-- agreement-event: 88027ec4ba090443bd5ba729812669f470d4573bd2af13b48f90c054cb4eea33 -->
<!-- agreement-event: 88049e340c71c67d5e7682e7d84cadad31fd25fb19a430f3f063820b5f739869 -->
<!-- agreement-event: 887e65276c4eb4269f753d6fc5063a075b130ca4e6aee810bf830a8a84503fe1 -->
<!-- agreement-event: 894e66740f7a7d7dce17be6b342e8d921ea2e220169ae6a07a1714feac191856 -->
<!-- agreement-event: 897f9e817f413bb385b260e7df46627e2da210bc27c6063e81e46e5f085f3ce6 -->
<!-- agreement-event: 8bbc8f34a86e4c05a7c83229cf802c45ae303e758abdb17598b7a52612accacc -->
<!-- agreement-event: 8be097a19e4b762c7a7e31562af8672e09c08728cd419a90a3b1a08feb77e6ac -->
<!-- agreement-event: 8c2107ee8d135e2bfe0eb0b46f4b35778ef7bdb6288282db51c9d74e0b3356eb -->
<!-- agreement-event: 8c68f43140cc651102a67f1e260d5a605a82263926c809ce48a31c66a9918f66 -->
<!-- agreement-event: 8c76ddb9683a1dc8f541c327c5b7e79c21e4b7fac4b8da2adce1fbc1be0ae26a -->
<!-- agreement-event: 8cf2bc4f161564159358f84611b203b288f805fdf18dc5b0a28fc0ec62df0bf2 -->
<!-- agreement-event: 8d04d72d6ba1c6567138030a2159c9a05fc9335d52d04f83ccfcbfda874dce95 -->
<!-- agreement-event: 8d74952f3cb66d23964823698861e218522e56c0992c76441ff5ee5ba6390dd2 -->
<!-- agreement-event: 8da991a7df0f9d0245cb22002282794da6f6709b8f7a7ec0ee81f14f0d900fb0 -->
<!-- agreement-event: 8e43a2f50305383787e47ee6c86139d398e785c0e5509ce8aa981c8863c13926 -->
<!-- agreement-event: 8e4ee2137d9c1c646a35214603e0edc7b6380629204b71081af8de98590a9461 -->
<!-- agreement-event: 8e68df7d9b329660bb818716901866c402603fa90905d9aa72fc82b33d62793c -->
<!-- agreement-event: 8ed97adf55759d273cb91ecd6d57e2da6759aa375a965dafd2818284206e55fb -->
<!-- agreement-event: 8f22dd572e3056c5649fc93f40343e0ff5b58188b3ad519078310f30e0dd582f -->
<!-- agreement-event: 9061b3050eb4378ac5c286e4b2b10fd237f8a716e4f04975a1fcb7f9b23a4c94 -->
<!-- agreement-event: 90ade2884ba36b518cc019d7d7b0cec00ab05d35234de8cda45326d44a1f1aef -->
<!-- agreement-event: 90c53112865eb1fe065ee566f5b5ca6e2bc21bcba2ad60b6f1b7b9c7b1f048b0 -->
<!-- agreement-event: 9132dfcf34196a1070bda2961c663a0676fcea6c6bb9a9078f957a0e6848816f -->
<!-- agreement-event: 91a0ba31029f6ceafc5ad5ffea1e291e3ed60e6eaac18d377e48d60951bcfbe0 -->
<!-- agreement-event: 91a3c6ca798c7606e832178f426e09c60f1be8d5dcf321ec846296e0cfd6186f -->
<!-- agreement-event: 92f55a518cd7ad030df746dee9c48f3e5f7ec6c167974d5b775040cd54412e50 -->
<!-- agreement-event: 9331692692b56bb53d24af5fe561914c7e6b3907c45381add8a66b0338eceacc -->
<!-- agreement-event: 933f8516bc08778306b0e616bbb512aa154f5ae4121e737c90784facbb54fbb3 -->
<!-- agreement-event: 9398650435ba534f8a29b1cb23d83e304859e6bd3ad66f1a6243dfaad3967891 -->
<!-- agreement-event: 93d75f72d991de59b4140ed57d7fad35159b9f11cd7d6f44fc1ed860fdb1b28b -->
<!-- agreement-event: 9418e55e0ea6e7d5d3a8077d57a4f5b2d4ae44403e0619b8336d40e516a63bdc -->
<!-- agreement-event: 9454b94554cf4ba1341509c3e175ab4f250009dae8a6498c20f8b33e75383766 -->
<!-- agreement-event: 9524b4b1a5bc0cf2ab21150ee3f08802b19e5adef58023653171d67fd677e532 -->
<!-- agreement-event: 9561aaa7989cfbff64b8905583761e9d9abe3e013fb87aaa228a1315f5c0962e -->
<!-- agreement-event: 95e54758ca435b0098d1eb430f30be9c60eb602b3bcbd35e74141229698c4b32 -->
<!-- agreement-event: 96092bc1e197e99e9f704e42220b94c0daf6753e7ef297cb7910270a03b4be7d -->
<!-- agreement-event: 96231dbb9588c2a670a88fb41923dc39fcc4863f9468e732eb2e4a1ad1bfb44b -->
<!-- agreement-event: 965d65204f9032d92e0ae43478d09e6d37dc04d405e1e129333ef3593c7a5201 -->
<!-- agreement-event: 971efb854bd4bfd8929bd228fcaea645fb016651853ccfc6612acbdc03260c9a -->
<!-- agreement-event: 97225d3df76b973f6981afc0e94da9ac0273c77cc41958dc09b8dee71079be20 -->
<!-- agreement-event: 978a0e064928d41baf8dc7ec60c761598420467c3c36fb67721cf44f873c2c93 -->
<!-- agreement-event: 97cd99070c4834a8e03c78d8f111578d1c0a14ef29bd92870125c3ca534c182e -->
<!-- agreement-event: 981b1559238b271d0147a9999487983a893adbab9f111011bdeb44a7650cf9af -->
<!-- agreement-event: 99258d8173a18c3a18919f1a38550e4dda79f53bef70e70bdd2b3f300f2e8880 -->
<!-- agreement-event: 993a45e11bb930072310708b57037392e20ce6f0b92879738e96dbc675546ac2 -->
<!-- agreement-event: 993d83b9a1908851c9b70c6cf2802b8ae7d0bcbddb743cc822777c2f9886fe36 -->
<!-- agreement-event: 998a6f19e737bf647e3f902b521ed4f702ca7ebdacd4146bcc4ed3550f53f681 -->
<!-- agreement-event: 9ae7fe9b0fd40df8ecf0d52faa57852548282fe315eb29741c112008069a01c8 -->
<!-- agreement-event: 9bdceb7284a2dce24698114ae04832221ffa4ae7ebda0422ef334b8424374ccf -->
<!-- agreement-event: 9c4627e58a431d7ec4e575147027546f97ef6e0487ebc6c7efd1621134b1b983 -->
<!-- agreement-event: 9cd10f5648bb63c25d3a5eb5dd7032dbb38bcca49231f44ade0542bebb8c08e4 -->
<!-- agreement-event: 9cf540ff520f8f6b6bde8110b859db2bb7ecb0c1e9d52b18f9e23d1e54e8bcdd -->
<!-- agreement-event: 9d008ce481c976d90b60a76957e8f1aad06c23b30c44f8547691190a04f15db3 -->
<!-- agreement-event: 9d4dc5fc71450589ee2adc2b195d716bbce76b45de23ef9884728378a431835d -->
<!-- agreement-event: 9dec8074d094bcbbed12010051ae1120c748f5852317a5905de6f97beef92bf6 -->
<!-- agreement-event: 9f539443b31ef9d14b189bd803810ef81f150d0f3d3db808b99d9dd212389ad0 -->
<!-- agreement-event: 9fc492877860ecee229c6a2322f6025c40ee3d1214aee2ca1527bd800c5f9f64 -->
<!-- agreement-event: 9fcc6c8acbd05d6dd4c524b20a0d71f843d359df5b54e013d405d917f423e0ab -->
<!-- agreement-event: 9ff856e4c5375f70f654a4e066bdec68212ad9adf46829948971efd90bff4c5d -->
<!-- agreement-event: a01bb893a2dbc9798f681c3e6366f20253446ca2b175ae435435900b1bdebaf3 -->
<!-- agreement-event: a03b175f5e114b07a1b59c7f4b3bc05928080087e214d1c256c4ab6a2feca50c -->
<!-- agreement-event: a11c014cbe46f22652a96f5aea8e3698f1c06cacd6c019f9efe75299d295718e -->
<!-- agreement-event: a1418af8329d677cb5d3af00735669f9ad75423cb8eadc6b27e257a8616ac556 -->
<!-- agreement-event: a1e85d992c920b517e48de93486c40389e41668c72cdbb44750ffafae4040c14 -->
<!-- agreement-event: a33bc8638b33002701f8153393328fbe3f44c6998a594fae05c69c8b28e3b683 -->
<!-- agreement-event: a385acc1debaad28a9c5ad261085247ad16ba2aaf685cb1d638aed2d50a44243 -->
<!-- agreement-event: a3dabc9f5c00b4900d9e199047c0dcf4fd054893e32356bb23fa8dbfcc2a9eff -->
<!-- agreement-event: a481f9301231ede4a1b575436bfc4857f3a01eab8f2fee9657cf2ad5a1b5028c -->
<!-- agreement-event: a614ca9fc1336eea4a43dcd5764041b5fc4323d12b5fa90577f71cbbe8681c64 -->
<!-- agreement-event: a622067ca451fb63ae30406ff9f28e6ae1714ee6f720c22001b5cab8c73dc5a5 -->
<!-- agreement-event: a69701e88f0bdc532077013fd733d0ea9f1b3c916ba9efbfc98574761237d2d6 -->
<!-- agreement-event: a6f768b27583ac61340f5a388ec507119311b7a776a64f0e8d8b96a009bfdaa4 -->
<!-- agreement-event: a809f44fe9ea768b5560b1c3208617f1f644d6836d41d046b5fd614fc2443809 -->
<!-- agreement-event: a8781fc282fe2b7cfe615d30a23fba35ec68be2a68b5d3dbb41f6c67253b5547 -->
<!-- agreement-event: a87dea2f7663d8c4f6c09ed6b6f9c47bf7cb9ba2538d5e1913a7e25574f511cd -->
<!-- agreement-event: a87e57973e57a813c88ecae58efb34f70781574f5eb603c155c80c01238c9eaf -->
<!-- agreement-event: a994817e2e1a7503bc02fbf0fca4562fdd37ee162993f5034cf8a1c96f82cd34 -->
<!-- agreement-event: a9b90656f3831ce9ca2e15c397506c82c4899248b83426c81b97218e373fe6bf -->
<!-- agreement-event: a9ea983e29fdd42279a524ac4fefc22e336db13fe042db8345ad5d91f20147e3 -->
<!-- agreement-event: a9efb395848110aa0984c9e21eb8d1aa753d11a442677e569dd54044ef9c34e9 -->
<!-- agreement-event: ab2dd548ed3f15189dfb3bb7530fb075c2fc4eb67c194d69bc0467f99c2ce0d0 -->
<!-- agreement-event: abaeaf2d3bbc928cf621b2736519a6f18d2f464cc14fa922f721b0449fa29b16 -->
<!-- agreement-event: abe619619f5856b303d574af1eedd4d3ddc404e2753f6f4b39ac3fa4bf977a5b -->
<!-- agreement-event: abf9a3f022a80afcccdeade8892668156f3462a77b7606c157ba59828fd0f3d8 -->
<!-- agreement-event: ac7f5c5608c7b3be098e5dc9dcba22f49ce2105b754b1e612bccaeb940901577 -->
<!-- agreement-event: adad24e32983350a21c86e2aec96eb7edccdf03317d6bee50c35b65514691d08 -->
<!-- agreement-event: ae4de00f944bd15c4a2d7fce588f46884d49934506f61ef8a9e723faf53df18c -->
<!-- agreement-event: aee64e09052ef9eec3ee81993cbaaf734bf4972c491d9152de2760310a6dad6b -->
<!-- agreement-event: af04af65534ed38c2d7199e08439e0df1b83486c9c5862294f31c2f0b8218945 -->
<!-- agreement-event: af84e9cc46929b936425ecef98c6f135db5a3de713267b00c898fef4f61cc0ba -->
<!-- agreement-event: afa6e29fb864439719ac473438f5f9c2d6c7cebbbbeb5a7a54f5da12c231efc5 -->
<!-- agreement-event: aff1d5edec131387da6deefd899337375ff3774181841968391a71dc418af7a7 -->
<!-- agreement-event: b0bba35ac27bc16416c763ba94af86da2f2eb7133e4e75362132c23a48cfa99f -->
<!-- agreement-event: b13a5ea158a42c44e83973f1287cafb0ea341004c3d96f8547b968354bc60989 -->
<!-- agreement-event: b1452db6521cd260101ec0d07ea0fa83b93368646b57f32d3c482008fff0106e -->
<!-- agreement-event: b188b67390709c9998b29af7f6c941c68396e845cf425af463159618e5dc2b59 -->
<!-- agreement-event: b1937adb065476b04febf9ab3d66c033696a070ac7d922d9a0524e0efdf6c486 -->
<!-- agreement-event: b19a5693351ddc645919c11a534899ff081e0ebf008c77882eabcfab14afb540 -->
<!-- agreement-event: b31a846d44cc5fc37a4f0724299923e6ff391ebb6294f009f9bf58756673da6c -->
<!-- agreement-event: b322b2f07843c233760ae868a504f31c3567f59ff9ca7dd20edad7b2532efd6a -->
<!-- agreement-event: b3daa7c32e9304947d02f91f70c9dc28996ae251966f7c03e40163c42b467222 -->
<!-- agreement-event: b468738961340be26d04930d74dd8abf92851fbdfebcaffed3d44dff3689f2cd -->
<!-- agreement-event: b46b1e58adf53a24137f9e1f45245f38912d94dc47b8c96401a9e6b2cd1c5852 -->
<!-- agreement-event: b4859c11a1a2e237dc4a8d0508fc67a497172d5e3ef51fd33eede395e35c3044 -->
<!-- agreement-event: b4e5c8f2bfbcafb299a8caea4e563e8db841a0de46759666edd5d1e9a3dd3650 -->
<!-- agreement-event: b572ade1592484f3e5f49aab3f009e742c21b456f3b32fa13e307f0c503468f2 -->
<!-- agreement-event: b68cf5197358316da24fb885e96bcd9d12327bbefd4d4f2e5d38c9af33a63c1e -->
<!-- agreement-event: b6e8c07e74f6982a16941f1e38e0c8e18441a6609612d83416faf085620a3cef -->
<!-- agreement-event: b6eff60d89766027e9f58303fb1d17a53397ea8c3a52a51b7aaa6d1793c0fa63 -->
<!-- agreement-event: b7579bd7e7732746861e95b74df0182f09c5006545e09298645b5f14af5f54b3 -->
<!-- agreement-event: b7c891997476a6fb778e938ca61f997f9dfb03c8215e2bb9532a28d01e2e94a2 -->
<!-- agreement-event: b801be4f58665f209c44e0ee2a970d9304a4045d15dd2668ee92daea8e98413b -->
<!-- agreement-event: b8f6c49c65e7337a9d91ab79b4367623b240c8dc6360d638846c9fcb8a629051 -->
<!-- agreement-event: b91be3fe11a50ffcfc6b80e62f1b5bf88678cce4432f850551691f58600a4a78 -->
<!-- agreement-event: b933d56492e9297356ad5390e5f759767870687996f983b3065dc53ed1b93fc3 -->
<!-- agreement-event: b9a9da2f00deed3e86f9963ecf6f82a08dfdac4ddce08ef47900f153dffd9304 -->
<!-- agreement-event: bb1c431d291c627409f29048f6263e0bf0464e608132708beddd1fff7ab9f0fc -->
<!-- agreement-event: bc48bc473b731863b590f7a48a6747c661dd5a83010fefa27b3646cd94adbe0c -->
<!-- agreement-event: bd746cbbe9455a28a1af1adc3b00a5912c2a090a3cfa37fc4b235d2ba4ea5a0b -->
<!-- agreement-event: be385c06801e0217c46ce4baaaa8cefebc08413ebea57dd0e29b34662e0101ab -->
<!-- agreement-event: bf519b9bb546d43cb3afc9eb12b6be83119a1eb188001b8fb0a1e25d46d35b2e -->
<!-- agreement-event: bf6c349131c7b47d21b03aaf1f443d67fbcc79a8f659e61e0b51df3dbc33b30c -->
<!-- agreement-event: bf6e079dbc700f389b38a2138883dedf35f54313f4b9584373de4a9f9d41afca -->
<!-- agreement-event: c0281528f7c8ac875464aa484be69fc4b9f3acc255285e76a984bffc7ccf5e13 -->
<!-- agreement-event: c0686634af780cb9316742aa2e637d6d0d2db07868fe5841b9dee4d753984e2b -->
<!-- agreement-event: c085c59dcd823248ce099138927bdbde304ed7648837743b5af559f8a5a4bb18 -->
<!-- agreement-event: c0a207f85b15e8b343de6a695d662e0b5134f8b1632462690e745dd47d427a13 -->
<!-- agreement-event: c1c126e9e80830307f377a77b19740ad604ca6c9c55e3e526c95b23e6d3a511d -->
<!-- agreement-event: c1f3360f940d14571714ef7ecc144d930d43edec748cd7befaa2ab671a8c4e41 -->
<!-- agreement-event: c1ffffd4db6f867a75687bce8dbc834cce5d1a86939fff8d4a1d33d947b1b1aa -->
<!-- agreement-event: c28cde77e97e406688696e56d07f5ce4515e954ba18fa5e32cd83ac5aca60a49 -->
<!-- agreement-event: c347c01932bf7305a7679895be38b0d9d7c50af1a50ba75f0da245b529265cea -->
<!-- agreement-event: c347ed6113c9772e34e012018675973e86b510021c493f5abbb14ffa92bf2764 -->
<!-- agreement-event: c35bb0feb2df8d76e8cc73d7b86b953a003a7ef68304e20e5987471488b8059d -->
<!-- agreement-event: c36146b92fe17d4bf56786b073dfdc8d4c3b2e35967269e94e69e13302a87665 -->
<!-- agreement-event: c36aa2e0ea9c888d863264b997c1c36329dd067455e58507f48debdc83df79ce -->
<!-- agreement-event: c4baa61ef8a0239ace447bf879ba64b5447f1fbaa1e707e6aa3df09ec64afa6c -->
<!-- agreement-event: c53f91a81269fe0785360a2ed66a6708499116f10f2ad071d94c41393127e317 -->
<!-- agreement-event: c5853f58402305cc129029cdb5640e980e9e7b1e2e6d505c5363d6a690e497fc -->
<!-- agreement-event: c6c797c5659173c38b659f6e2c1957023404dcb5b9a751f60070243064ab2d2f -->
<!-- agreement-event: c6d1d439933aa3ec790ed10461160e0e165034752957ee05e3c8857a5f3f6eaf -->
<!-- agreement-event: c77fc54ddb0ce00e735793ad17d66d03a0fada9e1a475cdcd56bbc07215b0e5b -->
<!-- agreement-event: c8d798a17186ca3476f1d2418d6533104669f2ce8c5b200890b42b5d1c79dd6e -->
<!-- agreement-event: c8e780b177fee7ddb17c390163bedb1b01f863e52e836537aea4a360737c86bb -->
<!-- agreement-event: c9244a208aef67265e0cd16758e895bef092f919f848b3b786bfb99ea09b4caa -->
<!-- agreement-event: c93712a58936fcd5b140208d55d94ecf3c7e9a572b07141ddbf6d2576f8273c5 -->
<!-- agreement-event: c9b3120c187b53403bb5cda7ad735f42d2a06581181b183a412f86c10a9dc297 -->
<!-- agreement-event: c9e687a4d1f5054b7ab58c41411909f8db444353b58fdbbbf9a0eeedd5e44054 -->
<!-- agreement-event: ca4469f3d196ecbe2d8d6af7cfbd00cc5152a2018cdf63697e8f3a8be708afff -->
<!-- agreement-event: ca9db0f38c597c8bbaed2e240da267fe418fb4b71c99d12d2713b746920e893d -->
<!-- agreement-event: caaf508531573b68f3e985dc0a31ab1a0f6b16c63951b14efef87e461fae89a3 -->
<!-- agreement-event: caed96fcf1d78479d6cdbe09bdd4547add5b27d63086e57d42df75fd48ecdad2 -->
<!-- agreement-event: caf3130dcad53f2411d22a4c8e6631fc9d66fbe22e348ea72cc20b3cb681261d -->
<!-- agreement-event: cafe1a76042ad4ed39cfa5bd9bbffae25b9c5bcffac62e73d5a3f4d3d2e978ba -->
<!-- agreement-event: cb014648471cc50fdfb5e307c1f27fb07f71b523790647ea458ec4031a317b26 -->
<!-- agreement-event: cb263a67e7f429e427a316220e9cbdfc2fe7178f814d03c1c852915ddb82910e -->
<!-- agreement-event: cb2ae04221f035b879f10bf3c6afee0b8e4c3ca2fbffeeb1ebcc3a78d0bb8650 -->
<!-- agreement-event: cbd5eccd64fc30557849ff7bc2b58f5c7ae9bbe18b6d80669b683f1267b90010 -->
<!-- agreement-event: cce9f07afa4024fd9c3a0e4ec23857599fe143a705226ece1efd0afe9823afd6 -->
<!-- agreement-event: cd5d4b379612014c484e96b511c86111edc7bbdff44c9d297ae88c7b3bd00496 -->
<!-- agreement-event: cd656ed77628b483439254f27fcae83d8c5c17232cb644bcfd64fb634b7094ba -->
<!-- agreement-event: cd67bb4029bdf738697b461ade4a6871ca1574dd8dbe13e14fc34f7c6a559ead -->
<!-- agreement-event: cd9032a3333bd142065f852030074471305383a4d50b2e5b09fb95ed746ed5d0 -->
<!-- agreement-event: cdc36d33e5fcec2a253a6477b7e03972c3f1438cae06bfd5463a0ca74c75618a -->
<!-- agreement-event: cdd4cebfe8162dca62ccc787148fda4b3eed5e642858ebb3247d02a666693c53 -->
<!-- agreement-event: cdded482641b81d439ac0b85226150cf40b63744ee218d8546e2d8a8424ab4e1 -->
<!-- agreement-event: cde102f1fcc77dc3c6bf991b9d47061b170e4988af8713b3d2770c06c5853dd7 -->
<!-- agreement-event: ce9cbe1c1ab4e2a3001ebe8c337a7d3074f39e1f5e4283872d5891d9490b8f5e -->
<!-- agreement-event: cea93688eb7cf9865a5d066da89f4e83e50ad554a112ed8a2cc37b65132f999d -->
<!-- agreement-event: ceca056f5059bc38ffbf863eb8e744e02c4ae892db2425bca71cad47347b837b -->
<!-- agreement-event: cef873c86b932a140dd78556ff2fe3f4d7bd06ab645cf7ddb737e74a74132fb5 -->
<!-- agreement-event: cf9c165704eecee1608511c4dc09cdddbd48b3305a004391a53cf4cd37cc5197 -->
<!-- agreement-event: cfd3ecd191fdeafa269a19757764fea9b5b2dafe7cbab7425d39f5d62e8d6525 -->
<!-- agreement-event: d11218a842ed6860b2e25989d218cfc23a0b8f62c6703b798892021d9aeab0ad -->
<!-- agreement-event: d130f1f0a5b1472c30ac6df226e4b890c33bab056e6da7a7a1eae5e0065aeca2 -->
<!-- agreement-event: d13ef82afcda2f6b3a3d5646f39c318a2462c96abee179b2faac8089d937a8d0 -->
<!-- agreement-event: d14ef376fabca73e7671690d34ff2b5f6d34da588f7fe9ca42da45be459cd582 -->
<!-- agreement-event: d170b9da6937b252be9000d3986aa8eda0971e5b852827dcf0eedad215476429 -->
<!-- agreement-event: d19363eb2d68434499ccde3f90317dd8dace8ab254b20314c908d05f771b0147 -->
<!-- agreement-event: d193db547218c1819d884858d150a70c9756d1ac251bdf21d68eac54540f824f -->
<!-- agreement-event: d1cad598f97f9707c50daad3d593aab5b4684e00ae0945f23f37089035b1426d -->
<!-- agreement-event: d21a83a2d4c5a5ea49b7d787c68b184bca7524a6d6e92ba68af508263d1212ca -->
<!-- agreement-event: d34b9bee2595f7d491a6a0f19fa648de203a8f432a97646ca254d7b4beb21ccf -->
<!-- agreement-event: d47d63ef73a24f2ae3b53fde748fc85b8054d756215a298ccd84191a5646a516 -->
<!-- agreement-event: d49e3d5885da103d499bcbc53326cdc9091b79596aedf1da8dd7e4e10b5f2e0f -->
<!-- agreement-event: d50b686f53b616aa964e4bbd413d13f7f1f01b03f36fd13c05b0302a2045d0d3 -->
<!-- agreement-event: d565a568157ac19aa1357e1de2acb8ed97fd3e9de91f1a420af89f99f5c434df -->
<!-- agreement-event: d63387e85b346e204d3fed5bbdff55a050f4764ea09ff9dc20fc6086ab7ef132 -->
<!-- agreement-event: d6806835960f80d6ed1b26650b8eb91a43b10c87b84b93daa4501b07db600a57 -->
<!-- agreement-event: d8035514d3a33dd49c4c28067908bcf630aa5b24e68067b5405a8b81d16d2d73 -->
<!-- agreement-event: d8641f3942680b59464e1eef900251bae566c4209ac27b7136cc18f416d59ec5 -->
<!-- agreement-event: d8a252137090601bafa9ebe0d3bb10eb3cb1163e51489e1ead63d32430184264 -->
<!-- agreement-event: d8afb5041774633df95376b29b95b06956b5f8a4c82c29e28017745128d5f902 -->
<!-- agreement-event: d95ddf21f79d66d6fbed3c9f76a18154d65fbb34c2fee5e9d02566f7a720340c -->
<!-- agreement-event: d9c4022d2b7d2644e31bd8c8fe516ae58d7882fce257789df62a92eaa333f926 -->
<!-- agreement-event: da2d60886721722b473885d638a185ed212345becb3d5b8994926a7df4c7f0bf -->
<!-- agreement-event: daf4c1d92c7cb63df377708efb9aea24d5e86f084f8c238934c34942e473be51 -->
<!-- agreement-event: db12e2d7cbae8b6417fb0a42aab6eaf2eec56f0edcdc0963fa1b2dfe20dfe522 -->
<!-- agreement-event: dbaebfc45093f03ac558b8bbe6b68cd47b67e284149acfa60c571660b1a14ad4 -->
<!-- agreement-event: dbb07266e8feb605c12eb65fcdcbf84e33bb3209ab6cff5596e7ed01817d2f6d -->
<!-- agreement-event: dbc829a270c1bbe931349422da82fc8c2ba5a68dc2c970bb01d1623cab0c1e67 -->
<!-- agreement-event: dbd6c82f3be5b13758e01a3481f843fe08c0fd895affc8aaaf2891767b0339d5 -->
<!-- agreement-event: dc4f9cc366e0824501dd3085c24416847b916968bc3677b04205143f2fa44023 -->
<!-- agreement-event: dcef7f6276448870b84a7cf46d90034975f71c7ff17e469570757c5a25a04281 -->
<!-- agreement-event: dd18d5fdc341a45b142c1320bb63a57bbcf405f8a43ad00af18506d6fe351f7d -->
<!-- agreement-event: dd2415758a1971d6d8749ef07e8f4cb1978d33ef889d4f9077a399588d676d34 -->
<!-- agreement-event: dd9f277073af032a44c14077cae8120c973ec51a88631ec246b582913617399b -->
<!-- agreement-event: de44f0f4166448883433a60a645311a27dc05b936b4087cb4546f4c918cbb89e -->
<!-- agreement-event: de707354ecd75524dd039c3fb77e2b0b9722d451b3fec71329c5228cc0899d8a -->
<!-- agreement-event: de72b22891181fb7c4e7c7bcf25d05fe5f2d13747f1ef222921db8a624dd2a7c -->
<!-- agreement-event: df484ca3e95241be18d81d3c45ca96347b0abf5b7b7bf7973ebd313177ce4bf0 -->
<!-- agreement-event: df491eb2aa0df6ba88c40590cd85ac5bcf745539bcb2e5ae2c0c5615cc8aa85d -->
<!-- agreement-event: e011316bada16cf275fa9d5411d1ad27d155e8c6d793027b28d3501c50481aaf -->
<!-- agreement-event: e10f14f7269f41bf344a6294a3c1ca198f87397c6af2a2212bab1a8f24e03ddc -->
<!-- agreement-event: e1bd82932a1a3c9242378ed31cbd992a62eb487691e7f9e8e819046c6dd7e3c9 -->
<!-- agreement-event: e25f8269cccb681d1cb84abc0b3c89b06dbe06b6152eed84256160e25803a142 -->
<!-- agreement-event: e2f163057cab93d7b07086e1991746847f8f12c348afc601ceddbd247a970f94 -->
<!-- agreement-event: e44d2f088152f6954962b951e1ab23221362201f0ddc30aea3302a0cd8bbe271 -->
<!-- agreement-event: e48fe9f341cba1dddb5055f668c0c874118ba82b0c40938c04815ed4818081c0 -->
<!-- agreement-event: e4a92cf96755717bddbafd0900f8f8ec6a95ef3798d5c293110024400c1c2cb2 -->
<!-- agreement-event: e5a5e1813905c27972bda3344b75cd593ddf339591a54367db07829d67145b4a -->
<!-- agreement-event: e5d9f43ecf990227dba1169f6181df6521480284f421950c60f96e7138e2615f -->
<!-- agreement-event: e640d999aa841e8d40f1a75917ac9c7c6107878d11b4715e7932ac70c67fcc8f -->
<!-- agreement-event: e650762d0cd600aa60f09e7a9e7ee9d5bbe1af7b6c6db5b019e8399f4a0f9ab1 -->
<!-- agreement-event: e67bbecc34777f1649665653690b7d38a01ba3b9825a7397da31098e1d1534d9 -->
<!-- agreement-event: e7044d02c49e2edf982b05481975154c7600d976410a69966e1ede9cee38fbed -->
<!-- agreement-event: e78847f3d93762f59780637b6b21a96f74c04e85536e0daea9273b21cc5b2c0f -->
<!-- agreement-event: e79578e836c1e9ad5aa5e317e32919aaf8de8946b5e39866feea6eb506ec9087 -->
<!-- agreement-event: e7a76ba8c5666f2e19b6299ca2e94eaa14afb400c4096f32f5459884ef9d338b -->
<!-- agreement-event: e7cf2e9d1213ce9fbbb354837ae5eb97f3adfd440812d1da68806e50bd29da08 -->
<!-- agreement-event: e7e2df6c2e50ee698951c3e9af275d02c8081abc60843627522a9af0e44498d1 -->
<!-- agreement-event: e80fafa988cd0d3c36fc35479dcd70fb613b0ed060d98bb61a8fcab4975de9b0 -->
<!-- agreement-event: e813ac37d9f682d8d36923a741b492a79dadff88241f87679041eb7cd87cbfc5 -->
<!-- agreement-event: e863ebe14321e70706f9835fc32cae9a5f4a8ace437cb90a04100faf32c9a108 -->
<!-- agreement-event: e873aa0b73f8da8e073ef96b02eceb494efa1d4003a147271608d352d8db1bcd -->
<!-- agreement-event: e9973c67141463c464c54fae6d34908872dace413cbade6c4b4990a2e686985b -->
<!-- agreement-event: e9a0db2cf9166b3eee38261260f0f59e1068a1baa0f140a24960d6c4503999a4 -->
<!-- agreement-event: e9c9646928d72d54aec24bba738164993618a37e574003106453942320f19fa2 -->
<!-- agreement-event: eb27170c97e24a794318e7e82883264bebf6d2a9d8bfe5fbf739b827835d4d56 -->
<!-- agreement-event: eb9b4bc799413eb29e887a952d5d2f88ff51e43f296e55587a428d8e2693a3ad -->
<!-- agreement-event: ecfd87c9aacd93cd5e8a3e8c5d82228680d45aa64d34810a1e9271d2cbad074c -->
<!-- agreement-event: ed15af3e57199fc8447621c17de2de3adc6e4d88997328cf005991772ab5ee11 -->
<!-- agreement-event: ed838502cf7c59a06c16c54a97ec44282c2f115fb73a586de85d78c45bda42c7 -->
<!-- agreement-event: ee2b23529272a0cda0e848c7232bd4acfbd0ca73619dbff693adf9401c16a708 -->
<!-- agreement-event: ee49635b7b904f3733f68bfbd064855b4ed4352859a8ab25b7bb9d75e4f6c085 -->
<!-- agreement-event: eea4d8f6f2c1cdc7c5895fa7f40cc1f8810316f910312ba50378254dedd59da0 -->
<!-- agreement-event: ef3cc9fbd55deec48cf198e873daa3b190192ef473c3db5547b02f287855e39a -->
<!-- agreement-event: ef737b566959f2b996f5cafd5d385fccfb255dbb26fb0927b0a61afc381233ac -->
<!-- agreement-event: efc9a9a4657e93fbcebeb840cafc3faf78b13ddb898bb8b20d601b27381267c6 -->
<!-- agreement-event: efd7e5cb6f5ac36a6530fa106190cfbecc639f318b477560271331d8677c2e09 -->
<!-- agreement-event: f09ea1c560257746e0d1b285b46085f867b1af31e99110041c5624268ecd10ba -->
<!-- agreement-event: f0ac939a25667b3bfa099f076ad29f3df90591d3427e03eafabaf5cbb92cb96a -->
<!-- agreement-event: f11805eadf47db1e3ceb6e444a7aa32a79e21a07b1da226fcc81c1f7d06cc6a1 -->
<!-- agreement-event: f1953b378c2e20c4065e740e991f781a6004c2977dafcae6cb1dc069e732943b -->
<!-- agreement-event: f2c723eb72ddcf499cfd441fd6b75445ff6dcf02658e76a9bdf96902b806dd4e -->
<!-- agreement-event: f2f4520adadcb5e8d6a9be722f0490ba98c132faa5d0a68e3e81a62621acd8b3 -->
<!-- agreement-event: f2f9621d994fad883f28fa0b2c4970b61d8fb48442e3608f84f18fbbb4dc87cb -->
<!-- agreement-event: f3189cb61ec3bbb1d9ca2192011910055c66b20d959e6e7dd28cbb585aad2918 -->
<!-- agreement-event: f35f4c8927d727655d6f8a1541a222798715eee61b68a39f908b8d4e713b5926 -->
<!-- agreement-event: f380fb2e99f587e4c732f1daed6c2a7ecec94e926e231af372bf280adb2c5c0f -->
<!-- agreement-event: f3a1fdb4d437e6286e0d00afd3fee695474f3c59390733a8a06b84b08d1b0d5a -->
<!-- agreement-event: f435f717ea1fc367ab700101ac45d9183bb4fa0ab76b6776487014e4fb3eb3dd -->
<!-- agreement-event: f5269e8d8f2003ae14751e3529fd17715a6f04ab58a507ee02b31d5dc3f9db72 -->
<!-- agreement-event: f56b57b9c42074a6ffa8264007870d505b3bc8905db988a3470ba24e133b99bb -->
<!-- agreement-event: f590aed68e449dea5be4a529d4d4027f9fe6d8ea91591d4a149acc7452434bb1 -->
<!-- agreement-event: f5a8c1d6b79e87c7020924b7307be4b69d2abd12ce77cfc2828a421a788435a4 -->
<!-- agreement-event: f610053b2b4bd4c4002a23419f55152c075986487b13a8845516531d067be7ae -->
<!-- agreement-event: f62919fd2ff3705b7194a28265f8ef3b7aaa5bcd5a2b575c59bda7e0c4229248 -->
<!-- agreement-event: f7a23513dc94331bfeb40a0dce9a116f695bce303796ebd118fb665bcd368420 -->
<!-- agreement-event: f889b3c70802c2de1bf76eec0946c36bed086771bff910f16d6757b097097982 -->
<!-- agreement-event: f9074cd417fce678d1f31e6d9c72dc170bc3789cd6935cbf65e913dc60a32c96 -->
<!-- agreement-event: f99742668c3abc013bf314e59757f2f6093f7405b59e01350ab7692edf5b3c9f -->
<!-- agreement-event: fb144a173a627029ae39f8d1bc372a722de322165473b7d327c4f29e9bad91e8 -->
<!-- agreement-event: fb48950edd95c0d711b51c6350533d4b19afa335b20a6d580e64704765626306 -->
<!-- agreement-event: fb5446a129b8e423f23b8adc81fc4e61f0bcf3f112ff9373400643556c8e493d -->
<!-- agreement-event: fb695040baf927acde4ffc137d7d9711525238479903d3acce6f78840f430aef -->
<!-- agreement-event: fc27e997ea878ee4be494aae678d81c396fc7d37a100a02d3577cbbe40e4c0f7 -->
<!-- agreement-event: fcc0d95f36594676429054b9e27060cb073b8abf1de0ba10ab41dc255b9c63c4 -->
<!-- agreement-event: fd771b3ceaa103abe56e2f53325c45c33de73546584786463c4d5dfcd967b750 -->
<!-- agreement-event: fdc6c23ff37de3afc5903f2787bca8b6f8619ef57968e01ec3fe92bf52be126e -->
<!-- agreement-event: fde8040965864119062eefb115e2a379f42324fef90e8ade5851eac00c09a883 -->
<!-- agreement-event: fef4709d994e391299b7752805b3fd2917a0e93cfe435af902a8cd26ff63842d -->
<!-- agreement-event: ff17f4981d27b217531f4a5fa5c7b49cc718a6764e8856ede19302e559a56b6c -->
<!-- agreement-event: ff45b094a7dc7da14d3ac0d385e23fb1fbed8a6b74d8d7f719a297d5460590ef -->
<!-- agreement-event: ff4e2da55fafff1e10b68852b66d9418bbc641cfec5389e6f33f912d0ed4379f -->
