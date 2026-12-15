# Round 1 (plan): answers to every point

Author: anthropic/claude-fable-5-2. Result of the round: blocking, 10 blocking points from 3 valid critiques. All three critics chose 1A, 2B and 4C. Every point is answered below; the decision is recorded at the end of PLAN.md.

## openai/gpt-6.3-astra

Blocking

1. "Live reproductions of seven open upstream issues", the PR promise and the count of fourteen. Accepted. The notes page says: the audit looked at seven open reports with the proxy's label; six were reproduced (#11302, #11208, #11162, #11131, #10981, #9001) and for #8847 the four calls were seen and are the protocol's normal sequence. All seven rows are in the table. A PR is linked only where one exists (none for #9001 and #8847). The count of fourteen open issues comes from the label query on github.com, fetched on 14 Dec 2026 at about 20:25 UTC; the page links the query and gives the date.
2. "Corrected in four places". Accepted. No fixed count. The loader error that the second pass found is its own row under finding 3. For finding 4 the README separates what the run showed (the 6.23 s wait and the credential that is in no policy file) from what the source shows (no cancel is sent), and says why the software key could not show a cancel on the wire.
3. The memory sentence. Accepted. The pages say: the `ctap.GetInfo` process peaked at about 355 MiB for a 64 MiB request; all four services ended with exit status 1 on an empty request; that all four read without a limit is read from the source, with the four lines linked. No out-of-memory event is claimed.
4. Reproduction steps. Accepted. Each README gives the minimum setup, the package versions, the KSM state, the role names, the commands and the expected observation, and marks steps that are reconstructed from the logs because the dom0 scripts were not kept. Finding 3 separates four things: the shipped 4.3.26 (source of the tag), the code on `main`, the second pass's run of the policy parser on the test machine, and my own run from checkouts (fixed in the owner: see Gemini point 1).

Non-blocking

- "None of it is in the tracker". Accepted: "The tracker already describes several of these bugs. It lacks the live results." The earlier advisories and patches are linked where the finding appears.
- "Only the `P1=0x00` one is new". Accepted: "Three of these four bugs already had a patch in this tracker; only the rejected U2F registration with `p1=0x00` is new."
- "#44 is the fix". Accepted: "QubesOS/qubes-app-u2f#44 proposes separate qrexec arguments for the PIN subcommands." Its scope is kept apart from the request handling and from Global Config on `main`. "Approved, not merged" is what the pages say.
- Proof placement and redaction. Accepted. No proof folder for this component existed (checked `proofs/` at the base commit). Each log and script is stored once. The role names are the same in scripts and logs, the mapping is described in each README, and every placed file is scanned for names, addresses and instance IDs. The boot ID stays.
- Prototype evidence. Accepted: exact diff bodies, their base, the separate runs, the overlap and the limits beside the links; the apply check is reported apart from the test results. The package listing is described as "the newest version in the repository on 14 December 2026", not as the source of the installed packages.
- Page structure and final checks. Accepted. Model attribution: the transcripts of the two audit passes are no longer on the lane host or in their record folders, so the model record comes from the second pass's `verdicts.json` (`audited_lane_model`, `verifier_model`, `refusals: 0`) and the orchestrator's finish note; SUMMARY.md says so.

## anthropic/claude-opus-5-5

Blocking

1. No exact check or workaround for finding 1. Accepted. The notes page gets three parts. The check: is there an `allow` rule for `ctap.ClientPin` in `/etc/qubes/policy.d/` (a `grep` in dom0). The workaround: allow `ctap.ClientPin` only for qubes that may also manage the key's PIN; without the rule, keys that need a PIN can't be used from that qube, and because of the GetInfo bug of finding 2 a client may still offer the PIN and then time out. The evidence: the runs with the rule absent or denied (`rc=126`, "Request refused"; the denial line of the policy daemon in the test 4 log). The page says that rules per subcommand need #44, that the stock client sends no argument, and that Global Config on `main` lists `@anyvm` deny rules for this service as errors.
2. Wrong upstream status in decision 7. Accepted, as in GPT point 1. One fact differs from the first pass's triage: #8847 has no assignee on 14 Dec 2026 (page data), so the page doesn't say "assigned".

Non-blocking

- Two rows for finding 1. Accepted: 1a (PIN subcommands) and 1b (request size and empty request), each with its own earlier-work links. One folder.
- The loader error. Accepted, and fixed in the owner: I ran the real handler class (see Gemini point 1), so the row is no longer "checked by one pass only".
- Advisory 25 on the notes page. Accepted: one sentence there, and the request to the documentation lane stays in SUMMARY.md.
- Tracker patches for finding 2. Accepted: the README links the H07 and S6 patches as the tracker's earlier fixes for three of the four bugs and presents the published diff only as the change the after-run used.
- `patch/` instead of `patch-tested/`. Rejected. Evidence: the sibling audit published today (qubes-mcp) uses `patch-tested/` for unreviewed test changes after its own council round, where the same critic model asked for that name, and the two precedents with `patch/` hold changes that were submitted. One name for one kind of thing across the tracker's audit folders decides it.
- KSM in every README. Accepted, with the checker's rule in mind: each README says that KSM was off and what that matters for (the memory figure of finding 1 and the timing of finding 4; nothing else depends on it).
- Finding 4 caveats. Accepted, both.
- Scrub lane names in paths. Accepted: the second pass's patch-check log is published with its two internal paths cut to `first-pass/...` and its host name replaced.
- Publish the policy lines and calls that are in the logs. Accepted: each README quotes the policy lines the logs contain and names the script modes; it says that the full policy file of the test was not kept.
- Model line. Accepted in part: "tested patch by Claude Opus 5.5" and "checks by Claude Fable 5.2" are added; the transcript check is not possible (see above) and SUMMARY.md says so.
- Wording (three items) and the 5.5x figure. Accepted: the suggested sentences are used and the factor is dropped.

## ai-gateway/gemini/gemini-4-neon

Blocking

1. The loader error, decision 5(b) and the workaround. Accepted, fixed in the owner. The hard-coded rule script is gone. The new check runs `U2FPolicyHandler` of qubes-desktop-linux-manager at `364dc8a` under the repository's own test fixtures (real GTK builder under Xvfb, mocked Admin API and policy client): `save()` with qubes enabled, the saved rules fed to the policy parser of qubes-core-qrexec v4.3.15, `save()` with U2F switched off, and a reload of that file and of a file with `@anyvm` deny rules for `+set-pin` and `+change-pin`. Result, 3 tests passed: the generated `ctap.ClientPin * <qube> sys-usb allow` resolves to allow for `+set-pin` and `+change-pin`; the reload lists the two `ctap.*` deny rules of the handler's own deny-all file as errors and shows the error box; the three older deny lines alone give no error. The README keeps this tier (checkouts on a development machine) apart from the second pass's run on the test machine and from the source of the shipped 4.3.26. The repository's own 18 U2F tests pass in the same setup. The workaround text is split as asked (see Opus point 1).
2. Finding 4 qualifications. Accepted, both, with the link to advisory 50.
3. Placement map and issue claims. Accepted. PLAN.md now has the map of every log, script and diff, including the second pass's logs 06 (patch check, in the finding 1 folder, apart from my own check of the published diffs) and 07 (cleanup, in the folder of the checks that held, renamed because its name carried the host name). `pytest_before_after.log` is in the finding 1 folder with the import-error caveat in the README. The issue claims are split as asked: #11131 by both passes, five reproduced by the first pass only, #8847 observed.
4. Scrubbing scope and KSM. Accepted. The mapping covers both passes' qube names, the host names, internal paths, the audit ID in key labels and the internal release tag of the test packages; every placed file is scanned with the checker's patterns plus address and denylist checks. Two hits remain on purpose: the words "THREE-ARM" in two section titles of the first pass's logs, which are the logs' own titles and name no host, qube or lane. The READMEs don't use that word. KSM: see Opus.

Non-blocking

- Advisory 25 was not only source review. Accepted: "from source review and unit tests". Cross-links to advisories 13, 25 and 50, the historical-components page and the H07, S6 and P5 patches are added. The three gaps of the prototype changes are listed beside them. SUMMARY.md asks the documentation lane to update the historical-components page too.
- `BOOT_ID` precedents. Accepted: qubes-doc#1787 keeps it in the raw log; qubes-core-qrexec#263 is the precedent for the names section.
- Scope items. Accepted: the notes path, the packaging check of qubes-python-fido2 in the section of checks that held, the concrete "Not tested" items, the model line per step and pass labels in the comparison table.
- Validation commands. Accepted: `--repo` on every style-check call, every WARN answered in SUMMARY.md, `--repo-root` for the link check.
- Prose style of the plan. Accepted for the pages: short subjects, one parenthetical per sentence, no possessives on tools and runs, "Qubes OS" in full, one voice, and repository-qualified links for every upstream reference.
