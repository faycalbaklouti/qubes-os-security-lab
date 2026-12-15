# EXP-U63 summary: independent live re-run of EXP-U36's R4.4 findings (15 Dec 2026)

All six EXP-U36 findings reproduce live on current `main`. Finding 01 holds as a security issue in all three directions tested, with a three-arm test of a fix, and its planned issue text is ready for the writer and the priority judge (not queued). Findings 02 to 06 are reliability bugs and stay tracker notes. 03 needed forced timing; 04, 05 and 06 are narrowed in places. GPT 6.3 Astra, the third family, read the code and logs of 01 and 02 and found every claim supported, with narrowings and no refutation.

## Verdict table

| Finding | What breaks | This run | Tier | Against EXP-U36 / EXP-U36-ver | Kind (proposed) | Handling |
|---|---|---|---|---|---|---|
| 01 | A template change on a running qube moves the Whonix and Kicksecure tags at once, so dom0 policy decides its calls by the template it is not running | Whonix to Fedora: `qubes.GetDate` refused, then answered; OpenURL to `personal` refused, then the dom0 prompt; OpenInVM and StartApp policy deny to ask. Fedora to Whonix: dom0 denied `sdwdate-gui.ConnectCheck` before, and `sys-whonix` answers it after. Kicksecure add-on, both ways. Test-only guard: symptoms gone, must-keep-working list intact, symptoms back after the revert | live (nested R4.4) + source | matches; narrows `ID=debian` on Whonix 18 and `whonix.NewStatus` (no such gateway service, rc 127); adds the qube's own sdwdate-gui breaking (one dom0 denial per second), the live prompt screenshot and three arms | `sec:low` (GPT read: mid; Gemini reads: low) | planned issue text in `finding-01/issue/` for the writer and the priority judge; proof folder ready |
| 02 | A disposable created from a running disposable template with a deferred change gets a TemplateVM as `active_template`; qubesd then fails to start | both paths separately: direct `qvm-run --dispvm` and the preload refill after an ordinary qube's `@dispvm` call; qubesd hit its restart limit both times until one property was removed; `clone=False` arms: fixed, then back | live + source | matches; the refill fails earlier (`mark_preload()`); each path tested on its own; corrects the PATCH-SPEC (with `clone=False` the disposable boots the deferred template's root) | `bug` (EXP-U36: mid; all three reads: high) | tracker note |
| 03 | qubesd reports a qube as running after a shutdown that ends at the timeout | with a 20 s timeout, both trials whose shutdown call took 20.3-20.4 s wedged the state (the domain halted about 19 s in); the 3 that took 18.0-19.4 s did not; `qvm-start` refused; qubesd restart cleared it | live, assisted timing | matches; forced timing, not a natural rate; only the delaying qube's own state | `bug:mid` | tracker note |
| 04 | `vm-config` values over 3,071 bytes break the feature call and the next start | running: unhandled `qubesdb.Error`, value kept in qubesd; halted: start fails, `kill()` aborts, paused domain left; 3,071 bytes works | live | matches; narrows: `qvm-kill` clears the paused domain | `bug:mid` | tracker note |
| 05 | Cached system info keeps a named disposable's old default disposable template; `qubes.NotifyUpdates` fails above 4,300 digits | cache and policy target stale until an unrelated tag change; 4,300 digits handled, 4,301 and 4,500 fail | live | matches; exact boundary; part 2 also on R4.3.2 (EXP-U62) | `bug:low` | tracker note |
| 06 | Opt-in `qubes.Log`: line splitting, false OK on a full disk, a second sender's lines lost under a flood | 31 `write()` calls per 3,950-byte line; 1 of 300 records spliced; full disk: OK, 0 bytes written; flood: 0 of 150 second-sender lines kept; relative `file://` path accepted; `<0>` stored at emergency level but no broadcast in a GUI terminal | live (opt-in test policy) | splitting and full disk match; the journal loss came back stronger than EXP-U36 (EXP-U36-ver did not see it); terminal broadcast not shown | `bug:mid` | tracker note |

## Environment

Private overlay `u63` of the EXP-U34 R4.4 base image on aws4 (L0 boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`, KSM on, QEMU `mem-merge=on`). dom0 boot_id `9415e87f-9a52-4518-b844-4b8bfd292d53`, Qubes OS 4.4.1 (Rdevel), Xen 4.22.0, kernel 6.18.66-2.qubes.33.fc41, dom0 KSM off. Updated from `rdevel` current-testing at 04:42Z: `qubes-core-dom0` 4.4.1-1.96 to 1.99 (changelog `fb2b66d8`; `main` moved from `a9419362` in the brief to `fb2b66d8a11b`, with an integration-test fix and a coroutine check only), `python3-qubesadmin` and `qubes-core-admin-client` 4.4.3-1.64 to 1.66, `qubes-usb-proxy-dom0` 4.3.8-1.13 to 1.14. The scope files match `fb2b66d8a11b`, addon-whonix `cc2b3689` and addon-kicksecure `a889f199` byte for byte (`logs/03-upstream-hashes.txt`). `vm-log.c` is `qubes-core-agent-linux` `main` `573c5c057134` (unchanged since EXP-U36). The dom0 desktop was logged in over QMP so that `ask` prompts could appear.

## Third-family read (finding 01 and 02)

`council.py --item EXP-U63-VERIFY-F01F02` with this lane's claims as the artifact and the code and logs as context. GPT 6.3 Astra answered (actual model `gpt-6.3-astra`, 111 s), as did Gemini 4 Neon and Gemini 4 Carbon; Claude Fable 5.2 returned nothing. Result: every claim supported with narrowings (wording and scope), none refuted. Answers are in `COUNCIL/EXP-U63-VERIFY-F01F02/round-1/RESPONSES.md`. Independence: the live re-run is by Claude Opus 5.5, the same family as Fable 5.2, which found 01 and 02; GPT 6.3 Astra did none of the finding work and is the independent family. Gemini models took part in the original audit (EXP-U36) and in EXP-U36-ver, so their reads are not independent.

## Finding 01: planned issue text

- `finding-01/issue/`: `PLAN.md`, `FACTS.md`, the title and body as they would be posted (`issue-title.txt`, `issue-body.md`), and the council record. Target `QubesOS/qubes-issues`, Minor bug report template if the judge rates it low (Bug report for mid), GraphQL `createIssue` with `issueTypeId` `IT_kwDOAJvXVc4AEsbi`, `PROOF_URL` for the proof page. The body mentions @ben-grande (deferred templates).
- Council `EXP-U63-F01-ISSUE`: round 1 (plan) answered (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; all chose filing the issue now with one design question). Rounds 2 to 4 (prose): round 4 is clean, with 0 blocking points from GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (actual models `gpt-6.3-astra`, `gemini/gemini-4-neon`, `gemini/gemini-4-carbon`). The text in `finding-01/issue/` is the round-4 artifact byte for byte. Every round has `SUMMARY.md` and `RESPONSES.md` in `COUNCIL/EXP-U63-F01-ISSUE/round-1` to `round-4`, and `PLAN.md` is next to them. The non-blocking polish that all three raised in round 4 (tense of the before and after sentences, the Cancel sentence, sentence-initial "dom0") is listed for the writer; applying it needs one more round.
- Not queued: a new issue is not a fix, and the brief leaves to the priority judge whether to file before R4.4 is released. The text was written by Claude Opus 5.5 because Fable 5.2 is unavailable (the brief) and returned nothing in every council round today.
- The final run of the issue's steps (logs `86`, `87`) follows the text exactly, and the fold carries it verbatim; the Cancel click is log `88`. Earlier runs in another step order are logs `80`, `82`, `83`.

## Proof for publishing

`proof-for-publish/QubesOS__qubes-issues__whonix-tags-deferred-template/`: README (written by Claude Opus 5.5, style-check clean), 16 logs with lane and lab names replaced, 3 full-screen screenshots (visually checked). Only for finding 01; 02 to 06 are tracker notes.

## Duplicate checks

`docs/submissions.md` (15 Dec 03:24Z), tracker `advisories/`, `proofs/`, `docs/`, JUDGE-QUEUE `items`, `claimed`, `done`, `held`, `GITHUB-SNAPSHOT/INDEX.json` (03:38Z, 238 items): nothing covers 01 to 06. Anonymous GitHub searches: `org:QubesOS "active_template"` (65 results), `org:QubesOS deferred template anon-vm` (2, unrelated), `repo:QubesOS/qubes-issues deferred template` (19; related and closed: #8070, #11182, #11190). The introducing changes for 01 are QubesOS/qubes-core-admin-addon-whonix#31 and QubesOS/qubes-core-admin-addon-kicksecure#3 (ben-grande, 16 Oct, "Untested"). `org:QubesOS "qubes.Log"` hit the anonymous rate limit, so a user report of 06 could not be checked upstream.

## style-check results and answers to warnings

| Text | Result | Warnings and answers |
|---|---|---|
| `finding-01/issue/issue-body.md` with `issue-title.txt` (`--kind issue --repo QubesOS/qubes-issues`) | 0 failures, 1 warning | S6 on the `Models used:` line: the trailer is one line by rule (D2.1), with every step and model; it stays one sentence |
| proof README (`--kind issue`) | 0 failures, 0 warnings | |
| tracker notes `finding-02` to `finding-06/tracker-note.md` (`--kind issue`) | 0 failures, 0 warnings each | none; `LOGS_URL` is for the publisher (the lane logs) |
| `finding-01/report.md`, `finding-0N/report.md`, PATCH-SPEC addenda | internal lane documents, not run through the checker | |

## Model record (from this lane's transcript: 991 assistant messages, all `anthropic/claude-opus-5-5`, no refusal fallback)

| Step | Model |
|---|---|
| Lab setup, live re-runs of 01 to 06, test-only fix arms, issue steps run as written | Claude Opus 5.5 |
| Scripts and harness (written for this lane from the reports, not from EXP-U36's scripts) | Claude Opus 5.5 |
| Third-family read of 01 and 02 | GPT 6.3 Astra (council, actual model `gpt-6.3-astra`); also Gemini 4 Neon and Gemini 4 Carbon (not independent) |
| Council critique of the 01 issue plan and text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (Claude Fable 5.2 returned nothing) |
| Reports, tracker notes, planned issue text, proof README, PATCH-SPEC addenda | Claude Opus 5.5 |
| Original finding (EXP-U36, for the issue's model line) | Claude Fable 5.2 (live finding), Gemini 4 Carbon (analysis) |

## Cleanup

- Throwaway qubes removed in the lab before shutdown: `ksapp`, `dvm-a`, `dvm-b`, `dvm-c`, `debian-13-ks`, `ndisp`, `newws`, `cfga`, `cfgb`, `cfgc`, `slowstop`, `logvm`, `sndr2`, and every leftover disposable. The test policy `30-u63-qubes-log.policy` was removed. `anon-whonix` and `work` were back to their original template, tags, `default_dispvm` and features (log `90`). Both test-only code changes were reverted: `rpm -V` was clean for the add-ons and at the baseline for `qubes-core-dom0`.
- Lab: `qvm-shutdown --all` and `systemctl poweroff` in dom0 at about 06:30Z. QEMU stopped, `dom0-mux@u63` stopped, and `/srv/e2e/u63` (overlay, logs, mux keys) removed. The base image is unchanged (28,890,103,808 bytes, same mtime), no `u63` process remains, and aws4 capacity is back to 3/5 private labs.
- aws2 scratch: `/srv/lanes/EXP-U63/scratch` (source clones, collected logs, council inputs) is removed after the lane dir on aws is final.
- Nothing was posted, pushed, mailed or queued.
