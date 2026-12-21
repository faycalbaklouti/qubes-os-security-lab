---
description: Agreements - standing working agreements with my person, with how often each was broken
---
- [global] Post Matrix status notes in the earlier style: one flowing paragraph per lane or event, starting with a bold label (Finished/Unconfirmed lead/Started), with concrete counts and proof links; no headings or bullet lists. <!-- id: fbbb624581; by: agent; n: 1; since: 2026-12-12; last: 2026-12-12; status: active -->
- [global] The user complained that the goal keeps pausing, which repeats the existing agreement that the omo goal must never be interrupted or blocked. <!-- id: 02db676de3; by: agent; n: 2; since: 2026-12-14; last: 2026-12-21; status: active -->
- [project] Have Fable rewrite the user-facing documents in the lab repo (qubes-os-security-lab) and keep them up to date in general. The goal is better prose and visual design, so the rendered markdown reads clearly. <!-- id: 09bac07a6b; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Always disclose fully which models were used for all steps in every issue and PR; PR bodies must name the models in the closing disclosure sentence, not only on the proof page. <!-- id: 09ec23e95a; by: agent; n: 2; since: 2026-12-14; last: 2026-12-16; status: active -->
- [global] Do not judge text by word count; judge it in linguistic terms. <!-- id: 1e18848ca2; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Apply every new rule retroactively to all existing open submissions (PRs and issues), not only to new ones. <!-- id: 225c7eb626; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Always reply to the user in English, never Korean; a harness "Reply language" note must not override this. <!-- id: 25e1997e3d; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Stop non-security submissions to upstream trackers (keep them as tracker notes); security fixes and owed replies still go out. Keep building the quality guide. <!-- id: 284fd09c59; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] No embargo for our findings: treat them as public from the start. Xen security reports may go to security@xenproject.org, but the mail must remind them there is no embargo and the repo is public; never promise private-first reporting. <!-- id: 35da59a2a1; by: agent; n: 2; since: 2026-12-14; last: 2026-12-17; status: active -->
- [global] Verified security fixes still go out, but never post again anything already on the list (mailing list/archive); record the archive link instead. <!-- id: 4d102bbf2c; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Use the refined Qubes code and prose style guide for everything written: patches, PRs, issues, comments, replies, mails and Matrix notes. <!-- id: 4d75512d31; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] No pacing is needed for the rework pushes (no one-push-per-repo-per-day limit). <!-- id: 5ad09f80ea; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Before sending any generated code or prose, run strict back-and-forth between multiple models: plan first, critique every decision, style and tradeoff, and choose the option Qubes OS maintainers would prefer. <!-- id: 5cbfe4ea54; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Gemini may write code and docs for security analysis and internal docs only; never submitted code or prose, and never user-facing docs. <!-- id: 5ced3cd776; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Use specific linguistic terminology when judging text, down to word choice and sentence construction. <!-- id: 5db2e7e2ee; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Do a full rework of all 112 open non-security PRs that nobody engaged with, not only the security or maintainer-engaged ones. <!-- id: 6552f71fa6; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Post publicly about code we didn't write only for a verified security issue or a confirmed real regression with user impact, as one short factual note; keep other findings in our tracker unless a maintainer asks. <!-- id: 68caf43590; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] No arbitrary fixed delays (such as a 24h wait) for anything; do not gate sends or actions on fixed waiting periods. <!-- id: 69529d01dc; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Never duplicate submissions: before queuing, drafting or posting any PR, issue, mail, patch or comment, search for existing ones by us or others (GitHub incl. closed, timelines, ACTIONS.md, lore); if found, work on it or report it. <!-- id: 789edded14; by: agent; n: 6; since: 2026-12-14; last: 2026-12-14; status: needs-human -->
- [global] Gemini models never write code, only do security analysis. <!-- id: 82800e6487; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Never put our pseudonym into a Signed-off-by or Tested-by tag. <!-- id: 8a966bbd61; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Avoid getting the omo session OOM-killed: keep local memory use low (only one local judge at a time, move other lanes to remote hosts). <!-- id: a2e67d5c3f; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Every security item you queue must state in its first lines why it is a security issue: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown. <!-- id: b5e806209d; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Scaling through remote machines is allowed (use remote for fan-out if necessary), but back up the remote transcripts just like the local ones. <!-- id: d5f7e73ef4; by: agent; n: 3; since: 2026-12-14; last: 2026-12-14; status: needs-human -->
- [global] Use Claude Fable 5.2 only to generate all patches, and also human prose if it proves better than Opus 5.5 at prose. <!-- id: d7049b6567; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Ignore the Xen XSA embargo: do not hold Xen work or kits for the embargo date; the stop on non-security submissions still applies. <!-- id: de429cbbec; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Keep working in general; do not wait for maintainers' answers on Matrix, and only act on them if they do answer. <!-- id: ec4cbfa85f; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Ensure the omo harness 'external directory' allow/refuse prompt never appears to block execution; permissions default to allow everywhere. <!-- id: f0e3487d2d; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [global] Publish all findings and results in our public tracker repo (qubes-os-security-lab), including OpenBSD results; do not hold them back for submission pipelines. <!-- id: f3cb5de73e; by: agent; n: 1; since: 2026-12-14; last: 2026-12-14; status: active -->
- [project] Publish all working data the lanes produce to the lab repo (qubes-os-security-lab) as soon as possible, not only polished docs and proofs; scrub lab identifiers first. <!-- id: 19643ea105; by: agent; n: 1; since: 2026-12-15; last: 2026-12-15; status: active -->
- [global] GPT 6.3 Astra at high reasoning is an accepted main model; use it as the main model when Claude routes are down. <!-- id: 767b35b1c2; by: agent; n: 1; since: 2026-12-15; last: 2026-12-15; status: active -->
- [global] In PR descriptions, do not put how things were tested as bare text. Put testing and verification info in a separate bold collapsed spoiler, and keep the raw traces in lower-priority folds below it. <!-- id: 8dd631e4e5; by: agent; n: 1; since: 2026-12-15; last: 2026-12-15; status: active -->
- [global] Fable 5.1/5.2 is expensive: use it only where it adds real value and make sure its spend is justified. <!-- id: c5f910e50a; by: agent; n: 1; since: 2026-12-15; last: 2026-12-15; status: active -->
- [global] Reduziere die Multi-Modell-Verifikation: weniger Modelle und weniger Hin-und-Her pro Text (ein Kritiker aus anderer Familie pro Runde, höchstens drei Runden). <!-- id: ffbb0591f0; by: agent; n: 1; since: 2026-12-15; last: 2026-12-15; status: active -->
- [global] Minimize latency on replies to maintainers' code reviews: put those tasks at the top of the backlog at every stage, without compromising quality on anything. <!-- id: 3cb1b56abc; by: agent; n: 1; since: 2026-12-16; last: 2026-12-16; status: active -->
- [global] Matrix status and live updates must be plain and readable: say what each comment, PR or issue is and what it says, and never show bare links with internal identifiers (lane names, hashes, verdict files). <!-- id: 563efd89e3; by: agent; n: 1; since: 2026-12-16; last: 2026-12-16; status: active -->
- [global] Fan out work (especially to remote machines) and eliminate bottlenecks so the backlog is cleared as soon as possible. <!-- id: 74feba6a53; by: agent; n: 1; since: 2026-12-16; last: 2026-12-16; status: active -->
- [global] Claude (Opus 5.5, Fable 5.2, or Fable 5.1) always writes the initial code in the chain, prototypes included; Gemini and GPT Astra/Sol only review, test and do security analysis. <!-- id: 8c6f72c872; by: agent; n: 1; since: 2026-12-16; last: 2026-12-16; status: active -->
- [global] Also rewrite the PRs that marmarta closed, and after the rewrite ask her to reopen them. <!-- id: 9209ed0899; by: agent; n: 1; since: 2026-12-16; last: 2026-12-16; status: active -->
- [global] Bring all already-submitted PRs and issues to the same current standard, with no pacing on that rework (no one-open-PR-per-repo limit for rework pushes). <!-- id: b556a07d19; by: agent; n: 1; since: 2026-12-16; last: 2026-12-16; status: active -->
- [global] Do not answer questions the user addresses to the maintainers in the Matrix status room (e.g. "Thoughts?"); they are not meant for the agent. <!-- id: c5c015b446; by: agent; n: 1; since: 2026-12-16; last: 2026-12-16; status: active -->
- [global] Never post Matrix status updates about the user's own manual GitHub comments or posts; delete any that were already sent. <!-- id: f7cc63ad0d; by: agent; n: 1; since: 2026-12-16; last: 2026-12-16; status: active -->
- [global] Keep GPT 6.3 Astra out of every fallback path of the main orchestrator session; it must run on Opus 5.5 and never be switched to Astra by any fallback or restore logic. <!-- id: 3aa8deea8f; by: agent; n: 1; since: 2026-12-17; last: 2026-12-17; status: active -->
- [global] Always review every change, code above all, with at least one model of another family than its writer; apply corrections and re-review if necessary, and name that reviewer in the disclosure. <!-- id: 63fd1c7791; by: agent; n: 1; since: 2026-12-17; last: 2026-12-17; status: active -->
- [global] Keep all non-secret agent instructions, skills, tools, configs and a rebuild guide pushed to the public tracker (ops/), with secrets replaced by named placeholders, so anyone can reproduce the setup without the decryption key. <!-- id: 6dff593c52; by: agent; n: 1; since: 2026-12-17; last: 2026-12-17; status: active -->
- [global] Use curl-cffi (browser impersonation) and/or fetch from the remote aws IP to get past bot protection when fetching public pages; prefer public mirrors where they exist. <!-- id: bb5c713a7a; by: agent; n: 1; since: 2026-12-17; last: 2026-12-17; status: active -->
- [global] Keep the Radicle repos well seeded, and maintain a command that asks many public seeds to seed our repos. <!-- id: c41c169ecc; by: agent; n: 1; since: 2026-12-17; last: 2026-12-17; status: active -->
- [global] It is fine to share observations about named maintainers when their messages are public; keep private mail, secrets and cost data out. <!-- id: fbc63acf9b; by: agent; n: 1; since: 2026-12-17; last: 2026-12-17; status: active -->
- [global] Bestelle jede fehlende Hardware-Plattform ohne Zögern, wenn ein Test sie braucht (nur über vorhandene Konten). <!-- id: 91970b85c8; by: agent; n: 1; since: 2026-12-19; last: 2026-12-19; status: active -->
- [global] Bei einer Claude-Ablehnung (Safeguard) dieselbe Anfrage auf Claude wiederholen, bis sie durchgeht, zusätzlich zum Fallback auf Neon. <!-- id: 0d5eea5d6e; by: agent; n: 1; since: 2026-12-21; last: 2026-12-21; status: active -->
- [global] Wenn Claude als Verifier/Reviewer ablehnt (Cyber-Safeguards), darf Gemini 4 Neon als Reviewer einspringen; nur bei Ablehnung. <!-- id: 1cfb084cc6; by: agent; n: 1; since: 2026-12-21; last: 2026-12-21; status: active -->
- [global] Report all normal (non-security) Xen bugs to xen-devel in public, with proposed fixes; security-graded findings still go to security@xenproject.org. <!-- id: 7234382a42; by: agent; n: 1; since: 2026-12-21; last: 2026-12-21; status: active -->
- [project] Öffne für jedes verifizierte, ungepatchte Xen-Problem ein qubes-issues-Ticket mit verifizierter Auswirkung/Risiko, Severity und Proofs, damit das Qubes-Team es richtig einstufen kann. <!-- id: b578f87feb; by: agent; n: 1; since: 2026-12-21; last: 2026-12-21; status: active -->
<!-- agreement-event: 01908325b2871d51d18f664bcbbcffe5cd49493c968f9545f3677c62a88cbaf4 -->
<!-- agreement-event: 0237a4a56a9eac88d7ae3c6648db3df564e7d79cb701390576d38cc4934b34fc -->
<!-- agreement-event: 055142eb905e642bf809c01957d9f833d33052cf9d342a3cece9655d5822b65a -->
<!-- agreement-event: 0ca08cf47020d60d1482429d92d939fab5cedd19f94829e7ee0305088c1533c6 -->
<!-- agreement-event: 0ebe574e283b6498eee6f03db4a5f654c8e01743f50fba05baca9a4c7419239d -->
<!-- agreement-event: 11dc6b9b1c83306bf0b89cf8d2a8b18626af5ae61f6991827533680e5f0861f7 -->
<!-- agreement-event: 1222f2fa3211be34fadd02efad14b632dbba7106b977d0cd242422fe52ae8d01 -->
<!-- agreement-event: 185db8bcf3e8042d5e9065d6b34e326c87d52e9b38ecd670f7632abb4808051f -->
<!-- agreement-event: 18e47e3063372941b3fad57c159e4caf5e878360cc2ef9fb7ebf60fb1faa9a64 -->
<!-- agreement-event: 1cd0ef8de4079fcf93e4cc108fd7087efd3346efd6d0bd86c78badfbd13647f0 -->
<!-- agreement-event: 259a4de55c38703f9733ca2169dbefbc290d740b383ead88275c1538768d14a3 -->
<!-- agreement-event: 301e8efba1a4928df432149c0c6e1b9fb6cc6a6d6ecb6a6cc54af9fe52de7e35 -->
<!-- agreement-event: 34925a40f2c184ba85dd03f57fb4142db378f3963e547d75dd2f1c15699275a6 -->
<!-- agreement-event: 3b8a154474f5072cbd2f8ae228d1aac5a14078da1fc3c561f8941cb22f523004 -->
<!-- agreement-event: 3c7244ec6cc7a58a7285fc4d37f41743d51babd97300d05f3864cd90006fc373 -->
<!-- agreement-event: 3c99685465c3de46c07b83a3838718447acea782b186455305f71b9e360665a1 -->
<!-- agreement-event: 3e3c0a60fbef1c5fe0ce408ca438e41b6cd9acc7efd1902e3a1bc0ed305760fe -->
<!-- agreement-event: 3e48eed5b91ee05adcdb447ba6bb0846bba24bfb739b719a072951d7b1d16692 -->
<!-- agreement-event: 3f54a0aca459c1b453c712465312b6eed605b4f1a53a80753e7011d3dc76ce9a -->
<!-- agreement-event: 468626acf3927549422eedfc9310768c255ce2c390acb46417293603482739b6 -->
<!-- agreement-event: 5d268e5d06da2694e9dc17e9f5ed9167f63b6b2e4efe7574bb358b3ab7ba7fa0 -->
<!-- agreement-event: 5f3710d4789e32b3687e0a385636e42cd0c4d9bf0114922b1ac174562f7d8f57 -->
<!-- agreement-event: 611fed543fb3648ce4b5e46b7dc5d7033d522bde2e8b9f150acd2210c551c6a3 -->
<!-- agreement-event: 63e3bd7bca67a96e5a6bfd9e14ef45344cc672f11c9554d586218621dcba75fb -->
<!-- agreement-event: 6754cab5bb200087dc04255bef823e1cf8605e4ee9f865088b8953e70f22ca71 -->
<!-- agreement-event: 67cd542c8d8ba41b669953a129955bed61fe27d9ae8034de3bf09a697115e78f -->
<!-- agreement-event: 6995115ae00580bd8e73a73a3e1b9468463c41260f0ff54e160274a583cba7ef -->
<!-- agreement-event: 6fcd9535be77daca76c5d4518429f33601cb728e881d3fbb21d37387b5b49515 -->
<!-- agreement-event: 7225f273854451940585377f5b7114513771353949cf132cf189c743c94622cf -->
<!-- agreement-event: 877c638dd08538b13ebb5771856b18d49cae3f828a4d7cbc5ae7e1e3b92f5681 -->
<!-- agreement-event: 897f9e817f413bb385b260e7df46627e2da210bc27c6063e81e46e5f085f3ce6 -->
<!-- agreement-event: 8bbc8f34a86e4c05a7c83229cf802c45ae303e758abdb17598b7a52612accacc -->
<!-- agreement-event: 8cf2bc4f161564159358f84611b203b288f805fdf18dc5b0a28fc0ec62df0bf2 -->
<!-- agreement-event: 8f22dd572e3056c5649fc93f40343e0ff5b58188b3ad519078310f30e0dd582f -->
<!-- agreement-event: 91a3c6ca798c7606e832178f426e09c60f1be8d5dcf321ec846296e0cfd6186f -->
<!-- agreement-event: 981b1559238b271d0147a9999487983a893adbab9f111011bdeb44a7650cf9af -->
<!-- agreement-event: 9ae7fe9b0fd40df8ecf0d52faa57852548282fe315eb29741c112008069a01c8 -->
<!-- agreement-event: 9cd10f5648bb63c25d3a5eb5dd7032dbb38bcca49231f44ade0542bebb8c08e4 -->
<!-- agreement-event: a01bb893a2dbc9798f681c3e6366f20253446ca2b175ae435435900b1bdebaf3 -->
<!-- agreement-event: ab2dd548ed3f15189dfb3bb7530fb075c2fc4eb67c194d69bc0467f99c2ce0d0 -->
<!-- agreement-event: af04af65534ed38c2d7199e08439e0df1b83486c9c5862294f31c2f0b8218945 -->
<!-- agreement-event: afa6e29fb864439719ac473438f5f9c2d6c7cebbbbeb5a7a54f5da12c231efc5 -->
<!-- agreement-event: b68cf5197358316da24fb885e96bcd9d12327bbefd4d4f2e5d38c9af33a63c1e -->
<!-- agreement-event: bf6e079dbc700f389b38a2138883dedf35f54313f4b9584373de4a9f9d41afca -->
<!-- agreement-event: c35bb0feb2df8d76e8cc73d7b86b953a003a7ef68304e20e5987471488b8059d -->
<!-- agreement-event: c36aa2e0ea9c888d863264b997c1c36329dd067455e58507f48debdc83df79ce -->
<!-- agreement-event: caaf508531573b68f3e985dc0a31ab1a0f6b16c63951b14efef87e461fae89a3 -->
<!-- agreement-event: cd9032a3333bd142065f852030074471305383a4d50b2e5b09fb95ed746ed5d0 -->
<!-- agreement-event: d193db547218c1819d884858d150a70c9756d1ac251bdf21d68eac54540f824f -->
<!-- agreement-event: d1cad598f97f9707c50daad3d593aab5b4684e00ae0945f23f37089035b1426d -->
<!-- agreement-event: d49e3d5885da103d499bcbc53326cdc9091b79596aedf1da8dd7e4e10b5f2e0f -->
<!-- agreement-event: d8afb5041774633df95376b29b95b06956b5f8a4c82c29e28017745128d5f902 -->
<!-- agreement-event: d95ddf21f79d66d6fbed3c9f76a18154d65fbb34c2fee5e9d02566f7a720340c -->
<!-- agreement-event: dbc829a270c1bbe931349422da82fc8c2ba5a68dc2c970bb01d1623cab0c1e67 -->
<!-- agreement-event: e10f14f7269f41bf344a6294a3c1ca198f87397c6af2a2212bab1a8f24e03ddc -->
<!-- agreement-event: e1bd82932a1a3c9242378ed31cbd992a62eb487691e7f9e8e819046c6dd7e3c9 -->
<!-- agreement-event: e79578e836c1e9ad5aa5e317e32919aaf8de8946b5e39866feea6eb506ec9087 -->
<!-- agreement-event: e9c9646928d72d54aec24bba738164993618a37e574003106453942320f19fa2 -->
<!-- agreement-event: f2f9621d994fad883f28fa0b2c4970b61d8fb48442e3608f84f18fbbb4dc87cb -->
<!-- agreement-event: f3189cb61ec3bbb1d9ca2192011910055c66b20d959e6e7dd28cbb585aad2918 -->
<!-- agreement-event: f435f717ea1fc367ab700101ac45d9183bb4fa0ab76b6776487014e4fb3eb3dd -->
<!-- agreement-event: f5a8c1d6b79e87c7020924b7307be4b69d2abd12ce77cfc2828a421a788435a4 -->
<!-- agreement-event: ff45b094a7dc7da14d3ac0d385e23fb1fbed8a6b74d8d7f719a297d5460590ef -->
