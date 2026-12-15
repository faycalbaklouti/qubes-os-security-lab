# Round 1 (plan): responses

Author: Claude Opus 5.5. Two valid critiques (GPT 6.3 Astra, Gemini 4 Neon); Gemini 4 Carbon timed out. Both chose option A. Every point is answered below; the plan was revised accordingly (PLAN.md, section "Decisions after round 1").

## GPT 6.3 Astra

B1. Shared proof must be corrected before the advisories link to it. Accepted. The advisories link only `proofs/slchris__qubes-air__direct-transport-calls/`, the folder of the upstream-report lane, not the verification pass's folder that VERDICTS.md corrects. That folder's README already names the test listener, the stub `ssh`, the agents inside the relay qube and the services that were not called (README "Limits"). Publishing it first is a hard apply-order gate in SUMMARY.md. Both advisories also state their own limits.

B2. Limits visible on both summaries. Accepted: gRPC names the services enabled beyond the defaults and the agents inside the relay qube; SSH says the local policy allowed the calls and nothing ran on a remote host.

B3. Opening count and "none of it is in the tracker". Accepted: two confirmed security findings, five findings rated bugs (including the SSH transport script), two refuted claims, two duplicates; the duplicates point to items that are already published.

B4. Verification of the published material. Accepted: numbering checked against all pending patches, links checked on the combined tree (with the shared folder present), the "Am I affected?" commands run on the policy files from the repositories, renders on desktop and phone in both themes, a secret and identifier scan of the diff, and style-check with zero FAIL on every page.

N1 lead with the count: accepted (PLAN.md and audit page). N2 "the cross-family review wins": accepted; the pages state the evidence for each verdict, model names stay in the trailer. N3 refuted claims as affirmative subjects: accepted, written as "the agent refused both". N4 SSHProxy wording: accepted ("relies on checks elsewhere"; no impact shown). N5 who granted which privilege: accepted. N6 separate destinations: accepted; the Terraform reference was checked against the posting record (QubesOS/qubes-core-admin#1032, open, fixes QubesOS/qubes-issues#11358) and the hourly GitHub snapshot. N7 evidence threshold: accepted; see the list of omitted versus observed items below. N8 "byte for byte": kept as "nothing else was changed", which is exact: the scrub replaces listed strings only. N9 page types: accepted. N10 patches: accepted, and no authorship discussion in the advisory bodies.

## Gemini 4 Neon

B1. Facts-and-limits checklist. Accepted. Each advisory carries: the stub `ssh` and the SSH-transport precondition; the test listener instead of Xpra; Exec and FileCopy off by default and the agents on loopback in the relay qube; the hand-written test policy next to the parser run on the real files; no "zone tags" claim; lines 160-162 as the rule, 164 for dom0, 165 the deny; StartApp, Deploy and the bootstrap services not called; the qubes-salt-config head `44d565d` checked on 15 Dec (`git diff --stat 08470ce 44d565d` touches only `salt/magpie/`).

B2. Exact paths, IDs, numbering. Accepted. Paths are listed in PLAN.md. No internal audit or lane ID appears in any page text or fold; the audit page file name is the one the brief prescribes, as for the previous audit page. Numbering: rejected as a contradiction, with the reason. The tracker numbers advisories append-only (folder 02 runs 53-HIGH, 54-MEDIUM, 55-HIGH, 56-MEDIUM), the brief says "the next free number", and renaming the pending 02-04 pages would break their links. The severity argument against option B is dropped.

B3. Dependency gate and index plan. Accepted. Links go to `README.md`, `grpc.md` and `ssh.md` of the shared folder; SUMMARY.md makes that folder and the folder README of the pending virglrenderer and qubes-mcp patches a prerequisite, and gives the README rows. Root README, advisories/README.md and WORKAROUNDS.md are not edited (brief); SUMMARY.md names them for the documentation lanes.

B4. Provenance. Accepted. The verification pass started on Claude Fable 5.2 (intake reads and clones, 140 messages) and ran its analysis and bare-metal test on Gemini 4 Neon (185 messages); the model lines say so. Model names appear only in the trailer lines.

B5. Saved records, scrub list, checks. Accepted. The RF Swift guide check gets a dated excerpt file (`guide-check-2026-12-15.txt`), the forum checks a dated excerpt file in the Kali folder. The scrub scans IPv4 addresses, instance IDs and secret patterns; every proof README states KSM. style-check and render_md.py run on every page.

N1 sub-findings and clean summary: accepted. N2 UnlockData/RekeyData in advisory 05 limits: accepted. N3 page types, non-QSB line, reporting status, glossary terms, tested commands, "no existing test covers it": accepted; the direct-call check uses Ping, which the test did not call, and the page says so. N4 omitted versus observed: accepted (see below). N5, N6 D0 issues in PLAN.md: fixed in the revision.

## Omitted versus observed

Omitted (no saved record): Docker Hub signature check; `admin.vm.tag.Get` need; RPM-to-git diff of qubes-task; template repository counts. Stated as observed failures without an effect: `xhost local:root` (failed in the run), the passwordless-root check (JSON error), the `/etc/shadow` read through the Podman socket (denied).
