# Plan: publish the audit of the CTAP and U2F proxy in the tracker

Target: faycalbaklouti/qubes-os-security-lab (our own tracker). Nothing here goes to another project.

## Problem

The audit of the CTAP and U2F proxy (qubes-app-u2f at v2.0.8, Global Config in qubes-desktop-linux-manager, the qubes-python-fido2 packaging) has four findings, a list of checks that held, and live reproductions of seven open upstream issues. A second pass by another model family repeated the runs on fresh qubes and corrected the first pass in four places. None of it is in the tracker. Readers must be able to check each claim against a raw log, and see corrected claims as corrected.

## Facts that decide the plan (each checked today against logs, source or the upstream page)

- The second pass rates all four findings `bug:low` and none as a security issue. Finding 1 was rated medium by the first pass and is downgraded.
- Finding 1, part 1 (a qube allowed to call `ctap.ClientPin` can set a PIN on a key without one, and block a key by wrong PINs) is QubesOS/qubes-issues#11131, opened by marmarek on 19 Sep 2026, `P: minor`. A maintainer removed the `security` label there: it "applies only to the security of Qubes OS, whereas this is only about the security of external hardware keys". QubesOS/qubes-app-u2f#44 (open, approved 1 Dec 2026) is the fix. Tracker advisory 25 already describes the same gap from source review.
- Finding 1, part 2 (the four services read their whole input: 64 MiB in, about 355 MiB peak in the USB qube; an empty request ends with a traceback) is a denial of service by a qube the policy already allows. Qubes does not class that as a security issue.
- We opened no issue, PR or mail on any of this (docs/submissions.md, the judge queue, the upstream threads).

## Decisions

1. Advisory pages.
   A. None. All four findings go on the audit notes page with their proof folders; the notes page gives the check and the workaround for finding 1 and links advisory 25.
   B. A new page in `advisories/02-outside-threat-model-worth-fixing/` for finding 1.
   C. Edit advisory 25 in place.
   Trade-off: B gives users one more page with "Am I affected?", but repeats advisory 25 and files a downgraded claim as an advisory. C collides with the lanes that rewrite the advisories today, and a failed hunk blocks the whole patch.
   Chosen: A. Evidence: the brief ("one advisory page per security finding"; "non-security findings and refuted or downgraded claims ... go on one audit notes page"); the second pass's verdict; the maintainers' own classification on #11131. SUMMARY.md asks the documentation lane to add the new proof link and the changePIN precondition to advisory 25.

2. Proof folders.
   A. One folder for the whole audit (what the two passes left).
   B. One folder per finding, plus one for the checks that held; every raw log exists once, in the folder it mostly serves, and other READMEs link it.
   C. One folder per finding, each with its own copy of every log it cites.
   Trade-off: the logs are per test session, not per finding. A buries each finding in logs about the others. C repeats about 80 KB. B needs cross-folder links, which the link checker verifies.
   Chosen: B. Evidence: the brief ("one proof folder per finding or per tested claim"); rule 6b (every element earns its place, full traces one link away).
   Folders: `QubesOS__qubes-app-u2f__clientpin-and-request-size` (1), `QubesOS__qubes-app-u2f__proxy-and-parser-errors` (2), `QubesOS__qubes-desktop-linux-manager__global-config-ctap-policy` (3), `QubesOS__qubes-app-u2f__two-keys-register-wait` (4), `QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping` (checks that held, and the software key all runs used).

3. Which verdict a page states. The second pass's, with one sentence per correction: `changePIN` needs the current PIN; three of the four bugs in finding 2 were already in tracker patches and only the `P1=0x00` one is new; the pre-fix unit test of finding 1 failed at import, not on behaviour; "every open issue was triaged" becomes "seven of the fourteen open issues with the proxy's label were tried". The full table of first and second pass is only on the notes page.

4. The tested changes. Claude Opus 5.5 wrote two prototype patches in the first pass; they were built into the test packages.
   A. Leave them out. B. Publish the format-patch files as they are. C. Publish the diff bodies only, in `patch-tested/`, as unreviewed changes written for the test, with the gaps the second pass found.
   Chosen: C. The after-runs can't be checked without the exact change; the commit messages are another model's prose and carry a tool co-author trailer. Neither is sent upstream: #44 by another contributor covers part 1 of finding 1, the rest is non-security.

5. Evidence I add myself, each as a short log: (a) `git apply --check` of the two published diffs on qubes-app-u2f `c3e581b`, alone and stacked; (b) a 40-line script that feeds Global Config's generated rule to the policy parser of qubes-core-qrexec v4.3.15 from a checkout, because the second pass's harness was not kept; (c) which Qubes repository carries the tested package versions today. No new live run.

6. Raw logs and scripts. Role names replace lab qube names (`usb-qube`, `work-a`, `work-b`, `unpermitted`), the host name becomes the tracker's `<lab-host>`, the audit's internal ID in test-key labels becomes `Test`. Nothing else changes; `BOOT_ID` stays, as in published proofs, and shows that both passes ran on the same boot of one machine. No README prints an original name. The dom0-side driver scripts were not kept by either pass; each README says so and names the client script modes whose output is in the log. Every published file is scanned with the checker's internal-name patterns.

7. Open upstream issues reproduced (#11302, #11208, #11162, #10981, #9001, #8847) stay a table on the notes page with the observed line and its log, and the open PR that covers each. No folder of their own and nothing posted upstream.

8. Page form. Plain prose and small tables; the result first; "Not tested" on every page; no model name outside the `Models used:` line, which ends every page before `Written with AI assistance.`

## What the tracker's owner and readers would prefer

The brief fixes the layout (1, 2, 7). The claim bar and the rule that the second pass wins decide 3. For 4 and 6 the nearest precedents are the published proof folders for qubes-doc#1787 and qubes-core-qrexec#263 (tested change in the folder, a names section, role names).

Checks before handoff: `render_md.py` (desktop, phone, `--check`), `style-check --kind issue` on every page, every number compared with its log line, council prose rounds on the combined diff until clean.

## Decision

Council round 1 on this plan (14 Dec 2026): blocking, 10 blocking points from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Every point is answered in `round-1/RESPONSES.md`. All three critics chose 1A, 2B and 4C. The plan stands with these changes.

- Decision 1: the notes page carries the exact check, the workaround with its cost, and the log lines that show the state with the rule absent. It says that rules per subcommand need QubesOS/qubes-app-u2f#44 and that Global Config on `main` lists `@anyvm` deny rules for this service as errors. Finding 1 gets two rows (PIN subcommands; request size and empty request).
- Decision 3: no fixed count of corrections. Finding 3 has its own row for the loader error. Finding 4 separates the observed wait and credential from the source evidence that no cancel is sent, and links advisory 50 for the 5-second timeout.
- Decision 5(b): the hard-coded rule script is replaced by a run of the real `U2FPolicyHandler` at `364dc8a` under the repository's own test fixtures, with the saved rules fed to the policy parser of qubes-core-qrexec v4.3.15. 3 tests passed. The README keeps four tiers apart: source of the shipped 4.3.26, source of `main`, the second pass's parser run on the test machine, and this run from checkouts.
- Decision 6: the mapping also covers internal paths and the internal release tag of the test packages. Every placed file is scanned. Each README states that KSM was off and what depends on it.
- Decision 7: six issues reproduced and one observed, a PR linked only where one exists, the count of open issues with its date and query link.
- `patch-tested/` stays (one critic asked for `patch/`): the sibling audit published today uses that name for unreviewed test changes.

Placement of files (each stored once):

| Folder | First-pass logs | Second-pass logs | Other |
|---|---|---|---|
| `...__access-control-and-key-handle-scoping` | `test123_allowed_denied_scoping.log`, `test5c_rss_and_9001.log` | `02_clean_and_scoping.log`, `07_cleanup.log` | all client scripts and the software key, `repo-versions.sh` with its log |
| `...__clientpin-and-request-size` | `test4_clientpin_and_modinfo.log`, `test5_malformed_oversized_twotokens.log`, `test5c_rss_real64.log`, the three `three_arm_*.log`, `pytest_before_after.log` | `03_finding01_live.log`, `06_patch_apply_check.log` | `patch-tested/` diff, my apply check of the published diffs |
| `...__proxy-and-parser-errors` | (links to the logs above) | `04_finding02_live.log` | `patch-tested/` diff |
| `...__two-keys-register-wait` | `test5cd_oversized_and_twotokens.log` | `05_finding04_live.log` | |
| `QubesOS__qubes-desktop-linux-manager__global-config-ctap-policy` | | `01_env_and_f03.log` | `test_ctap_policy_check.py` with its log |
