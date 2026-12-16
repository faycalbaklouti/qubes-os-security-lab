# Council FINDINGS-HELD-EVIDENCE-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut held-findings-evidence-2026-12-12.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 50 s |
| reader held-findings-evidence-2026-12-12.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut harden-network-interfaces-ipv6-limits.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 48 s |
| reader harden-network-interfaces-ipv6-limits.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |
| cut preload-keeps-old-features.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 41 s |
| reader preload-keeps-old-features.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut initialize-home-chown-and-nautilus-recent.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 37 s |
| reader initialize-home-chown-and-nautilus-recent.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## held-findings-evidence-2026-12-12.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-3/cut-held-findings-evidence-2026-12-12.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "None of the six findings held without proof on the [coverage page][coverage] showed a security impact." WITH "None of the six findings held without proof on the [coverage page][coverage] showed security impact."
- REPLACE "The sixth, U8-03, is documented design, apart from a reported hang of the kind that an open issue already tracks." WITH "U8-03 is documented design except for a reported hang like one already tracked."
- REPLACE "The corrections of the verifier take precedence over the first reports and are listed below." WITH "The verifier's corrections take precedence over the first reports."
- REPLACE "The verifier proposed each tag, or the finder where no verifier ran." WITH "The verifier proposed each tag, otherwise the finder did."
- REPLACE "Nothing went upstream: the Qubes maintainers [asked][devel] to prioritize user reports over bugs found by analysis, and the symlink part of U8-03 is documented design." WITH "Nothing went upstream: Qubes maintainers [asked][devel] to prioritize user reports over bugs found by analysis, and the U8-03 symlink behavior is documented."
- REPLACE "The only effect seen is that a net qube accepts packets with two kinds of IPv6 extension header addressed to itself." WITH "The only observed effect was a net qube accepting packets addressed to itself with two kinds of IPv6 extension header."
- DELETE "See [below](#u8-03-verifying-a-crafted-backup)."
- REPLACE "The submission reviewer found discrepancies between that log and the raw output of its run." WITH "The submission reviewer found discrepancies between the log and raw output."
- REPLACE "A test build of qubes-core-admin-client from other work was installed instead of the stock package, a failed run was left out, and one restore result was reported wrongly." WITH "An unrelated test build of qubes-core-admin-client replaced the stock package, the log omitted a failed run and misreported one restore result."
- REPLACE "The log remains unpublished and unused here. Nobody reran the test." WITH "The log is unpublished and unused here. Nobody reran the test."
- REPLACE "The audit's [working data][work] holds the notes of the finder, the verifier and the submission reviewer, with the harness and both patches." WITH "The audit's [working data][work] includes all three reviewers' notes, the harness and both patches."
- REPLACE "The finder ran both with the real scripts in a simulated dom0 and qube, and the harness left no output file." WITH "The finder ran both real scripts in a simulated dom0 and qube. The harness left no output file."
- REPLACE "The verifier confirmed the code and downgraded the first bug to `bug:low`, because default qubes give the user passwordless root." WITH "The verifier confirmed the code and downgraded the first bug to `bug:low` because default qubes have passwordless root."
- REPLACE "U8-03: the live log of the verifier was withdrawn, and its `sec:mid` proposal wasn't taken up." WITH "U8-03: the verifier's live log was withdrawn and its `sec:mid` proposal rejected."
- REPLACE "U12-04: the finder called its run live. It did run in a live qube, but on a temporary directory, not through a template switch." WITH "U12-04: the finder reported a live run. It used a temporary directory in a live qube, not a template switch."
- REPLACE "The U8 verifier mostly used the model family of the finder. The submission reviewer used another family and was the independent check." WITH "The U8 verifier mostly used the finder's model family. The submission reviewer provided an independent check using another family."
- REPLACE "As on the coverage page, both environments ran Qubes OS 4.3.2." WITH "Both environments ran Qubes OS 4.3.2."
- REPLACE "Bare metal had KSM off in dom0, and KVM means a KVM virtual machine with KSM on at the host." WITH "KSM was off in bare-metal dom0 and on at the KVM host."
- REPLACE "[Table 2][table2] of the coverage page lists the other checks that held up. Two relate to these findings:" WITH "Two checks in [Table 2][table2] of the coverage page relate to these findings:"
- REPLACE "The raw log is unavailable, but the [working data][work] quotes the results of the verifier." WITH "The raw log is unavailable, but the [working data][work] quotes the verifier's results."

### Reader

1. This page records the evidence for six findings held back on 12 December. Five are minor bugs, and the sixth concerns documented backup behavior and a reported hang. None demonstrated a security impact.

2. Network qubes can miss two IPv6 limits, preloaded disposables can retain outdated settings, and backup verification can hang. Split Browser users can inherit unwanted bookmarks, upgrades can fail, and template users can encounter ownership or file-opening problems. The evidence varies by finding.

3. The change documents what was tested, corrects the original reports, and links the available evidence. It makes no software changes.

4. The evidence doesn't support security claims, and maintainers asked contributors to prioritize bugs reported by users. Keeping these findings in the tracker preserves the results without opening upstream issues.

5. I'd check that the linked records support each verdict. I'd also ask why the findings table presents the backup hang as established when the harness saved no output and the live log was withdrawn. The statement that verifier corrections take precedence also needs qualification: the submission reviewer overruled the verifier on U8-03.

6. I would have skipped these sentences:

   > The findings come from four audits: U6 on network qubes, U7 on policy and cross-component chains, U8 on Mirage, backups and split tools, and U12 on templates and contrib packages.

   > U7-02: the verifier confirmed the bug and rejected the patch, as its record describes.

   > U8-03: the verifier's live log was withdrawn and its `sec:mid` proposal rejected.

   > U8-06: the finder rated it a user-to-root issue, and the verifier downgraded it.

   > The later audits that their records name made the reruns.

7. There's no collapsed “Testing and verification” section. I'd read the visible “What was audited” table and follow the individual proof links where the verdict depends on how the test ran.

## harden-network-interfaces-ipv6-limits.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-3/cut-harden-network-interfaces-ipv6-limits.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Turning on the opt-in network hardening service of a net qube leaves both of its IPv6 extension header limits at the kernel default of 2147483647 instead of 0." WITH "Enabling network hardening in a net qube leaves both IPv6 extension header limits at the kernel default of 2147483647 instead of 0."
- REPLACE "So the net qube accepts IPv6 packets with Hop-by-Hop or Destination Options headers addressed to itself." WITH "The qube therefore accepts packets addressed to it with Hop-by-Hop or Destination Options headers."
- REPLACE "The service, `harden-network-interfaces`, is off by default, and the only effect seen is on packets addressed to the net qube itself." WITH "The service is off by default. Only packets addressed to the net qube showed any effect."
- REPLACE "This remains a `bug:low` finding in the tracker only." WITH "This remains `bug:low` in the tracker only."
- REPLACE "Both limits are in an optional sysctl file of qubes-core-agent-linux, `network/81-qubes.conf.optional`." WITH "Both limits are in qubes-core-agent-linux's optional sysctl file `network/81-qubes.conf.optional`."
- REPLACE "Commit 42560df (January 2022) added both lines system-wide. Commit cae4590 (October 2022) moved them into the optional file, behind the prefix filter. The misspelling dates from the first commit, so `max_hbh_length` was never set." WITH "42560df (January 2022) added both lines system-wide, with the typo that kept `max_hbh_length` from ever being set. cae4590 (October 2022) moved them behind the prefix filter in the optional file."
- REPLACE "The Debian audit's [`net-run.log`][debian-log] (lines 1250 to 1261) shows the service in `/run/qubes-service` and both limits at their defaults:" WITH "The Debian audit's [`net-run.log`][debian-log] shows the service in `/run/qubes-service` and both limits at their defaults:"
- REPLACE "The logs weren't kept, but the finder's report in the [working data][work] quotes the `sys-firewall` run:" WITH "The logs weren't kept. The [finder's report][work] quotes the `sys-firewall` run:"
- REPLACE "The output of the first command lists `harden-network-interfaces` when the service is on." WITH "The first command lists `harden-network-interfaces` when the service is on."
- REPLACE "The 12 December tests used Qubes OS 4.3.2 in KVM with host KSM on. The test ran in a throwaway network namespace (`unshare -n`) in `sys-firewall`." WITH "On 12 December, the `sys-firewall` test ran in a throwaway network namespace (`unshare -n`) on Qubes OS 4.3.2 in KVM with host KSM on."
- REPLACE "The 14 December audit used Qubes OS 4.3.2 on bare metal with KSM off and a Debian 13 firewall qube. Its [record][debian] lists the versions." WITH "The [14 December audit][debian] lists versions for the Debian 13 firewall qube on Qubes OS 4.3.2, bare metal, KSM off."
- REPLACE "If these system-wide limits are no longer wanted, the file could drop both lines instead." WITH "If these system-wide limits are no longer wanted, drop both lines instead."
- REPLACE "Forwarded traffic. Every check sent packets to the net qube itself." WITH "Forwarded traffic. All test packets targeted the net qube itself."

### Reader

1. The optional network hardening service leaves two IPv6 header limits at their kernel defaults. The proposed patch corrects a misspelled setting and makes the network script apply both limits.

2. Users who enable `harden-network-interfaces` in a net qube don't get the intended restrictions on IPv6 Hop-by-Hop and Destination Options headers. The observed effect is limited to packets addressed to the net qube itself. No security impact was demonstrated.

3. The patch corrects `max_hbh_opts_length` to `max_hbh_length` and adds both settings to the prefixes passed to `systemd-sysctl`, allowing it to set both limits to zero.

4. The existing filter selects only per-interface settings, but these two settings apply system-wide. Adding their specific prefixes keeps the existing filter and makes the intended settings take effect. Whether system-wide restrictions are still desirable remains open.

5. I'd ask whether the restrictions should apply to every interface in the net qube, including its upstream interface. I'd want a test of the packaged change with the service enabled, covering normal IPv6 connectivity, forwarded traffic and multicast listener reports. I'd also ask for retained before-and-after logs and independent verification.

6. I would have skimmed the commit history, the KSM qualification and the model credits:

   > 42560df (January 2022) added both lines system-wide, with the typo that kept `max_hbh_length` from ever being set.

   > cae4590 (October 2022) moved them behind the prefix filter in the optional file.

   > No result here depends on timing or memory accounting.

   > Models used: the network qube audit of 12 December ran in seven sessions on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro.

   > The patch dates from its last session, run by Claude Opus 5.5.

   > The later template audit, whose record lists its models, made the Debian rerun.

   > Text by Claude Opus 5.5, text review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There’s no collapsed “Testing and verification” section in this rendering. I would open one if present, particularly to distinguish what was demonstrated on a live firewall qube from what was tested only in a network namespace or container.

## preload-keeps-old-features.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-3/cut-preload-keeps-old-features.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If you change a template feature or `default_dispvm`, the next request still gets the waiting disposable with the old settings." WITH "After a template feature or `default_dispvm` changes, the next request still gets the old settings."
- REPLACE "It was confirmed on bare metal on 12 December 2026." WITH "Confirmed on bare metal on 12 December 2026."
- REPLACE "A second run rejected the tested patch, so this remains a tracker-only `bug:low` finding." WITH "A second run ruled out the patch, so this stays in the tracker as `bug:low`."
- REPLACE "Forty seconds later it requested a disposable, as `qvm-run --dispvm` does." WITH "After 40 s it requested a disposable as `qvm-run --dispvm` does."
- REPLACE "The QubesDB inside each disposable agrees with dom0." WITH "Each disposable's QubesDB agrees with dom0."
- REPLACE "It checks only one feature, `ephemeral-storage`." WITH "The only feature it checks is `ephemeral-storage`."
- REPLACE "The patch compares all features except the ones that track preloading." WITH "The patch compares all features except those that track preloading."
- REPLACE "The counts include tests for another finding fixed in the same run." WITH "These counts include tests for another fix in the same run."
- REPLACE "On 12 December, a second run in KVM on Qubes OS 4.3.2 showed why some waiting disposables always look outdated under this comparison:" WITH "A second run on Qubes OS 4.3.2 in KVM on 12 December showed why the patch always treats some waiting disposables as outdated:"
- REPLACE "Whonix: after a user unsets `gui-events-max-delay` on a Whonix disposable template, the Whonix extension still sets it to 100 on each new disposable." WITH "Whonix: if a user unsets `gui-events-max-delay` on the disposable template, the extension still sets it to 100 on each new disposable."
- REPLACE "Each request would discard the waiting disposable and start a new one, so preloading would stop working for that template." WITH "Each request would discard the waiting disposable and start a new one, defeating preloading for that template."
- REPLACE "The raw log is unavailable. The verdict in the [working data][work] quotes the decisive lines." WITH "The raw log is unavailable, but the [working data][work] quotes the decisive lines."
- REPLACE "The patched run swapped three Python files of the installed package, restarted qubesd and then put the stock files back." WITH "The patched run replaced three installed Python files, restarted qubesd and restored the stock files."
- REPLACE "A feature change alone, or a `default_dispvm` change alone." WITH "A change to either a feature or `default_dispvm` alone."
- DELETE "- [`scripts/`](scripts/): the test scripts."

### Reader

1. A preloaded disposable can retain settings that an administrator has since changed on its template. The proposed patch fixed the example tested, but it also discarded valid preloaded disposables in common configurations, so the fix was rejected.

2. Users who request a disposable after an administrator changes its template can get the old service features or `default_dispvm` value. Only disposables already waiting when the change occurs are affected.

3. The rejected patch compares all features except those used to manage preloading, checks the expected `default_dispvm` value, and refreshes waiting disposables after feature changes. No replacement fix is proposed for merging.

4. The existing checks overlook most features and explicitly skip `default_dispvm`. Comparing all features proved too broad because Whonix and the application menu tool legitimately give disposables features that differ from their template.

5. Before merging the report, I'd ask whether changing either setting alone reproduces the problem, since the opening claims both cases but the test changed them together. Before accepting a fix, I'd want evidence that unchanged Whonix and application menu configurations still reuse waiting disposables.

6. I would have skimmed or skipped these sentences:

   - “An earlier stock run gave the same result ([`logs/f2-before.log`](logs/f2-before.log)).”
   - “A qubesd restart on the shared host caused a connection error in its last step.”
   - “On `main` (`d6f47cb4`), 70 unit tests passed.”
   - “On `release4.3` (`271eeb6a`), 48 passed and 1 was skipped.”
   - “These counts include tests for another fix in the same run.”
   - “Another test on the same boot recorded `ksm_run: 0` ([log][ksm]).”
   - “One file and part of the log cover the [`qubes.FeaturesRequest` limit][fr] tested alongside this finding.”
   - “Host names in the logs and scripts are replaced with `<bare-metal-host>`, and the run folder is named `U7`.”

7. There is no collapsed “Testing and verification” section in the rendered text. I would open one to inspect the evidence for rejecting the patch. The results table already makes the original problem clear.

## initialize-home-chown-and-nautilus-recent.md

Cut text: `/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-3/cut-initialize-home-chown-and-nautilus-recent.md` (9 cuts applied, 0 not found in the text).

### Cuts

- DELETE " as small bugs"
- REPLACE "If a template switch changes the UID or GID of the user" WITH "If a template switch changes the user's UID or GID"
- DELETE "The function moved its owner to UID 1000."
- REPLACE "The last two lines compare prefix removal and decoding on one sample URI, not a Nautilus run." WITH "The last two lines compare prefix removal and decoding on one URI, without running Nautilus."
- REPLACE "The verifier reviewed the source without rerunning the tests:" WITH "The verifier read the source but didn't rerun the tests:"
- REPLACE "Both are unchanged on `main` (`573c5c05`, 16 December)." WITH "On `main` (`573c5c05`, 16 December):"
- REPLACE "No result here depends on timing or memory accounting." WITH "No result depends on timing or memory accounting."
- REPLACE "the same checks run outside Qubes." WITH "the same checks outside Qubes."
- DELETE ": the patch"

### Reader

1. This documents two low-priority bugs in the Linux qube agent: incorrect ownership changes through symlinks and incorrectly decoded file paths in Nautilus. Both have proposed fixes and limited test evidence, but neither has demonstrated security impact or been submitted upstream.

2. Users who switch templates and change their UID or GID can have the ownership of a symlink target changed instead of the link itself. The report says this matters only in qubes without passwordless root. GNOME users selecting files from Recent can pass an incorrect path to the copy, move or disposable actions when the filename contains URI-encoded characters.

3. The patch makes both ownership calls operate on symlinks themselves, skips empty `xargs` input and uses GIO to decode URIs in all three Nautilus actions. It also prevents the disposable action from interpreting a filename as an option.

4. `-h` changes ownership of the link without touching its target. GIO converts the URI into the actual filesystem path, including spaces that prefix removal leaves encoded. The `--` separator protects filenames beginning with a dash.

5. I'd ask for separate patches and check the overlap with qubes-core-agent-linux#684. I'd also want a real template switch that changes the UID or GID and a test of all three actions from Nautilus Recent in a GNOME qube. The existing tests establish the underlying behavior but don't exercise either complete workflow.

6. I would have skimmed or skipped these sentences:

   - “The verifier read the source but didn't rerun the tests:”
   - “Adding `-h` to both ownership calls would be a small hardening.”
   - “12 December: Qubes OS 4.3.2 on bare metal with KSM off (`ksm_run: 0` in the log), Xen 4.19.6 and dom0 kernel `6.18.66-2.qubes`.”
   - “No result depends on timing or memory accounting.”
   - “Sections 01 to 03 cover the audit's other three findings.”
   - “The bare-metal run used the audit's own runner, shared by all four findings and kept in the working data.”
   - “The host name in the log is replaced with `<bare-metal-host>`.”
   - “Models used: finding, runs and patch by Gemini 4 Carbon.”
   - “Source review by Claude Opus 5.5.”
   - “Text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in this rendering. I would open one if present, primarily to check whether the tests exercised the actual template switch and Nautilus interface. The visible Result and Not tested sections already answer both questions.
