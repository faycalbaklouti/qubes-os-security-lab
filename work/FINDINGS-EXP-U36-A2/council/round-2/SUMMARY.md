# Council FINDINGS-EXP-U36-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: ai-gateway/gemini/gemini-4-neon | 23 cuts applied, 0 not found | - | - | 334 s |
| reader docs-prose.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 233 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U36-A2/round-2/cut-docs-prose.patch` (23 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The other checks worked as designed."
- DELETE "- Finding 3. The first run's case happened once, without forcing. The second run forced the timing. Neither run measured how often it happens."
- DELETE "Both runs used Qubes OS in a KVM virtual machine."
- DELETE ", and neither run measured a rate"
- DELETE ", for example while installing software in it"
- DELETE "A fix probably keeps `active_template` out of the copy."
- DELETE "No patch was written or tested."
- DELETE ", as the first run did,"
- DELETE ", which refuses the template change while the qube runs"
- DELETE "It has the versions, the hashes of the installed files and the KSM state, and the checks of deferred template changes that worked as designed."
- DELETE "Qubes OS 4.4 lets an administrator change the template of a running qube. The change waits for the qube's next shutdown."
- DELETE "The first run hit it once without trying, on a log qube that took 60 seconds to shut down. The second run reproduced it on the first attempt by timing a forced power-off near a 3-second timeout. Neither run measures how often it happens."
- DELETE "No patch was written or tested here."
- DELETE ", which doesn't have the power-state cache"
- DELETE "No patch was written or tested."
- DELETE "The test changed the template of a halted qube, which makes no calls, and the cache caught up when it started."
- DELETE ", which qubesd writes to the qube's QubesDB when it starts"
- DELETE "A fix probably refuses oversized values when they are set, and lets `cancel_start()` handle any error of the startup task."
- DELETE "No patch was written or tested."
- DELETE "It didn't reproduce the third row with its own load, and it didn't check the fourth on a terminal. Those two rows rest on the first run only."
- DELETE "No patch was written or tested."
- DELETE ", and the counts differ (40 of 150 against 1 of 400)"
- DELETE ", because none is shipped yet"

### Reader

1. This patch adds an audit summary and six supporting proof pages to `faycalbaklouti/qubes-os-security-lab` covering a two-run live test of new Qubes OS 4.4.1 (development) features: deferred template changes, preloaded disposables, `vm-config`, and `qubes.Log`. It documents six confirmed functional bugs with no demonstrated security impact—one already filed upstream (early Whonix and Kicksecure tag updates) and five kept in this tracker—along with passing checks, discrepancies between the two runs, and untested scope. No fixes, test scripts, or raw log files are included in the diff itself.

2. For `faycalbaklouti/qubes-os-security-lab` itself: not stated (this adds new audit documentation rather than fixing an existing problem in the repository). For Qubes OS 4.4.1 (development) users and administrators, the pages report six bugs:
   - Changing the template of a running qube (by dom0 or a permitted management qube) updates its Whonix or Kicksecure tags and qrexec policy immediately while it still runs the old template.
   - Starting a disposable—or automatically refilling a preloaded disposable—from a running disposable template that has a pending template change fails and writes the old TemplateVM as the new disposable's `active_template` in `qubes.xml`, stopping `qubesd` from starting on the next restart or reboot until repaired manually (triggerable by any qube allowed to start disposables once an administrator makes the template change).
   - Any qube that halts right at its `shutdown_timeout` (default 60 seconds) can stay stuck as "Running" in `qubesd` while Xen has no domain and libvirt reports "shut off", blocking `qvm-start`, `qvm-remove`, `qvm-shutdown`, and `qvm-kill` until `qubesd` restarts.
   - Setting a `vm-config.*` feature of 3,072 bytes or more (by dom0 or a permitted management qube) makes a halted qube fail to start and leaves an orphaned paused Xen domain shown as Transient until removed with `xl destroy`, while on a running qube it returns an error yet keeps the oversized value stored; the error message for an overlong config name also cites 46 bytes when the check allows 52.
   - Changing a halted named disposable's template leaves the old `default_dispvm` in `internal.GetSystemInfo` until the qube starts, and any qube sending a 4,500-digit ASCII count to `qubes.NotifyUpdates` triggers an unhandled `ValueError` traceback in dom0's journal (failing only that call).
   - In the opt-in `qubes.Log` service with the file back end (disabled by default, affecting only setups where an administrator explicitly configures policy and the file back end), concurrent senders can have one line interleaved inside another's, and when the log qube's disk is full the service still replies "OK" for every line while writing nothing.

3. It adds seven new Markdown files to the repository: one overview document (`docs/audits/exp-u36-2026-12-14.md`), one shared lab record (`proofs/QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14/README.md`) covering the two test runs, package versions, file hashes, and passing deferred-template checks, and five per-finding proof READMEs under `proofs/` (for findings 2 through 6) containing result tables, decisive log excerpts, source-reading explanations with upstream permalinks, environment details, reproduction steps, untested scope, file lists, and AI/model provenance notices.

4. For keeping findings 2 through 6 in this tracker instead of filing them upstream, the audit notes state that testing found them, no user report was found, and marmarek asked on `qubes-devel` for user-reported problems to come first. For siding with the second run where the two runs disagreed, the text explains that the second run repeated each finding in a fresh copy of the same image with controls, refuting one first-run claim and failing to confirm two others. For the documentation choices themselves—using `exp-u36` in the filename, bundling two unrelated bugs into Finding 5, splitting logs across unrelated proof folders, omitting the driving scripts and sanitizer harness, leaving three reproducers untested as written, and not linking the new audit page from an index—not stated.

5. Before merging, I would check or ask about the following:
   - **Missing linked files and link validity:** None of the referenced raw logs (`logs/verification/*`, `logs/first-run/*`, `logs/sanitizer/harness-output.txt`), `proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md`, or `patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch` are in this patch. I would verify that every relative link resolves in the branch or repository and that the upstream commit/line permalinks and the specific comment link for ArrayBolt3 resolve to the quoted content. I would also ask whether the new audit notes will be linked from the root README or an audit index.
   - **Opaque filename and proof organization:** `exp-u36` in `docs/audits/exp-u36-2026-12-14.md` looks like an unexplained internal ID; I would ask whether to give it a descriptive public filename. I would also ask whether cross-folder logs (`followup.log` for `qubes.Log` sitting inside the `vm-config` folder, Finding 3's first-run logs sitting inside the `qubes.Log` folder, and `p1_preload_main.py.log` sitting inside Finding 2's folder) should be consolidated into the shared lab folder or kept per-proof, and whether Finding 5's two unrelated bugs (`internal.GetSystemInfo` cache staleness and `qubes.NotifyUpdates` integer conversion) should be split into separate proof folders.
   - **Contradiction in the log-completeness claim and missing scripts/harness:** Every proof README claims in its Files section that each log prints every command with its return code and output, yet `shutdown-timeout-stale-running-state` notes that `f03b.log` omits how the guest power-off was triggered, `system-info-cache-and-notify-updates` notes that `f05.log` omits the call that read `internal.GetSystemInfo`, and `qubes-log-service` notes that the second run's dom0 policy files are not printed in its logs. Alongside the omitted driving scripts and sanitizer harness code, I would check whether the logs alone actually substantiate those claims and ask to either include the scripts/harness or narrow the boilerplate claim.
   - **Finding 2 cause gap and "Not covered" conflict:** The Cause section says a disposable's `active_template` setter refuses any non-disposable-template value when loading `qubes.xml`, without explaining how the invalid `TemplateVM` value got written into `qubes.xml` during creation when creation raised `AttributeError` on `template_for_dispvms`. Its "Not covered" section also claims each path alone across a restart was not covered because the second run had both entries in place, which conflicts with the preceding section showing that the first run (`d3b_leftover.py.log`) already tested the direct-request path alone across a restart.
   - **Finding 3 misleading control description:** Calling `qvm-shutdown --wait --timeout=1` with default 60-second `shutdown_timeout` and guest `poweroff -f` at 0.2 to 1.4 seconds "a control with ordinary timing" is inaccurate; it neither ran a normal shutdown nor exercised the same `admin.vm.Shutdown+wait` path with a matching `shutdown_timeout`. I would inspect `f03.log` and `f03b.log` and ask to describe what the control actually tested.
   - **Finding 4 unindexed extra bug, unverified limit, and 4.3 inconsistency:** The 46-vs-52 byte error-message mismatch is mentioned in paragraph 3 of the `vm-config` README without appearing in the Result table, decisive lines, or the main audit notes; I would ask whether it was tested and should be surfaced consistently or dropped. The Cause section infers the 3,072-byte limit only from tested sizes rather than checking QubesDB's source limit. Also, the main audit notes' "Not covered" bullet for Qubes OS 4.3 mentions only template changes, `qubes.Log`, and the power-state cache, omitting that `vm-config`'s own proof says the same extension code is on `release4.3` (and Finding 5 never says whether `release4.3` shares the `qubes.NotifyUpdates` issue).
   - **Finding 6 truncated hash and excerpt ellipsis:** The `qubes.Log` binary sha256 is truncated with an ellipsis (`34af42e6…`) with no link to the full hash, and the quoted `SAMPLE verb_midline` contains `...` in the middle; I would verify whether the test script itself printed that ellipsis or whether the log line was shortened without noting it.
   - **Untested reproduction snippets:** Three of the five finding READMEs (Findings 3, 4, and 6) state that their "How to reproduce" steps were not run as written. I would ask whether the exact commands that ran can be shown or the snippets verified before publishing.
   - **Section structure, formatting, and disclosure check:** In `docs/audits/exp-u36-2026-12-14.md`, "Where the second run changed the first" has a stray blank line splitting the bullet list, orders findings as 5, 6, 4, 2, 1, and includes three bullets (Findings 4, 2, and 1) that are not places where the second run changed the first (including a maintainer's GitHub re-tagging). In `r4.4-live-checks-2026-12-14/README.md`, "Two observations" uses unlinked `d2` shorthand and there is a leading space on one paragraph line (plus stray trailing/double spaces across several files). Finally, I would verify that the `Models used:` trailer format matches the repo's current convention and accurately lists every model that reviewed or edited these pages before merge.

6. On the first read through the full patch, these are the sentences I skimmed or would have skipped (primarily verbatim boilerplate repeated across the six proof pages, repeated environment/security summaries already stated in the overview, and run-diary details):
   - Repeated verbatim across all six proof READMEs (skimmed on pages 2–6):
     - "The logs use short names for the test qubes, features and files, and leave out private host names and paths."
     - "Nothing else in them was changed."
     - "The scripts that drove the runs are not included."
     - "Each log prints every command with its return code and output."
     - "Commands run in dom0 start with `$`, and commands run inside a qube start with `IN <qube> $`."
     - "Nothing on this page was checked by hand."
     - "Written with AI assistance."
   - Repeated environment boilerplate across the proof pages after reading `docs/audits/exp-u36-2026-12-14.md` and `r4.4-live-checks-2026-12-14/README.md`:
     - "Qubes OS 4.4.1 (development) ran in a KVM virtual machine, installed from the 14 December 2026 development image, with `qubes-core-dom0` 4.4.1-1.96."
     - "The installed files that the second run hashed match qubes-core-admin `main` at e4f81ba1, and the files involved here are unchanged on `main` at fb2b66d8."
     - "KSM was on in the host and off in dom0."
     - "No result depends on timing or memory."
     - "The second run used a fresh copy of the same image."
     - "The versions, hashes and both runs' times are in the [lab record][lab]."
     - "The [lab record][lab] has the versions and hashes."
     - "The [lab record][lab] has the dom0 versions."
     - "`main` at fb2b66d8 differs from it only by 54618967, which renames a call made when a qube asks to reboot."
     - "None of these runs rebooted a qube."
     - "The files involved here are the same on `main` at fb2b66d8, except one renamed call in `qubesvm.py` (54618967) outside these lines."
   - Security-impact paragraphs in the proof READMEs that repeat the overview's "Why the tests showed no security impact" bullets almost verbatim:
     - "The tests showed no security impact."
     - "Only dom0, or a management qube allowed to change properties, can make the template change."
     - "After it, a qube that may start disposables (for example through `qubes.OpenURL` to `@dispvm`) can trigger the failure."
     - "The result is lost management after the next qubesd restart."
     - "No qube gained access to another."
     - "The wrong state belongs to the qube that halted, and restarting qubesd clears it."
     - "Only dom0, or a management qube allowed to change properties, changes the template."
     - "In the run, the cache caught up when the qube started, and a halted qube makes no calls."
     - "Only qubes that an administrator allows by policy can send."
     - "In the second run, no line in the file started with a false sender name, and a full disk only loses lines inside the log qube."
   - Redundant cross-references, meta-signposting, and intermediate script-failure diary sentences:
     - "The [lab record][p-lab] has the hashes."
     - "The proof pages list the model for each step."
     - "Nothing on these pages was checked by hand."
     - "The rest of that log holds the preloaded-disposable checks that passed, which the [audit notes][audit] list."
     - "Each finding has its own proof folder, listed in the [audit notes][audit]."
     - "The templates were Fedora 44 Xfce, Debian 13 Xfce, and the Whonix 18 Gateway and Workstation templates."
     - "The checks of Whonix and Kicksecure tags are in their own proof, [deferred-template-tags][tags], and the disposable that breaks `qubes.xml` in [disposable-copies-active-template][disp]."
     - "This page makes no claim about how long anything takes or how often it happens."
     - "Those checks passed, and the [audit notes][audit] list them."
     - "Both logs also hold the `vm-config` checks that passed, which the [audit notes][audit] list."
     - "The second run reproduced the first two rows, so this page counts them as the finding."
     - "The second run's first concurrent check (lines 37-55) failed on an error in its test script."
     - "In its first journal check, the second sender sent no lines (line 89)."
     - "The follow-up log has the checks that replace both."
     - "No patch was written or tested."
   - The seven multi-clause `Models used:` provenance sentences (skimmed after the first one as routine attribution, especially the longest one in `qubes-log-service/README.md`):
     - "Models used: the first run by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, the second run by Gemini 4 Neon and Gemini 4 Carbon with its review by GPT 6.3 Astra, the source check, log clean-up and these pages by Claude Opus 5.5, and their review by GPT 6.3 Astra."
     - "Models used: the finding by Claude Fable 5.2 for the direct request and by Gemini 4 Carbon for the refill path, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, and the review of this page by GPT 6.3 Astra."
     - "Models used: the lab, versions and deferred-template checks of the first run by Claude Fable 5.2, the lab, versions and hashes of the second run by Gemini 4 Neon and Gemini 4 Carbon, the review of both runs by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, and the review of this page by GPT 6.3 Astra."
     - "Models used: the finding and its cause by Gemini 4 Neon, the first run's recovery by Gemini 4 Carbon, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, and the review of this page by GPT 6.3 Astra."
     - "Models used: the finding by Gemini 4 Carbon, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, and the review of this page by GPT 6.3 Astra."
     - "Models used: the service, identity, journal and flood tests and the first sanitizer build by Claude Fable 5.2, the sanitizer fix, its 3,986 runs and the journald fields by Gemini 4 Neon, the mixed-line, full-disk and log-qube-down tests by Gemini 4 Carbon, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, and the review of this page by GPT 6.3 Astra."

7. There is no "Testing and verification" section (and no collapsed section at all) in this patch—all seven files are standalone Markdown documents with their decisive excerpts shown inline. Looking at the linked raw verification logs that play a similar role, I would open a few of them selectively before merging (`f02.log` to verify how the invalid `active_template` persisted into `qubes.xml`, `f03.log` and `f03b.log` to check the control and how the guest power-off race was triggered, `f05.log` because the `internal.GetSystemInfo` call isn't shown, and `f06.log` / `followup.log` to check the missing policy setup and the `...` in the sample mixed line), while skipping the passing-check logs once the summaries look consistent.
