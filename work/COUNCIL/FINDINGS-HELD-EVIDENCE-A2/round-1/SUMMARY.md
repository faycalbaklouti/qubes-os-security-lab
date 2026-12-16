# Council FINDINGS-HELD-EVIDENCE-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut held-findings-evidence-2026-12-12.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 54 s |
| reader held-findings-evidence-2026-12-12.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |
| cut harden-network-interfaces-ipv6-limits.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 64 s |
| reader harden-network-interfaces-ipv6-limits.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |
| cut preload-keeps-old-features.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 63 s |
| reader preload-keeps-old-features.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 56 s |
| cut initialize-home-chown-and-nautilus-recent.md: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 60 s |
| reader initialize-home-chown-and-nautilus-recent.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## held-findings-evidence-2026-12-12.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-1/cut-held-findings-evidence-2026-12-12.md` (17 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "None of the six findings that the [coverage page][coverage] held back on 12 December without a proof is a security issue." WITH "None of the six findings held without proof on the [coverage page][coverage] is a security issue."
- REPLACE "one is behaviour that the documentation describes" WITH "one is documented behaviour"
- DELETE "This page gives each finding its evidence, as far as it was kept, and its verdict."
- REPLACE "The findings come from four audits described on that page:" WITH "Four audits covered these areas:"
- REPLACE "Where the verifier corrected the first report, the verdict of the verifier stands here, and the record says so." WITH "The verdicts include the verifier's corrections, listed below."
- REPLACE "The tags are the proposal of the verifier, or of the finder where no verifier ran." WITH "The verifier proposed each tag, or the finder if no verifier ran."
- REPLACE "for problems that users report to come before bugs found by analysis" WITH "to prioritise user reports over bugs found by analysis"
- DELETE "`qvm-backup-restore --verify-only` checks a backup without restoring it."
- REPLACE "The finder ran both cases in a harness on 12 December, outside Qubes." WITH "The finder ran both cases in a harness on 12 December."
- REPLACE "A third reviewer, who prepared the submissions, then compared that log with the raw output of the run, and they didn't match." WITH "The submission reviewer found that the log didn't match the raw output."
- REPLACE "That log was never published, and nothing on this page comes from it." WITH "The log was neither published nor used here."
- REPLACE "The restore code hasn't changed since. No later commit touches the backup code, and on 16 December `main` was at `e0746d6f`." WITH "No later commit touched the backup code."
- REPLACE "The audit's [working data][work] keeps the notes of the finder with its harness and patch, the notes of the verifier with its patch, and the notes of the submission reviewer." WITH "The audit's [working data][work] contains all three reviewers' notes, the finder's harness and both patches."
- DELETE "Its code on `main` was the same on 16 December."
- REPLACE "The U8 audit reported two bugs in it:" WITH "U8 reported two bugs:"
- REPLACE "It also fixed a bug in the patch of the finder:" WITH "It also corrected the finder's patch:"
- REPLACE "The rest of what these four audits checked held up, and [table 2][table2] of the coverage page lists it. Two checks belong with the findings here:" WITH "[Table 2][table2] lists the other checks that held up. Two relate to these findings:"

### Reader

1. This records what the audit established about six findings held back on 12 December. It explains why they stayed in the tracker, which earlier claims were withdrawn, and how much evidence survives for each finding.

2. People using network hardening, preloaded disposables, backup verification, Split Browser, the in-place upgrade tool or template switching may encounter the behaviours listed in the table. The evidence varies: some were observed on real systems, while others were reported only from a harness. The effect of the Nautilus path bug on users is not stated.

3. It documents the findings, their corrected classifications, the versions checked and the available evidence. It makes no software changes.

4. The authors want readers to distinguish confirmed bugs from documented behaviour and claims that the available evidence doesn't support. They kept the findings in the tracker because maintainers asked them to prioritise problems reported by users.

5. I'd ask whether the opening claim that none is a security issue is stronger than the evidence warrants. I'd also ask why the backup hang is classified as documented behaviour alongside the passphrase limitation, and how the opening count of four small bugs relates to the five `bug:low` rows. I'd check that the linked records support the verdicts and clearly identify missing or withdrawn evidence.

6. I would have skimmed these sentences:

   > Four audits covered these areas: U6 on network qubes, U7 on policy and cross-component chains, U8 on Mirage, backups and split tools, and U12 on templates and contrib packages.

   > The verdicts include the verifier's corrections, listed below.

   > The submission reviewer also found the patch larger than a maintainer would want.

   > The terms follow the coverage page.

   > Models used: the U6 audit sessions ran on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro.

   > Claude Fable 5.2 found U7-02, and Gemini 4 Carbon found the U8 and U12 findings.

   > Verification by Gemini 4 Carbon for U7-02, by Gemini 4 Neon and Claude Opus 5.5 for U8, and by Claude Opus 5.5 for U12-04.

   > Submission review for U8 by Claude Opus 5.5.

   > The later audits that their records name made the reruns.

7. There is no “Testing and verification” fold in the rendered text. I'd open the linked evidence for the disputed classifications, particularly where the original log was withdrawn or the harness retained no output.

## harden-network-interfaces-ipv6-limits.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-1/cut-harden-network-interfaces-ipv6-limits.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Turning on the opt-in network hardening service of a net qube doesn't apply its two limits on IPv6 extension headers. The service is called `harden-network-interfaces`. It is meant to set `net.ipv6.max_hbh_length` and `net.ipv6.max_dst_opts_length` to 0." WITH "Enabling `harden-network-interfaces` in a net qube should set both IPv6 extension header limits to 0."
- REPLACE "This stays in the tracker as a `bug:low` record, and nothing was sent upstream." WITH "This remains a `bug:low` finding in the tracker only."
- REPLACE "No separate verifier checked the finding, but a later audit reran the check on bare metal and saw the same values." WITH "A later bare-metal audit found the same values, but there was no separate verification."
- REPLACE "The script `vif-route-qubes` [applies the file][vif] with prefix filters. The filters cover only the per-interface entries (`conf` and `neigh`) under IPv4 and IPv6." WITH "`vif-route-qubes` [applies the file][vif] only to per-interface IPv4 and IPv6 entries (`conf` and `neigh`) matching its prefix filters."
- REPLACE "The Debian run comes from a later audit of the Debian templates. Its raw log ([`net-run.log`][debian-log], lines 1250 to 1261) shows the service in `/run/qubes-service` and both limits at the default:" WITH "The later Debian template audit's [`net-run.log`][debian-log] (lines 1250 to 1261) shows the service in `/run/qubes-service` and both limits at the default:"
- REPLACE "The Fedora runs of 12 December used the scripts in [`scripts/`](scripts/), but their log files weren't kept. The report of the finder, in the audit's [working data][work], quotes these lines from the run in `sys-firewall`:" WITH "The 12 December Fedora runs used [`scripts/`](scripts/). Their logs weren't kept, but the finder's [report][work] quotes the `sys-firewall` run:"
- REPLACE "The report also describes a check in a container, over a pair of virtual network interfaces." WITH "The report also describes a container test with two virtual network interfaces."
- REPLACE "The run used a throwaway network namespace (`unshare -n`) in `sys-firewall`, so the settings of the qube itself stayed as they were." WITH "The test ran in a throwaway network namespace (`unshare -n`) in `sys-firewall`."
- REPLACE "On 14 December the later audit used Qubes OS 4.3.2 on bare metal with KSM off, and a firewall qube on a Debian 13 template." WITH "The 14 December audit used Qubes OS 4.3.2 on bare metal with KSM off and a Debian 13 firewall qube."
- DELETE "- [`qubes-core-agent-linux-harden-sysctl-ipv6-exthdr.patch`](qubes-core-agent-linux-harden-sysctl-ipv6-exthdr.patch): the patch."

### Reader

1. Enabling `harden-network-interfaces` leaves two IPv6 header limits at their kernel defaults. The proposed patch makes the service apply both limits, but the patched package hasn't been tested in a live net qube.

2. Users who enable the optional service get less hardening than the configuration promises. The net qube still accepts IPv6 packets addressed to itself with Hop-by-Hop or Destination Options headers. No security impact was demonstrated, and forwarded traffic wasn't tested.

3. The patch corrects the misspelled kernel setting and adds both settings to the prefixes passed to `systemd-sysctl`.

4. The existing filters select per-interface settings and skip both system-wide limits. Adding explicit prefixes lets the service apply the intended settings without applying the entire optional file.

5. Do we still want system-wide limits in a service that otherwise configures individual interfaces? I'd want a live test with the patched package, including ordinary IPv6 connectivity, forwarded traffic and multicast listener reports. I'd also ask what “no separate verification” means given the later bare-metal observation.

6. I would have skimmed these sentences:

   > Commit 42560df (January 2022) added the two lines, applied to the whole system.

   > Commit cae4590 (October 2022) moved them into the optional file behind the prefix filter.

   > The misspelling dates from the first commit, so `max_hbh_length` was never set.

   > No result here depends on timing or memory accounting.

   > Models used: the network qube audit of 12 December ran in seven sessions on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro.

   > The patch dates from its last session, run by Claude Opus 5.5.

   > The later template audit, whose record lists its models, made the Debian rerun.

   > Text by Claude Opus 5.5, text review by GPT 6.3 Astra.

   > Written with AI assistance.

7. Yes, to distinguish what was verified on a live system from what was tested in isolation. There's no “Testing and verification” fold in this rendering. The visible results and “Not tested” section already make that distinction clear.

## preload-keeps-old-features.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-1/cut-preload-keeps-old-features.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "With preloading on, Qubes OS keeps one or two disposables started and paused." WITH "Preloading keeps one or two disposables paused."
- REPLACE "If you change a feature of their disposable template, or its `default_dispvm`, the waiting disposable isn't replaced. The next disposable you open is that old one, with the old settings." WITH "If you change a template feature or `default_dispvm`, the next request still gets the waiting disposable with its old settings."
- REPLACE "A second run rejected the patch tested with it, so this stays in the tracker as a `bug:low` record. Nothing was sent upstream." WITH "A second run ruled out the patch, so this remains a tracker-only `bug:low` finding."
- REPLACE "The test changed a disposable template while one of its disposables was waiting. It set `default_dispvm` to none. It also removed the feature `service.u7-old` and added `service.u7-new`." WITH "While a disposable waited, the test set the template's `default_dispvm` to none. It replaced `service.u7-old` with `service.u7-new`."
- REPLACE "In these lines, `other-dvm` stands for the second test template, which the raw log names by its lab name." WITH "Here `other-dvm` replaces the second template's lab name in the raw log."
- REPLACE "Its last step failed with a qubesd connection error, because qubesd was restarted on the shared host at that moment." WITH "A qubesd restart on the shared host caused a connection error in the last step."
- REPLACE "On `main` (`fb2b66d8`, 16 December) the code is the same as in 4.3.53 where it matters:" WITH "The relevant code matches 4.3.53 on `main` (`fb2b66d8`, 16 December):"
- REPLACE "`default_dispvm` is on the [list of properties][ignored] that this comparison skips, so a value set on the template is never compared." WITH "The comparison [skips][ignored] the template's `default_dispvm`."
- REPLACE "The disposable template [refreshes its waiting disposables][propchanged] 30 seconds after a property change. Nothing does that after a feature change." WITH "The template [refreshes waiting disposables][propchanged] 30 seconds after a property change, but not after a feature change."
- REPLACE "## The tested patch, and why it was rejected" WITH "## Why the patch was rejected"
- REPLACE "The patch compares the feature sets, without the features that only track preloading." WITH "The patch compares all features except those that only track preloading."
- DELETE "With it, the run above got a new disposable with the new settings."
- REPLACE "Its unit tests passed: 70 on `main` and 48 on `release4.3`, where 1 more was skipped. The two branches were at `d6f47cb4` and `271eeb6a`." WITH "On `main` (`d6f47cb4`), 70 unit tests passed. On `release4.3` (`271eeb6a`), 48 passed and 1 was skipped."
- REPLACE "These counts include the tests of another finding fixed in the same run. The runs of the new tests without the fix weren't kept." WITH "The counts include tests for another finding fixed in the same run. Results for the new tests without the fix weren't kept."
- REPLACE "Each request would then throw away the waiting disposable and start a new one, so preloading would quietly stop working for that template." WITH "Each request would discard the waiting disposable and start a new one, defeating preloading for that template."
- REPLACE "The raw log of that run isn't available. Its verdict record, in the audit's [working data][work], quotes the decisive lines." WITH "The raw log is unavailable. The [verdict record][work] quotes the decisive lines."
- REPLACE "The `rpm -V` lines at the start and the end of the log are the same, and were there before this run." WITH "The same `rpm -V` output appeared before and after the run."
- REPLACE "The second run used KVM with KSM on at its host." WITH "The KVM host had KSM on for the second run."
- REPLACE "A call made through the stale `default_dispvm`. The log shows the old value, which is what the policy reads." WITH "A call through the stale `default_dispvm`. The log shows the old value that policy reads."

### Reader

1. This documents a bug where preloaded disposables retain settings their template no longer has. The proposed patch fixed the example but broke preloading for some templates, so the finding remains in the tracker.

2. Users who change a disposable template's features or `default_dispvm` while preloading is enabled can get a disposable with the old settings. Only disposables already waiting are affected. The change originates in dom0.

3. The rejected patch compares all features except those used to track preloading, checks the expected `default_dispvm`, and refreshes waiting disposables after feature changes. No fix is being proposed for merge.

4. The existing checks overlook most features and explicitly skip `default_dispvm`. Comparing everything proved too broad because Whonix and the application menu tool legitimately give disposables features their templates lack.

5. I'd check whether changing a feature alone and changing `default_dispvm` alone each reproduce the problem. I'd also check the verdict record for the two regressions, since the raw log is unavailable. Before accepting a narrower fix, I'd want evidence that unchanged Whonix and application menu configurations still reuse waiting disposables.

6. I would have skimmed these sentences:

   - “It was confirmed on bare metal on 12 December 2026.”
   - “Here `other-dvm` replaces the second template's lab name in the raw log.”
   - “An earlier run with the stock files gave the same result ([`logs/f2-before.log`](logs/f2-before.log)).”
   - “On `main` (`d6f47cb4`), 70 unit tests passed.”
   - “On `release4.3` (`271eeb6a`), 48 passed and 1 was skipped.”
   - “The counts include tests for another finding fixed in the same run.”
   - “Another test on the same boot recorded `ksm_run: 0` ([log][ksm]).”
   - “The log lists the files and their hashes.”
   - “One of the files belongs to another finding tested in the same window, the [`qubes.FeaturesRequest` limit][fr], whose lines are in the same log.”
   - “The same `rpm -V` output appeared before and after the run.”
   - “The KVM host had KSM on for the second run.”
   - “No result here depends on timing or memory accounting.”
   - “Host names in the logs and scripts are replaced with `<bare-metal-host>`, and the run folder is named `U7`.”
   - “Models used: finding, bare-metal runs and patch by Claude Fable 5.2.”
   - “Second run and review by Gemini 4 Carbon.”
   - “Text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in this rendering. The results and traces are already visible. I'd open the linked verdict record instead, because the regression evidence is what determines whether the patch should stay rejected.

## initialize-home-chown-and-nautilus-recent.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-1/cut-initialize-home-chown-and-nautilus-recent.md` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Two small bugs in qubes-core-agent-linux were found together on 12 December 2026. Neither has a security impact shown, and neither was sent upstream. They stay in the tracker as `bug:low` records." WITH "Both qubes-core-agent-linux bugs remain in the tracker as `bug:low`. Neither showed a security impact or was sent upstream."
- REPLACE "Its two ownership calls lack `-h`, so for a symlink they change the owner of the file the link points to." WITH "Without `-h`, both ownership calls change the owner of the symlink target."
- REPLACE "The Nautilus actions that copy or move a file to another qube, or open it in a disposable, get the path of a file picked in the Recent view by cutting `file://` off its URI." WITH "In Recent, the Nautilus actions for copying or moving files to another qube or opening them in a disposable strip `file://` from the URI."
- REPLACE "The first bug matters only when two things hold. The template switch has to change the UID or GID, and switches between Qubes-built templates don't, since they all use 1000. The qube also has to lack passwordless root, which default qubes have." WITH "The first bug matters only if the template switch changes the UID or GID and the qube lacks passwordless root. Qubes-built templates all use 1000, and default qubes have passwordless root."
- REPLACE "The second bug is a functional one, on GNOME templates only." WITH "The second is a functional bug limited to GNOME templates."
- REPLACE "The finder ran the shipped `initialize_home` in a throwaway `fedora-44-xfce` qube on bare metal. It didn't switch templates. Instead it built a home folder in a temporary directory, owned by the old UID 1002 and holding a symlink to a file owned by root (0:0). Then it let the function move the folder to UID 1000." WITH "The bare-metal test ran `initialize_home` on a temporary home directory instead of switching templates. The directory belonged to UID 1002 and contained a symlink to a root-owned file (0:0). The function changed the directory owner to UID 1000."
- REPLACE "The file the symlink points to" WITH "Symlink target"
- REPLACE "The symlink itself" WITH "Symlink"
- REPLACE "The last two lines don't come from Nautilus. They only show what cutting the prefix and decoding give for one sample URI. That the actions cut the URI comes from their source, which is unchanged on `main` (below)." WITH "The last two lines compare prefix removal and decoding on one sample URI, not a Nautilus run. The source below shows that the actions strip the prefix."
- REPLACE "The [test script](scripts/test_homemig_and_nautilus.py) in this folder, run outside Qubes, gave the same results" WITH "The [test script](scripts/test_homemig_and_nautilus.py) gave the same results outside Qubes"
- REPLACE "The separate verifier didn't rerun the tests and judged both bugs on the source:" WITH "The verifier reviewed the source without rerunning the tests:"
- DELETE "The run used a temporary directory, not a real template switch."
- REPLACE "The Nautilus part is real, but only for the Recent view on GNOME templates." WITH "The Nautilus bug affects only Recent on GNOME templates."
- REPLACE "The open [qubes-core-agent-linux#684][684] of another contributor also changes the disposable action." WITH "Another contributor's open [qubes-core-agent-linux#684][684] also changes the disposable action."
- REPLACE "Adding `-h` to the two ownership calls would be the obvious small hardening." WITH "Adding `-h` to both ownership calls would be a small hardening."
- DELETE "As the verifier said, a fix for either problem should stand alone."
- REPLACE "The test ran as root in that qube, once with the shipped `/usr/lib/qubes/init/functions` and once with a patched copy." WITH "The test ran as root with the shipped `/usr/lib/qubes/init/functions` and a patched copy."
- REPLACE "the test script of the run outside Qubes." WITH "the test script run outside Qubes."

### Reader

1. This records two low-priority bugs in the Qubes Linux agent: ownership changes that follow symlinks and Nautilus actions that mishandle filenames in Recent. Neither has demonstrated security impact, and neither was submitted upstream.

2. Users who switch to a template with a different UID or GID can end up owning files that symlinks in their home directory point to. The text says this matters only in qubes without passwordless root. GNOME users copying, moving or opening files from Recent can get an encoded filename instead of the actual path.

3. The patch adds `-h` to both ownership calls so they change the symlink itself rather than its target. It also skips empty `xargs` input, uses GIO to decode URIs in all three Nautilus actions and adds `--` before the disposable action's filename.

4. `-h` prevents ownership changes from reaching the target, and GIO converts the URI into the actual filesystem path. The reasons for the `xargs` and `--` changes are not stated.

5. I'd ask for separate patches, a real template switch and a test of all three actions in Nautilus Recent on GNOME. I'd check the overlap with PR #684. I'd also correct “leave symlinks alone”: the table shows that the patch changes the symlink's ownership and leaves its target alone.

6. I would have skimmed these sentences:

   - “The source below shows that the actions strip the prefix.”
   - “The ownership part needs both conditions above.”
   - “The Nautilus bug affects only Recent on GNOME templates.”
   - “No result here depends on timing or memory accounting.”
   - “Sections 01 to 03 belong to three other findings of the same audit, recorded on the [coverage page][coverage].”
   - “The host name in the log is replaced with `<bare-metal-host>`.”
   - “Models used: finding, runs and patch by Gemini 4 Carbon.”
   - “Source review by Claude Opus 5.5.”
   - “Text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. The visible Results and Not tested sections already tell me what the tests establish and which real workflows remain untested.
