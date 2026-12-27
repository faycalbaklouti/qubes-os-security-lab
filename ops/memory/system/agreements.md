---
description: Agreements - standing working agreements with my person, with how often each was broken
---
- [global] Keep the omo goal running until the work is finished. Do not let it pause or become blocked. <!-- id: 02db676de3; by: agent; n: 3; since: 2026-12-14; last: 2026-12-23; status: needs-human -->
- [global] Always disclose fully which models were used for all steps in every issue and PR; PR bodies must name the models in the closing disclosure sentence, not only on the proof page. <!-- id: 09ec23e95a; by: agent; n: 2; since: 2026-12-14; last: 2026-12-16; status: active -->
- [global] No embargo for our findings: treat them as public from the start. Xen security reports may go to security@xenproject.org, but the mail must remind them there is no embargo and the repo is public; never promise private-first reporting. <!-- id: 35da59a2a1; by: agent; n: 2; since: 2026-12-14; last: 2026-12-17; status: active -->
- [global] Never duplicate submissions: before queuing, drafting or posting any PR, issue, mail, patch or comment, search for existing ones by us or others (GitHub incl. closed, timelines, ACTIONS.md, lore); if found, work on it or report it. <!-- id: 789edded14; by: agent; n: 6; since: 2026-12-14; last: 2026-12-14; status: needs-human -->
- [global] Scaling through remote machines is allowed (use remote for fan-out if necessary), but back up the remote transcripts just like the local ones. <!-- id: d5f7e73ef4; by: agent; n: 3; since: 2026-12-14; last: 2026-12-14; status: needs-human -->
- [global] During this Anthropic outage, remove all hard Claude dependencies, use either Astra or Sol in Claude’s place, and prevent automatic switches or fallbacks from returning work to Claude. <!-- id: 3395637a66; by: agent; n: 3; since: 2026-12-22; last: 2026-12-23; status: needs-human -->
- [project] File security issues in QubesOS/qubes-issues only after verifying the finding and grading its severity, and include enough evidence in the issue itself to support the claimed impact. <!-- id: 065c1dcbb4; by: agent; n: 2; since: 2026-12-23; last: 2026-12-24; status: active -->
- [project] For the independent review of Qubes #11460–#11465, use only the supplied observations. Do not browse, fetch reports, reproduce failures, analyze exploitability, infer impact, draft public prose or post. <!-- id: 0d5a131b20; by: agent; n: 2; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] On ovhvm1, remove all temporary files and test qubes, USB policy files immediately after checking. For Track A, prefix qubes `ta-` and remove all `ta-*`, including leftovers, with `qvm-shutdown --wait` and `qvm-remove -f`. <!-- id: 32994e9db2; by: agent; n: 3; since: 2026-12-24; last: 2026-12-26; status: needs-human -->
- [project] For the internal model-routing verdict, use only the supplied verified facts and exact post-change file:line references. Do not use tools, read or edit files, perform another review, consult agents or communicate externally. <!-- id: 34f9829740; by: agent; n: 3; since: 2026-12-24; last: 2026-12-24; status: needs-human -->
- [global] Report the actual model only if known; never guess its identity. <!-- id: 65eaf238de; by: agent; n: 3; since: 2026-12-24; last: 2026-12-26; status: needs-human -->
- [project] On ovhvm1, always wrap dom0 qvm-run calls as `timeout --foreground <sec> qvm-run -p ... </dev/null` to prevent background terminal reads from stalling. <!-- id: dbbb80e403; by: agent; n: 2; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] For Qubes issues #11460–#11465, state what was observed and what was not established in at most two short sentences per issue, without asserting unverified behavior or ruling out impact. <!-- id: f5a9ae7468; by: agent; n: 2; since: 2026-12-24; last: 2026-12-24; status: active -->
- [project] In Matrix status notes, write GitHub references as `owner/repo#N` and use full `https://github.com/faycalbaklouti/qubes-os-security-lab/tree/main/proofs/...` URLs with no punctuation touching the end. <!-- id: 4a1fc8144d; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] For the six December 25 posts, check each exit code is zero with no link warnings, confirm rendering with `matrix_bot.py read 8`, then delete the temporary JSON and report all six event IDs. <!-- id: 502ef3a1e3; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] For the six verified December 25 Matrix notes, check the JSON hash and post from the Claude Sonnet 5.6 writer session using `note --finished` and the saved `--thread` root for each lowercase reference when present. <!-- id: 6baff6cc4d; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Keep the private report explicit that only ordinary files were tested and the cross-directory symlink test was not run. Do not give archive attack or test instructions or speculate about security impact. <!-- id: 7c16398c44; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Aim for 500–650 words in the private xen-netback report, with plain wording, precise file:line references, no em dashes or bold-labeled bullets, and no attribution or model ID. <!-- id: 841e84c8f7; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] For linuxboot/heads PR #2295, report only genuine reproducible defects with exact evidence. Exclude nitpicks and theoretical concerns. <!-- id: 93911db56f; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Never include email addresses in Matrix status notes. Describe commit author address changes without spelling out the address. <!-- id: 9b42854469; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Write each Matrix status note as one flowing plain-English paragraph of 2–3 short sentences, about 30–60 words. Use no headings, bullets, bold labels, em or en dashes, commit or tree hashes, lane IDs, or tool or verdict filenames. <!-- id: 9f86bcef12; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] For linuxboot/heads PR #2295, keep the aws2 checkout read-only, isolate tests under /tmp/review-heads-2295/test-astra/ and do not post anything to GitHub. <!-- id: a926b0673d; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Keep the six December 25 Matrix notes local during drafting. Verify their formatting and return the JSON, SHA-256 and exact model ID without posting to Matrix or GitHub at that stage. <!-- id: c932f25296; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] For the private engineering report, polish only the supplied evidence. Do not write code, investigate, run tests, use tools beyond loading the prose skill, post or change files. <!-- id: cc6003610d; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Leave `[agent]` and `**Finished:**` out of Matrix status note text because `matrix_bot.py note --finished` adds them. Omit the AI disclosure trailer. <!-- id: cd651454be; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Polish the private xen-netback developer report using only the supplied verified facts. Do not use tools, post, delegate or turn it into outgoing mail. <!-- id: d2c5fa48de; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] For the private shell evidence check, use only supplied results and return PASS or a specific overclaim. Do not use tools, browse, perform new analysis, draft prose or recommend archive or security tests. <!-- id: f4dce5e40f; by: agent; n: 1; since: 2026-12-25; last: 2026-12-25; status: active -->
- [project] Save Track A logs, `REPORT.md` and `verdicts.json` under `aws2:/tmp/qubes-wave-live-20261226/track-a/`. <!-- id: 0030b3ebe8; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Polish only the supplied openQA PR #71 results for a private summary. Do not use tools, browse, call agents, change files, perform Git actions, post externally or write public PR text. <!-- id: 06e4e95c3b; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the private Qubes preview, check dates, review overlap, the table denominator, comparison scope, historic exceptions and model roles. Return PASS or CHANGES_NEEDED with only specific factual or clarity blockers. <!-- id: 0c72b82967; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Return PASS or CHANGES_NEEDED with brief reasoning only on how option 2 presents the original reviews, later comparison and 20/4 counts. Do not supply new prose or treat this as a release council or technical audit. <!-- id: 0caf1594fa; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the `lab-gui-pci` Track H regression tests, do not post externally or edit any Git repository. <!-- id: 189f44ecfc; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Tighten the openQA #71 README bullet without a comma splice or the indirect phrase “reported package list failure”; keep the parent setup, mapped RPM/dpkg comparison and all three outcomes. <!-- id: 31bd0094e3; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Limit the final private Qubes coverage preview check to scope and clarity; do not treat it as a council round or publication approval, review the whole article, or produce new claims, reports or public prose. <!-- id: 31c4f6cd3c; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Whenever a GUI layout or stacking defect reproduces on `lab-gui-pci`, capture a full-screen PNG with QMP `screendump`. <!-- id: 38e22ea8e6; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the private 21-judgment Qubes summary, use only the supplied aggregate facts. Do not inspect the workspace, read or write files, use tools, browse, run commands, contact anyone, test VMs, post externally or conduct further review. <!-- id: 3ccb9fd9a1; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Confine Track A live tests on ovhvm1 to `qubes-4.3.2-live`. Do not touch `lab-gui-pci`, `lab-maybe2` or `qubes-4.3.2-snap.qcow2`. <!-- id: 42cfcbbbca; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Edit only the two supplied recovery README snippets without tools, files, code changes, system access, memory or posting; return only inventory_line and permissions_line as JSON, preserving all other wording and spacing. <!-- id: 4315909c8a; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Limit the Track H report to Q44-G-0013-02, Q43-D-0036-01 and Q43-D-0006-02 and the supplied observations. Add no procedures, causal diagnosis, safety claims, test suggestions, lab host names or system IDs. <!-- id: 4436835627; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Return only four short sentences for the two follow-up verdicts, one stating the grounds and one defining the scope for each item, with no new claims. <!-- id: 482e95c72c; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the internal Qubes coverage editing review, read only coverage-editing-note/PLAN.md and its facts.json. Do not investigate technical claims, run commands, write, post, browse or consult agents. <!-- id: 5fa4f682de; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Return the private Track H prose as unfenced JSON strings part_c, report and status, with model separately if known. Keep the user-only status to one paragraph of at most four sentences. Use no bold lead-ins or em dashes. <!-- id: 60079a65d2; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the private openQA #71 Option B candidate, use a Claude-only writer and return only one apply_patch revision of repo/README and repo/tests/check_packages_versions.pm for aws2; use no tools, file writes or external communication. <!-- id: 6815dc535c; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Return only the short openQA PR #71 summary, leading with the result, a compact table of all four full 40-character hashes and a before/after table. Omit bold labels, em dashes, emoji and next steps. <!-- id: 6963eea1ff; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Return the 21 triage grounds as a JSON array of strings in source order, with no heading. Use one dry factual sentence per row, ideally 12–26 words, preserving exact identifiers and relevant issue references. <!-- id: 6d069d10b8; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Write the private Qubes classification summary in very short, plain English with a compact Markdown table by track. Use no bold lead-ins, em dashes or generic opener. <!-- id: 7382322a2f; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Revise the existing unsigned commit for QubesOS/openqa-tests-qubesos#71 as requested by the maintainer; do not add a follow-up commit or a new parser. <!-- id: 77f58a1d1c; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Save Track H logs, full-screen PNGs, REPORT.md and verdicts.json under aws2:/tmp/qubes-wave-live-20261226/track-h/. Report exact installed dom0 RPMs without claiming update freshness and state that KSM status was not recorded. <!-- id: 89fef81836; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Shorten only the openQA #71 README bullet to about 30–40 words, ideally under 255 characters; use short sentences, name `failed` directly and keep the mapping path if it fits. Return one fenced line, no tools, code or outside action. <!-- id: 8cf5883458; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the private recovery status, use direct Sonnet prose and only supplied facts. Do not use tools or files, contact anyone, send messages, edit, research, analyze security, write code, update memory or post publicly. <!-- id: a870465b1b; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Use direct Sonnet for the private Qubes OS 4.3.2 Track H lab prose only. You may read the clear-human-communication skill. Do not edit files, write code, consult agents, post, access the network, test, browse or research. <!-- id: a89c50a8ff; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Polish only the supplied Q44-G-0044-02 and Q43-D-0093-01 follow-up verdicts. Do not review other items, conduct a review, use tools, read files, call agents, browse or post. <!-- id: b243c2ac19; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the private openQA #71 writing task, return only the README bullet and commit message in two plain fenced blocks; use no tools, network, file operations, subagents or external posts. <!-- id: b98ecab872; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Label Track H Part C (Q43-D-0006-02) as a baseline only, not a pass or refutation. State that the high-count case was not run and draw no conclusions about authentication or isolation failure. <!-- id: bad7d8ae9e; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Use `intro_if_installed` for the recovery fix only after proving live source equality and a successful isolated 86-test run. Use `intro_if_staged` if not activated. Do not speculate. <!-- id: be47efc6f2; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For openQA #71, use a capitalized imperative subject of at most 60 characters without a final period; explain the version risk and skip condition within 72 columns, without trailers, test claims, internal terms or em dashes. <!-- id: bee8f78d18; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For openQA #71, limit checker edits to the single path variable and -e conditional, exact failed-line match and supplied record_info skip block; leave the previous commit message unchanged and outside the patch. <!-- id: c008114666; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Polish only the language of the 21 Qubes judgments. Preserve classifications, add no facts, operational details or overclaims, and leave file transfer and JSON verification to the user. <!-- id: cc1f3844c8; by: agent; n: 2; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Return the private recovery status as JSON strings intro_if_installed, intro_if_staged, detail, publication, pending and optional credit. Aim for 130 words in 3–4 plain paragraphs without headings, bullet labels or filler. <!-- id: dc81391b0d; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Exclude the third-party Vultr account from audits, backups and generated recovery READMEs, including the inventory and chmod arguments. <!-- id: e9d9c1f4c5; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] Confine the Track H live tests on `ovhvm1` to `lab-gui-pci`; do not touch `qubes-4.3.2-live`, `lab-maybe2` or `lab-maybe3`. <!-- id: ead52aaa76; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For the final Qubes preview check, read only coverage-editing-note/{preview.md,facts.json,reader-scope.json,text-origin.json,PLAN.md}. Do not research, write copy, run commands, post, delegate or edit. <!-- id: eb174da1f9; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For Track A, record exact installed RPM versions in dom0 and fedora-44-xfce and check each target line read-only against upstream QubesOS `release4.3` and `main`. <!-- id: f986a31da8; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
- [project] For Track A, do not post externally or edit any Git repository. <!-- id: feea768788; by: agent; n: 1; since: 2026-12-26; last: 2026-12-26; status: active -->
<!-- agreement-event: 0078c794f5844eebc864d279103e5828f7cb2f90d65d92ad172bc69531d53b60 -->
<!-- agreement-event: 00ff79a252e81c2002232b73650f429ec094331a07859955c60d06c22d918593 -->
<!-- agreement-event: 01908325b2871d51d18f664bcbbcffe5cd49493c968f9545f3677c62a88cbaf4 -->
<!-- agreement-event: 0237a4a56a9eac88d7ae3c6648db3df564e7d79cb701390576d38cc4934b34fc -->
<!-- agreement-event: 0311687ba357828d2f6deeabda7dee99d5de8514b9aa9d22cb5f3644e7eaa967 -->
<!-- agreement-event: 0350568b6b0b58a2cf1692d3f2161dbe6f4d030a85240e254fff1d2e5e18b882 -->
<!-- agreement-event: 036214d7488ea2fa3afa86911999f70f03773664fe9deaa51e4f1bd082fe487e -->
<!-- agreement-event: 0397bc3f444222c1b91d4f9ee65331c827682bf24277397bcb166116516460f4 -->
<!-- agreement-event: 0457396a8798013390f87c0344373ce645b722de4e5929fe9b642b5d446ffc0e -->
<!-- agreement-event: 055142eb905e642bf809c01957d9f833d33052cf9d342a3cece9655d5822b65a -->
<!-- agreement-event: 077e57cbd34b297052225a9073ab39f1ee3f45d5a3191f7d428f1b01cc9e63b2 -->
<!-- agreement-event: 089df7f31a1b5663eb89b3ea552ba18b2391543f6ffc00e248211bd880dc7743 -->
<!-- agreement-event: 0a5d903fadca0825bb17a04dbf527dfb0862afa773060680a453acf7e35c4f5e -->
<!-- agreement-event: 0a8200ca8a4eb541be822edc92fbbdb216331158928cb2347ffb6d58f110bb71 -->
<!-- agreement-event: 0ca08cf47020d60d1482429d92d939fab5cedd19f94829e7ee0305088c1533c6 -->
<!-- agreement-event: 0e5685dc4bd645df81e97946f59f27db33341f7ffd9dae80ef7a76b5b895b22b -->
<!-- agreement-event: 0ebe574e283b6498eee6f03db4a5f654c8e01743f50fba05baca9a4c7419239d -->
<!-- agreement-event: 0eefb7a1511e1d69f3e302ac07ccb4bdb46699b2cc36db726f2d03b9ccb66579 -->
<!-- agreement-event: 0f9c9289562fb7ffd851fa3bdc61ac2b5edb4e238bc4e16a8d7010196498e6b6 -->
<!-- agreement-event: 106a5e129303474afdd08d775c0fa4cd4e3af27631b14ab1bae1c57bb6246725 -->
<!-- agreement-event: 11dc6b9b1c83306bf0b89cf8d2a8b18626af5ae61f6991827533680e5f0861f7 -->
<!-- agreement-event: 1222f2fa3211be34fadd02efad14b632dbba7106b977d0cd242422fe52ae8d01 -->
<!-- agreement-event: 1297b5e82ec8bab392d3627d00ba04e38d2225d887f028b62138113b9d9363a4 -->
<!-- agreement-event: 12e9842c759523fd628a1c280f2b2806b36042d12a169065ae545d6aa18dd0d6 -->
<!-- agreement-event: 13b2565b918deff41de84afce5c1c2adc73c35885052f178832181aa695b0c82 -->
<!-- agreement-event: 16df1466372ac5a36cc41b804a3c8ec4bb7040a195dc1a225f5dd7f68a74c80d -->
<!-- agreement-event: 1717f16f3b106dac0ad2897d3092809c48c13757ec4eb194f58ef5edae322035 -->
<!-- agreement-event: 185db8bcf3e8042d5e9065d6b34e326c87d52e9b38ecd670f7632abb4808051f -->
<!-- agreement-event: 18e47e3063372941b3fad57c159e4caf5e878360cc2ef9fb7ebf60fb1faa9a64 -->
<!-- agreement-event: 1a6772397852676c9307c39c66729ec9ba241488b5b0aea9d79c2a34115994a3 -->
<!-- agreement-event: 1cd0ef8de4079fcf93e4cc108fd7087efd3346efd6d0bd86c78badfbd13647f0 -->
<!-- agreement-event: 1d5e659aa94ee51db2364a94dfe4d73b496a50ba2ce0d8822f0d4883d0b71359 -->
<!-- agreement-event: 1de50b561320d12ff4d4d845804c451abe14e8ed5595bc9b28ca8eb900334eb6 -->
<!-- agreement-event: 1ff77b1a95b59477b7eaa329ddea9c0c3e0ea1a66bdf9b257de70170931f913b -->
<!-- agreement-event: 2089762a8a590bb5a6eef7eae422e6c623b1a346564a9217eb61e49cbed0c1db -->
<!-- agreement-event: 259a4de55c38703f9733ca2169dbefbc290d740b383ead88275c1538768d14a3 -->
<!-- agreement-event: 25ad6e1c0c30a053b703a4fc652978e3584adbb1a2cfeace119223f963a680f6 -->
<!-- agreement-event: 25bc8df27e15d7174801b5776c04792faf33d82f584101ef869dbc10aa488115 -->
<!-- agreement-event: 267331dc196055979ea0661c9d2b83ce0613790269cf5f4cd61627f642c2cdce -->
<!-- agreement-event: 26d47e937420f38472767b159ece11367005cea66b49fa4c75b145e5ae7887bc -->
<!-- agreement-event: 2c63670a9642035999c4d41be702f642c2c41affe74208b755cb511136bade6c -->
<!-- agreement-event: 301e8efba1a4928df432149c0c6e1b9fb6cc6a6d6ecb6a6cc54af9fe52de7e35 -->
<!-- agreement-event: 31e95bc725a8a2d8fc7aad8f03575e0ae518af65dee2a08d05c3767886a1fe2c -->
<!-- agreement-event: 34304187c3141c202953b1b1b985aacc510ef497330f5faca630cf58c0efa800 -->
<!-- agreement-event: 34925a40f2c184ba85dd03f57fb4142db378f3963e547d75dd2f1c15699275a6 -->
<!-- agreement-event: 3b8a154474f5072cbd2f8ae228d1aac5a14078da1fc3c561f8941cb22f523004 -->
<!-- agreement-event: 3c7244ec6cc7a58a7285fc4d37f41743d51babd97300d05f3864cd90006fc373 -->
<!-- agreement-event: 3c99685465c3de46c07b83a3838718447acea782b186455305f71b9e360665a1 -->
<!-- agreement-event: 3da3ac86e4596232cfd24e578ad2ff71cb0fc790b7e4a55990a7db9938e15dae -->
<!-- agreement-event: 3e3c0a60fbef1c5fe0ce408ca438e41b6cd9acc7efd1902e3a1bc0ed305760fe -->
<!-- agreement-event: 3e48eed5b91ee05adcdb447ba6bb0846bba24bfb739b719a072951d7b1d16692 -->
<!-- agreement-event: 3f54a0aca459c1b453c712465312b6eed605b4f1a53a80753e7011d3dc76ce9a -->
<!-- agreement-event: 40089b9f5848b8d4226c9d599de0cc59d9597a270781fb0d94aa6278df98ed1e -->
<!-- agreement-event: 4091efd9576dfdc9d004b262caa41926da0d63ba7882e04f8086cfbae45ca5ab -->
<!-- agreement-event: 44d099e1532a147ef2d0cc472e02ffdb197c17acbc8a5c621679434c6bd455c3 -->
<!-- agreement-event: 468626acf3927549422eedfc9310768c255ce2c390acb46417293603482739b6 -->
<!-- agreement-event: 485db34cabcb5329a8c3c34d1e20fdb3ff77ac71c84bc2177fd7f82793117034 -->
<!-- agreement-event: 49d888daa3d9beb188db1a798067352d0313e004fa56a8852351c20160ce189d -->
<!-- agreement-event: 4b8233997d345408134018712e5e1d25841209ec7ea307379016c8db842a27fb -->
<!-- agreement-event: 4c6aac5dae0a11ccecd3614242385f258368125a3ca2c3fb98d35c26785a72c0 -->
<!-- agreement-event: 4e312d982d6452b115cd567cacc0f5aeb58b216bcbbed8103a7227d331251cd7 -->
<!-- agreement-event: 4f5d0b7c66204550b914424e9b2b08561c8d5283d84e02ca91b87d414a11107d -->
<!-- agreement-event: 5134bf8af3d464d4bc072b1f6e629de41b5d32a0ae4d7e16d47577a9586ab0e8 -->
<!-- agreement-event: 52da4d16b935d262964e77b00cb96c1e4c5c6b1c4321ac3f6a40baa3fe2d1c23 -->
<!-- agreement-event: 536145c5b069194d8eb8410c074deef31072ce33f5933ac05a1e23683c51d53e -->
<!-- agreement-event: 553fab6fa494a343f63b0568aaf4b7ddd2936b544f5cddc6c9e777ef6a6d4f5e -->
<!-- agreement-event: 57c47a5c3e267ecf433d92f7c3b5cebe926a04a2aba3fee5b500fbff836eac1c -->
<!-- agreement-event: 5d268e5d06da2694e9dc17e9f5ed9167f63b6b2e4efe7574bb358b3ab7ba7fa0 -->
<!-- agreement-event: 5f3710d4789e32b3687e0a385636e42cd0c4d9bf0114922b1ac174562f7d8f57 -->
<!-- agreement-event: 611fed543fb3648ce4b5e46b7dc5d7033d522bde2e8b9f150acd2210c551c6a3 -->
<!-- agreement-event: 626beeb870f9de581847bc9bd964583dc2ee1f32eef1464a88f559b1089f8ba9 -->
<!-- agreement-event: 63af3c6053d9175a0b796c408a047f62581ae2bb06abbc49e3ee7a896aab3304 -->
<!-- agreement-event: 63e3bd7bca67a96e5a6bfd9e14ef45344cc672f11c9554d586218621dcba75fb -->
<!-- agreement-event: 6754cab5bb200087dc04255bef823e1cf8605e4ee9f865088b8953e70f22ca71 -->
<!-- agreement-event: 67cd542c8d8ba41b669953a129955bed61fe27d9ae8034de3bf09a697115e78f -->
<!-- agreement-event: 6995115ae00580bd8e73a73a3e1b9468463c41260f0ff54e160274a583cba7ef -->
<!-- agreement-event: 6b30efbfa82fb905e19ad667d184bf18a09402d944694d049cea14ca0d25d58f -->
<!-- agreement-event: 6ecdfc0026689b9bdc4ab7c1f8f73ceeb83f0c63302f60fe17ee6b141219de19 -->
<!-- agreement-event: 6fcd9535be77daca76c5d4518429f33601cb728e881d3fbb21d37387b5b49515 -->
<!-- agreement-event: 70347a3849eb3a535de91ab976b603ea10bbe414949df963f16f705f4763e977 -->
<!-- agreement-event: 7225f273854451940585377f5b7114513771353949cf132cf189c743c94622cf -->
<!-- agreement-event: 73222c7c8230d0d3568c88db1065561a3d166cfe9bb6dcb73ba2df4328993faf -->
<!-- agreement-event: 765112518cc0f4f3f901f02c2a8e89e69e589be2e7b6ad2caea8c39e575d8da9 -->
<!-- agreement-event: 7cef4d5fbaea1a3c18c4e78d2d90c21efd229bee3c00234dfcdc637e8ea7955c -->
<!-- agreement-event: 7eda320a30550804d65dac981cb907add12546295aa66e5148489980ec903747 -->
<!-- agreement-event: 7f19b014addae3ce6bf5c06cb9ba4131c7faf45331d6162188946ffcf8a21786 -->
<!-- agreement-event: 8305be9c851ca81a6928c69420427bd2fe2ad4a2104cc0566d7a62cea240cb20 -->
<!-- agreement-event: 86a6effdad4d94ad408e69f28ca9a5b91dadd7223baab9002e73f8199ee8766a -->
<!-- agreement-event: 877c638dd08538b13ebb5771856b18d49cae3f828a4d7cbc5ae7e1e3b92f5681 -->
<!-- agreement-event: 887e65276c4eb4269f753d6fc5063a075b130ca4e6aee810bf830a8a84503fe1 -->
<!-- agreement-event: 897f9e817f413bb385b260e7df46627e2da210bc27c6063e81e46e5f085f3ce6 -->
<!-- agreement-event: 8bbc8f34a86e4c05a7c83229cf802c45ae303e758abdb17598b7a52612accacc -->
<!-- agreement-event: 8c76ddb9683a1dc8f541c327c5b7e79c21e4b7fac4b8da2adce1fbc1be0ae26a -->
<!-- agreement-event: 8cf2bc4f161564159358f84611b203b288f805fdf18dc5b0a28fc0ec62df0bf2 -->
<!-- agreement-event: 8d04d72d6ba1c6567138030a2159c9a05fc9335d52d04f83ccfcbfda874dce95 -->
<!-- agreement-event: 8da991a7df0f9d0245cb22002282794da6f6709b8f7a7ec0ee81f14f0d900fb0 -->
<!-- agreement-event: 8e4ee2137d9c1c646a35214603e0edc7b6380629204b71081af8de98590a9461 -->
<!-- agreement-event: 8ed97adf55759d273cb91ecd6d57e2da6759aa375a965dafd2818284206e55fb -->
<!-- agreement-event: 8f22dd572e3056c5649fc93f40343e0ff5b58188b3ad519078310f30e0dd582f -->
<!-- agreement-event: 90c53112865eb1fe065ee566f5b5ca6e2bc21bcba2ad60b6f1b7b9c7b1f048b0 -->
<!-- agreement-event: 91a3c6ca798c7606e832178f426e09c60f1be8d5dcf321ec846296e0cfd6186f -->
<!-- agreement-event: 93d75f72d991de59b4140ed57d7fad35159b9f11cd7d6f44fc1ed860fdb1b28b -->
<!-- agreement-event: 9418e55e0ea6e7d5d3a8077d57a4f5b2d4ae44403e0619b8336d40e516a63bdc -->
<!-- agreement-event: 971efb854bd4bfd8929bd228fcaea645fb016651853ccfc6612acbdc03260c9a -->
<!-- agreement-event: 978a0e064928d41baf8dc7ec60c761598420467c3c36fb67721cf44f873c2c93 -->
<!-- agreement-event: 981b1559238b271d0147a9999487983a893adbab9f111011bdeb44a7650cf9af -->
<!-- agreement-event: 993a45e11bb930072310708b57037392e20ce6f0b92879738e96dbc675546ac2 -->
<!-- agreement-event: 9ae7fe9b0fd40df8ecf0d52faa57852548282fe315eb29741c112008069a01c8 -->
<!-- agreement-event: 9c4627e58a431d7ec4e575147027546f97ef6e0487ebc6c7efd1621134b1b983 -->
<!-- agreement-event: 9cd10f5648bb63c25d3a5eb5dd7032dbb38bcca49231f44ade0542bebb8c08e4 -->
<!-- agreement-event: a01bb893a2dbc9798f681c3e6366f20253446ca2b175ae435435900b1bdebaf3 -->
<!-- agreement-event: a03b175f5e114b07a1b59c7f4b3bc05928080087e214d1c256c4ab6a2feca50c -->
<!-- agreement-event: ab2dd548ed3f15189dfb3bb7530fb075c2fc4eb67c194d69bc0467f99c2ce0d0 -->
<!-- agreement-event: adad24e32983350a21c86e2aec96eb7edccdf03317d6bee50c35b65514691d08 -->
<!-- agreement-event: aee64e09052ef9eec3ee81993cbaaf734bf4972c491d9152de2760310a6dad6b -->
<!-- agreement-event: af04af65534ed38c2d7199e08439e0df1b83486c9c5862294f31c2f0b8218945 -->
<!-- agreement-event: afa6e29fb864439719ac473438f5f9c2d6c7cebbbbeb5a7a54f5da12c231efc5 -->
<!-- agreement-event: b68cf5197358316da24fb885e96bcd9d12327bbefd4d4f2e5d38c9af33a63c1e -->
<!-- agreement-event: b7579bd7e7732746861e95b74df0182f09c5006545e09298645b5f14af5f54b3 -->
<!-- agreement-event: b91be3fe11a50ffcfc6b80e62f1b5bf88678cce4432f850551691f58600a4a78 -->
<!-- agreement-event: b933d56492e9297356ad5390e5f759767870687996f983b3065dc53ed1b93fc3 -->
<!-- agreement-event: bf6e079dbc700f389b38a2138883dedf35f54313f4b9584373de4a9f9d41afca -->
<!-- agreement-event: c35bb0feb2df8d76e8cc73d7b86b953a003a7ef68304e20e5987471488b8059d -->
<!-- agreement-event: c36146b92fe17d4bf56786b073dfdc8d4c3b2e35967269e94e69e13302a87665 -->
<!-- agreement-event: c36aa2e0ea9c888d863264b997c1c36329dd067455e58507f48debdc83df79ce -->
<!-- agreement-event: c9e687a4d1f5054b7ab58c41411909f8db444353b58fdbbbf9a0eeedd5e44054 -->
<!-- agreement-event: ca9db0f38c597c8bbaed2e240da267fe418fb4b71c99d12d2713b746920e893d -->
<!-- agreement-event: caaf508531573b68f3e985dc0a31ab1a0f6b16c63951b14efef87e461fae89a3 -->
<!-- agreement-event: cafe1a76042ad4ed39cfa5bd9bbffae25b9c5bcffac62e73d5a3f4d3d2e978ba -->
<!-- agreement-event: cb014648471cc50fdfb5e307c1f27fb07f71b523790647ea458ec4031a317b26 -->
<!-- agreement-event: cce9f07afa4024fd9c3a0e4ec23857599fe143a705226ece1efd0afe9823afd6 -->
<!-- agreement-event: cd9032a3333bd142065f852030074471305383a4d50b2e5b09fb95ed746ed5d0 -->
<!-- agreement-event: cef873c86b932a140dd78556ff2fe3f4d7bd06ab645cf7ddb737e74a74132fb5 -->
<!-- agreement-event: d13ef82afcda2f6b3a3d5646f39c318a2462c96abee179b2faac8089d937a8d0 -->
<!-- agreement-event: d14ef376fabca73e7671690d34ff2b5f6d34da588f7fe9ca42da45be459cd582 -->
<!-- agreement-event: d193db547218c1819d884858d150a70c9756d1ac251bdf21d68eac54540f824f -->
<!-- agreement-event: d1cad598f97f9707c50daad3d593aab5b4684e00ae0945f23f37089035b1426d -->
<!-- agreement-event: d49e3d5885da103d499bcbc53326cdc9091b79596aedf1da8dd7e4e10b5f2e0f -->
<!-- agreement-event: d63387e85b346e204d3fed5bbdff55a050f4764ea09ff9dc20fc6086ab7ef132 -->
<!-- agreement-event: d8641f3942680b59464e1eef900251bae566c4209ac27b7136cc18f416d59ec5 -->
<!-- agreement-event: d8afb5041774633df95376b29b95b06956b5f8a4c82c29e28017745128d5f902 -->
<!-- agreement-event: d95ddf21f79d66d6fbed3c9f76a18154d65fbb34c2fee5e9d02566f7a720340c -->
<!-- agreement-event: da2d60886721722b473885d638a185ed212345becb3d5b8994926a7df4c7f0bf -->
<!-- agreement-event: dbc829a270c1bbe931349422da82fc8c2ba5a68dc2c970bb01d1623cab0c1e67 -->
<!-- agreement-event: de72b22891181fb7c4e7c7bcf25d05fe5f2d13747f1ef222921db8a624dd2a7c -->
<!-- agreement-event: e10f14f7269f41bf344a6294a3c1ca198f87397c6af2a2212bab1a8f24e03ddc -->
<!-- agreement-event: e1bd82932a1a3c9242378ed31cbd992a62eb487691e7f9e8e819046c6dd7e3c9 -->
<!-- agreement-event: e5d9f43ecf990227dba1169f6181df6521480284f421950c60f96e7138e2615f -->
<!-- agreement-event: e650762d0cd600aa60f09e7a9e7ee9d5bbe1af7b6c6db5b019e8399f4a0f9ab1 -->
<!-- agreement-event: e67bbecc34777f1649665653690b7d38a01ba3b9825a7397da31098e1d1534d9 -->
<!-- agreement-event: e78847f3d93762f59780637b6b21a96f74c04e85536e0daea9273b21cc5b2c0f -->
<!-- agreement-event: e79578e836c1e9ad5aa5e317e32919aaf8de8946b5e39866feea6eb506ec9087 -->
<!-- agreement-event: e80fafa988cd0d3c36fc35479dcd70fb613b0ed060d98bb61a8fcab4975de9b0 -->
<!-- agreement-event: e813ac37d9f682d8d36923a741b492a79dadff88241f87679041eb7cd87cbfc5 -->
<!-- agreement-event: e873aa0b73f8da8e073ef96b02eceb494efa1d4003a147271608d352d8db1bcd -->
<!-- agreement-event: e9c9646928d72d54aec24bba738164993618a37e574003106453942320f19fa2 -->
<!-- agreement-event: ecfd87c9aacd93cd5e8a3e8c5d82228680d45aa64d34810a1e9271d2cbad074c -->
<!-- agreement-event: f11805eadf47db1e3ceb6e444a7aa32a79e21a07b1da226fcc81c1f7d06cc6a1 -->
<!-- agreement-event: f2f9621d994fad883f28fa0b2c4970b61d8fb48442e3608f84f18fbbb4dc87cb -->
<!-- agreement-event: f3189cb61ec3bbb1d9ca2192011910055c66b20d959e6e7dd28cbb585aad2918 -->
<!-- agreement-event: f35f4c8927d727655d6f8a1541a222798715eee61b68a39f908b8d4e713b5926 -->
<!-- agreement-event: f435f717ea1fc367ab700101ac45d9183bb4fa0ab76b6776487014e4fb3eb3dd -->
<!-- agreement-event: f5269e8d8f2003ae14751e3529fd17715a6f04ab58a507ee02b31d5dc3f9db72 -->
<!-- agreement-event: f5a8c1d6b79e87c7020924b7307be4b69d2abd12ce77cfc2828a421a788435a4 -->
<!-- agreement-event: f99742668c3abc013bf314e59757f2f6093f7405b59e01350ab7692edf5b3c9f -->
<!-- agreement-event: fcc0d95f36594676429054b9e27060cb073b8abf1de0ba10ab41dc255b9c63c4 -->
<!-- agreement-event: fef4709d994e391299b7752805b3fd2917a0e93cfe435af902a8cd26ff63842d -->
<!-- agreement-event: ff17f4981d27b217531f4a5fa5c7b49cc718a6764e8856ede19302e559a56b6c -->
<!-- agreement-event: ff45b094a7dc7da14d3ac0d385e23fb1fbed8a6b74d8d7f719a297d5460590ef -->
<!-- agreement-event: ff4e2da55fafff1e10b68852b66d9418bbc641cfec5389e6f33f912d0ed4379f -->
