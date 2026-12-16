# Council FINDINGS-HELD-EVIDENCE-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut held-findings-evidence-2026-12-12.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 53 s |
| reader held-findings-evidence-2026-12-12.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |
| cut harden-network-interfaces-ipv6-limits.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 44 s |
| reader harden-network-interfaces-ipv6-limits.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 58 s |
| cut preload-keeps-old-features.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 56 s |
| reader preload-keeps-old-features.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |
| cut initialize-home-chown-and-nautilus-recent.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 53 s |
| reader initialize-home-chown-and-nautilus-recent.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## held-findings-evidence-2026-12-12.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-2/cut-held-findings-evidence-2026-12-12.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The sixth, U8-03, is documented design, apart from a hang of the kind that an open issue already tracks." WITH "U8-03 is documented design except for a hang like one already tracked."
- REPLACE "Where the verifier corrected the finder, its verdict stands, and the corrections are listed below." WITH "The verifier's corrections take precedence."
- REPLACE "The verifier proposed each tag, or the finder if no verifier ran. No separate priority review rated these six." WITH "The verifier proposed each tag, or the finder if unverified. No separate priority review ran."
- REPLACE "Nothing was sent upstream: the Qubes maintainers [asked][devel] to put problems that users report before bugs found by analysis, and the symlink part of U8-03 is documented design." WITH "Nothing went upstream: Qubes maintainers [asked][devel] to prioritize user reports over bugs found by analysis, and the U8-03 symlink behavior is documented design."
- REPLACE "The finder ran both cases in a harness on 12 December. It used the restore code of qubes-core-admin-client 4.3.36 and of `main` at `9bd168a0`, with GNU tar and scrypt." WITH "On 12 December, the finder tested both cases in a harness with GNU tar, scrypt and the restore versions listed below."
- REPLACE "The submission reviewer found that the log didn't match the raw output of the run." WITH "The submission reviewer found discrepancies between the log and raw output."
- REPLACE "The log was neither published nor used here. No rerun was made." WITH "The log remains unpublished and unused here. Nobody reran the test."
- REPLACE "The FIFO hang sits in that step, as a hang only." WITH "The FIFO hangs at that step."
- REPLACE "The audit's [working data][work] holds the notes of the finder, the verifier and the submission reviewer, with the harness and both patches." WITH "The audit's [working data][work] includes all three reviewers' notes, the harness and both patches."
- REPLACE "The in-place upgrade tool, `qubes-dist-upgrade` 4.2.5, upgrades Qubes OS R4.2 to R4.3. U8 reported two bugs in it:" WITH "U8 reported two bugs in `qubes-dist-upgrade` 4.2.5, which upgrades Qubes OS R4.2 to R4.3:"
- REPLACE "A PCI device without interfaces, for example one that is offline, stops it with an `IndexError`." WITH "A PCI device without interfaces, such as an offline device, causes an `IndexError` and stops the upgrade."
- REPLACE "It also corrected the patch of the finder: that patch fed the script to bash on standard input, where a package manager run by the script could read it." WITH "It also corrected the finder's patch, which fed the script to bash on standard input where a package manager it launched could read it."
- REPLACE "The U8 verifier ran mostly on a model of the same family as the finder. The check by another model family came from the submission reviewer." WITH "The U8 verifier mostly used the finder's model family. The submission reviewer used another family."
- REPLACE "As on the coverage page, bare metal means Qubes OS 4.3.2 with KSM off in dom0. KVM means Qubes OS 4.3.2 in a KVM virtual machine, with KSM on at the host." WITH "Both environments ran Qubes OS 4.3.2. Bare metal had KSM off in dom0; KVM had KSM on at the host."
- REPLACE "Its raw log isn't available, and its verdict record in the [working data][work] quotes the results." WITH "The raw log is unavailable, but the [working data][work] quotes the verifier's results."

### Reader

1. This page documents six audit findings that were held on 12 December because the evidence was incomplete. It explains what subsequent checks confirmed, which earlier claims were withdrawn, and why none of the six is presented as a demonstrated security issue.

2. Network qubes can miss two IPv6 limits, and users who change a disposable template can get a preloaded disposable with old settings. Backup verification can hang, Split Browser can reopen unwanted bookmarks, and an upgrade can stop on a device without interfaces. The page also describes ownership and file path handling problems, but the effect on users during a real template switch remains unverified.

3. It adds an evidence record for each finding, including the tested versions, links to available proof, corrections to earlier reports and limits of the tests. It changes no software.

4. The evidence doesn't support the original security claims. Maintainers asked that bugs reported by users take priority over non-security bugs found by code analysis, so these findings stay in the tracker.

5. I'd check that the linked records support each verdict, especially where the original output is missing. I'd also ask why the FIFO hang is described as an established result after the live log was withdrawn and the harness left no output. Does the opening statement that five findings are small bugs distinguish confirmed bugs from reports that still lack reproducible evidence?

6. I would have skimmed these sentences because they repeat information in the table or describe the audit process rather than the findings:

   - “The findings come from four audits: U6 on network qubes, U7 on policy and cross-component chains, U8 on Mirage, backups and split tools, and U12 on templates and contrib packages.”
   - “The verifier's corrections take precedence.”
   - “The verifier proposed each tag, or the finder if unverified.”
   - “U7-02: the verifier confirmed the bug and rejected the patch, as its [record][p-u7] describes.”
   - “U8-03: the live log of the verifier was withdrawn, and its `sec:mid` proposal wasn't taken up.”
   - “The U8 verifier mostly used the finder's model family.”
   - “The submission reviewer used another family.”
   - “Models used: the U6 audit sessions ran on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro.”
   - “Claude Fable 5.2 found U7-02, and Gemini 4 Carbon found the U8 and U12 findings.”
   - “Verification by Gemini 4 Carbon for U7-02, by Gemini 4 Neon and Claude Opus 5.5 for U8, and by Claude Opus 5.5 for U12-04.”
   - “Submission review for U8 by Claude Opus 5.5.”
   - “The later audits that their records name made the reruns.”
   - “Text by Claude Opus 5.5, text review by GPT 6.3 Astra.”

7. There is no “Testing and verification” fold in the rendered text. I would open one if it contained the evidence behind the verdicts, especially the distinction between live results, harness reports and withdrawn results.

## harden-network-interfaces-ipv6-limits.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-2/cut-harden-network-interfaces-ipv6-limits.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Turning on the opt-in network hardening service of a net qube doesn't apply its two limits on IPv6 extension headers. The service, `harden-network-interfaces`, should set both to 0, but they keep the kernel default of 2147483647." WITH "Enabling `harden-network-interfaces` in a net qube leaves both IPv6 extension header limits at the kernel default of 2147483647 instead of 0."
- DELETE "A later audit reran the check on bare metal and saw the same values."
- REPLACE "Both limits are in an optional sysctl file of qubes-core-agent-linux, `network/81-qubes.conf.optional`." WITH "Both limits are in qubes-core-agent-linux's optional sysctl file `network/81-qubes.conf.optional`."
- REPLACE "The script `vif-route-qubes` [applies the file][vif] through prefix filters that match only per-interface IPv4 and IPv6 entries." WITH "`vif-route-qubes` [filters the file][vif] by prefix, matching only per-interface IPv4 and IPv6 entries."
- REPLACE "Both limits sit directly under `net/ipv6`, so `systemd-sysctl` skips them without a message." WITH "Both limits sit directly under `net/ipv6`, so `systemd-sysctl` silently skips them."
- REPLACE "Commit 42560df (January 2022) added the two lines, applied to the whole system. Commit cae4590 (October 2022) moved them into the optional file behind the prefix filter." WITH "42560df (January 2022) added both lines system-wide. cae4590 (October 2022) moved them behind the optional file's prefix filter."
- REPLACE "The later Debian template audit's [`net-run.log`][debian-log] (lines 1250 to 1261) shows the service in `/run/qubes-service` and both limits at the default:" WITH "The Debian audit's [`net-run.log`][debian-log] shows the service in `/run/qubes-service` and both limits at their defaults:"
- REPLACE "Their logs weren't kept, but the report of the finder, in the audit's [working data][work], quotes the `sys-firewall` run:" WITH "The logs weren't kept, but the finder's report in the [working data][work] quotes the `sys-firewall` run:"
- REPLACE "The first command lists `harden-network-interfaces` when the service is on." WITH "If enabled, `harden-network-interfaces` appears in the first command's output."
- REPLACE "On 12 December the finder used Qubes OS 4.3.2 in KVM, with KSM on at the host." WITH "The 12 December tests used Qubes OS 4.3.2 in KVM with host KSM on."
- REPLACE "It was tested only in the network namespace above, not built into a package." WITH "It was tested only in the network namespace above."
- REPLACE "If a system-wide setting is no longer wanted, deleting the two lines would also stop the file from promising them." WITH "If these system-wide limits are no longer wanted, the file could drop both lines instead."
- REPLACE "The finder expected that to be harmless, since a net qube does no multicast routing, but a maintainer should confirm it." WITH "The finder expected no harm because net qubes don't route multicast, but a maintainer should confirm this."

### Reader

1. The optional `harden-network-interfaces` service fails to apply two IPv6 header limits. The report identifies two configuration errors and describes a three-line patch that corrected both limits in an isolated test.

2. Users who enable the service in a net qube still have the kernel defaults for both limits. The qube accepts packets addressed to itself with Hop-by-Hop or Destination Options headers. No security impact was demonstrated.

3. The patch corrects the misspelled sysctl key and adds both keys to the prefixes passed to `systemd-sysctl`.

4. This makes the existing configuration take effect without changing which other settings the script applies. Whether those system-wide limits are still desirable remains an open question.

5. I'd ask whether maintainers still intend to enforce both limits and whether dropping multicast listener reports would cause problems. I'd want an independent review and a test of the packaged patch in a real net qube, including normal and forwarded traffic. The original Fedora logs are missing, and the Debian run covers only the unpatched configuration.

6. I skimmed or would have skipped these sentences:

   > 42560df (January 2022) added both lines system-wide.

   > cae4590 (October 2022) moved them behind the optional file's prefix filter.

   > The 12 December tests used Qubes OS 4.3.2 in KVM with host KSM on.

   > The 14 December audit used Qubes OS 4.3.2 on bare metal with KSM off and a Debian 13 firewall qube.

   > Its [record][debian] lists the versions.

   > No result here depends on timing or memory accounting.

   > Models used: the network qube audit of 12 December ran in seven sessions on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro.

   > The patch dates from its last session, run by Claude Opus 5.5.

   > The later template audit, whose record lists its models, made the Debian rerun.

   > Text by Claude Opus 5.5, text review by GPT 6.3 Astra.

   > Written with AI assistance.

7. Yes, if there were one. The rendered text already shows the results and limitations without a collapsed section. I'd open it to see whether the patch had been tested through the actual service and whether normal networking still worked.

## preload-keeps-old-features.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-2/cut-preload-keeps-old-features.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If you change a feature or the `default_dispvm` of their disposable template, the next request still gets the waiting disposable, with the old settings." WITH "If you change a template feature or `default_dispvm`, the next request still gets a waiting disposable with the old settings."
- REPLACE "It follows a change made in dom0 and affects only the disposables already waiting." WITH "Only disposables already waiting when dom0 makes the change are affected."
- REPLACE "While a disposable waited, the test set the template's `default_dispvm` to none. It replaced `service.u7-old` with `service.u7-new`." WITH "With a disposable waiting, the test cleared the template's `default_dispvm` and replaced one service feature with another."
- REPLACE "An earlier run with the stock files gave the same result" WITH "An earlier stock run gave the same result"
- REPLACE "Of the features, it compares only `ephemeral-storage`." WITH "It checks only one feature, `ephemeral-storage`."
- REPLACE "The patch compares all features except those that only track preloading." WITH "The patch compares all features except preloading bookkeeping."
- REPLACE "The counts include tests for another finding fixed in the same run." WITH "The counts include tests for another finding fixed then."
- REPLACE "A second run on 12 December, on Qubes OS 4.3.2 in KVM, found that comparing all features makes some waiting disposables look outdated every time:" WITH "On 12 December, a second run in KVM on Qubes OS 4.3.2 showed why some waiting disposables always look outdated under this comparison:"
- REPLACE "Each request would discard the waiting disposable and start a new one, defeating preloading for that template." WITH "Each request would discard the waiting disposable and start a new one."
- REPLACE "The raw log of that run is unavailable, and its verdict record in the audit's [working data][work] quotes the decisive lines." WITH "The raw log is unavailable. The verdict in the [working data][work] quotes the decisive lines."
- REPLACE "One of the files belongs to another finding tested in the same window, the [`qubes.FeaturesRequest` limit][fr], whose lines are in the same log." WITH "One file and part of the log cover the [`qubes.FeaturesRequest` limit][fr] tested alongside this finding."
- REPLACE "The same `rpm -V` output appeared before and after the run." WITH "`rpm -V` gave identical output before and after."
- REPLACE "Run the scripts in [`scripts/`](scripts/) as root in dom0 of a test system. They create throwaway test qubes." WITH "Run [`scripts/`](scripts/) as root in a test system's dom0. The scripts create throwaway qubes."
- DELETE "The test changed both at once."
- REPLACE "the stock run, the patched run, the run with an unchanged template, and the restore." WITH "stock, patched and unchanged-template runs, plus the restore."

### Reader

1. This documents a bug in disposable preloading and explains why the proposed fix was rejected. The fix worked in the original test but defeated preloading on some other templates.

2. Users who change a disposable template’s features or `default_dispvm` while a disposable is already waiting can get a disposable with the old settings on their next request. The test confirmed the stale values, but did not show a call going through the old `default_dispvm`.

3. The rejected patch compares almost all features, checks the `default_dispvm` a new disposable would inherit, and refreshes waiting disposables after feature changes. No replacement fix is proposed for merging.

4. The existing checks miss most features and explicitly skip `default_dispvm`. Comparing everything seemed to close those gaps, but Whonix and the application menu tool legitimately give disposables features that differ from their templates. A narrower comparison could avoid discarding those disposables unnecessarily.

5. Before merging a fix, I’d want separate tests for each kind of change, a stock baseline with the template unchanged, and evidence that Whonix and application menu defaults still allow reuse. For the tracker entry itself, I’d check that the linked working data supports the rejection, since the second run’s raw log is unavailable.

6. I would have skimmed these sentences:

   > Here `other-dvm` replaces the second template's lab name in the raw log.

   > On `main` (`d6f47cb4`), 70 unit tests passed.

   > On `release4.3` (`271eeb6a`), 48 passed and 1 was skipped.

   > The counts include tests for another finding fixed then.

   > Another test on the same boot recorded `ksm_run: 0` ([log][ksm]).

   > The log lists the files and their hashes.

   > One file and part of the log cover the [`qubes.FeaturesRequest` limit][fr] tested alongside this finding.

   > Host names in the logs and scripts are replaced with `<bare-metal-host>`, and the run folder is named `U7`.

7. There’s no “Testing and verification” fold in the rendered text. I’d open one if it contained the evidence for rejecting the patch. The visible table already explains the original bug and why the first test made the patch look successful.

## initialize-home-chown-and-nautilus-recent.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-2/cut-initialize-home-chown-and-nautilus-recent.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Both bugs are in qubes-core-agent-linux, and both stay in this tracker as small bugs. Neither showed a security impact or was sent upstream, and both are tagged `bug:low`." WITH "Both qubes-core-agent-linux bugs stay in this tracker as `bug:low`. Neither showed a security impact or was sent upstream."
- REPLACE "When a template switch changes the UID or GID of the user, `initialize_home` fixes the owner of the files in `/rw/home/<user>` at boot, as root." WITH "If a template switch changes the user's UID or GID, `initialize_home` fixes file ownership in `/rw/home/<user>` as root at boot."
- REPLACE "In the Recent view, the Nautilus actions that copy or move a file to another qube, or open it in a disposable, strip `file://` from its URI. They don't decode it, so a file named `My Report 2026.pdf` reaches them as `My%20Report%202026.pdf`." WITH "In Recent, the Nautilus actions for copying or moving files to another qube or opening them in a disposable strip `file://` without decoding the URI."
- REPLACE "The directory belonged to UID 1002 and contained a symlink to a root-owned file (0:0). The function changed the directory owner to UID 1000." WITH "The function changed the directory's owner from UID 1002 to 1000. It contained a symlink to a root-owned file (0:0)."
- DELETE "The source below shows that the actions strip the prefix."
- DELETE "- The ownership part needs both conditions above."
- REPLACE "The Nautilus bug affects only the Recent view on GNOME templates. Another contributor's open [qubes-core-agent-linux#684][684] also changes the disposable action." WITH "Another contributor's open [qubes-core-agent-linux#684][684] also changes the disposable action."
- REPLACE "The patch adds `-h` to both ownership calls, so they change the symlink itself and not its target. It also makes `xargs` skip the call when there is nothing to change." WITH "With `-h`, both ownership calls change the symlink rather than its target. `xargs` skips the call on empty input."
- REPLACE "In the three Nautilus actions it decodes the URI with GIO. In the disposable action it also passes `--` before the file name, so a name that starts with a dash isn't read as an option." WITH "All three Nautilus actions decode the URI with GIO. The disposable action passes `--` before the file name so leading dashes aren't read as options."
- REPLACE "Sections 01 to 03 belong to three other findings of the same audit, recorded on the [coverage page][coverage]." WITH "Sections 01 to 03 cover the audit's [other three findings][coverage]."
- REPLACE "The bare-metal run used the audit's own runner, which drives the other three findings too and is kept in the [working data][work]." WITH "The bare-metal run used the [audit runner][work] shared by all four findings."

### Reader

1. This records two low-priority bugs in `qubes-core-agent-linux`: incorrect ownership changes during home directory migration and incorrect file paths in Nautilus Recent. Both have proposed fixes, but neither showed a security impact or was submitted upstream.

2. Users switching between templates with different user or group IDs can have files outside their home directory change ownership through symlinks. The report says this matters in qubes without passwordless root. GNOME users can get incorrect paths when copying, moving or opening recent files whose names contain spaces or other encoded characters.

3. The patch makes both ownership calls operate on symlinks themselves and skips empty `xargs` calls. It uses GIO to decode file URIs in all three Nautilus actions and adds `--` before the disposable action's filename.

4. The ownership change prevents unintended changes to symlink targets. GIO converts encoded URIs into actual file paths. The `--` prevents filenames from being interpreted as options. The reason for combining these unrelated fixes is not stated.

5. I'd ask for separate patches, check the overlap with qubes-core-agent-linux#684, and request the two missing end-to-end tests: a real template switch with different IDs and all three Recent actions in a GNOME qube. I'd also ask whether the extra `xargs` and `--` changes address observed failures.

6. I would have skimmed or skipped these sentences:

   - “No result here depends on timing or memory accounting.”
   - “Sections 01 to 03 cover the audit's [other three findings][coverage].”
   - “The bare-metal run used the [audit runner][work] shared by all four findings.”
   - “The host name in the log is replaced with `<bare-metal-host>`.”
   - “Models used: finding, runs and patch by Gemini 4 Carbon.”
   - “Source review by Claude Opus 5.5.”
   - “Text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in the rendered text. I would open one if present because the distinction between testing individual functions and exercising the actual user workflows matters here. The visible Results and Not tested sections already make that distinction clear.
