# Responses, council round 3 (prose), FINDINGS-EXP-U40

Author of the revision: Claude Opus 5.5 (direct route, then the ai-gateway route of the same model after a provider failure at about 12:00 UTC). Critics with a valid answer: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (spare). The Claude Fable 5.2 slot ended without `agent_end` and wrote no critique; it is not counted as a review. Each point was checked against the raw logs in docs.patch or the upstream source before it was answered. `git diff --shortstat`: 41,664 added lines before the round, 41,670 after; all of the difference is in the eight pages.

## GPT 6.3 Astra, blocking

1. "The request went to an unmapped window of 1x1 pixels while the main window wasn't mapped yet" joins two runs. **Fixed.** instrumented-run.log lines 108-125 list only `0xa00002 1x1` and the request, with no mapping state; visible-window-close.log lines 107-112 give the mapping states in another test. The audit page now says the helper "sent the request to a 1x1 window", that the main window showed up only in the next listing, and that "another test of the second run found both windows of GNOME Software unmapped at first". The plugin README names the two tests separately ("In its test with three conditions..." and "In another test...").
2. "Its helper found no window there in 300 seconds." **Fixed.** flatpak_tst.py prints `i*5` after the loop, so 300 means the last poll, whether or not it found a window. The README now says the plugin logged its exit message about 96 seconds after it was loaded (13:53:34 and 13:55:10 in test-fp-f44g.log), that the loop ended after 300 seconds, and that the log doesn't show whether the helper found a window or what hid it.
3. Network result stated more broadly than measured. **Fixed.** Title: "The Debian agent package turns on an IPv6 option that the Fedora package leaves out". The lead names the option, says what it tells the kernel, and gives the measured values (1 on Debian 13, 0 on Fedora 44). The audit row says the Debian agent package turns the option on and the Fedora package doesn't. The packaging statement rests on the Makefile `install-deb` target (lines 272-274), the spec's `make install-vm` (line 490), and the Arch PKGBUILD's `install-corevm` and `install-netvm` (lines 105 and 189), none of which install the file.
4. The handler table silently picks gio. **Fixed.** Every cell in the table matches `gio_default` in the five mime.tsv files (checked row by row). The comparison README now says the table shows the defaults that gio reports and that the inventories also record `xdg-mime`, which differs for some files. The audit row says "in the GNOME template, gio names a text editor for desktop entries".
5. `qubes-sync-time` sentence wider than the listings. **Fixed.** net-run.log has 8 `systemctl --failed` listings plus the two stock walks, and all 11 failed-unit lines name `qubes-sync-time`. The sentence now reads "Every list of failed units in the log names `qubes-sync-time`, also the lists of the two stock firewall qubes."
6. Timing statements incomplete. **Fixed.** The audit page now names three timing-dependent observations: the refuted claim, the inconclusive traffic test, and the Fedora Flatpak timeout. The comparison README excludes the inconclusive traffic test, its start times and the steps that timed out.

## GPT 6.3 Astra, non-blocking

- "A copy checks every name twice against the same table": **fixed** ("The sending qube checks each name against its own table ... The receiving qube checks the name again against its own table, unless ...").
- Version of `libqubes-pure0`: **fixed** ("Apart from the senders with a rebuilt library below, ..."); copy-runs-bare-metal.log shows 4.4.0 in the rebuilt senders.
- "the plugin logged nothing": **fixed** ("The excerpt of its log shows GNOME Software loading the plugin, but no message from the close handler"; test-fp-d13.log step 8).
- Empty unit-file lists: **fixed**; units-all.txt is empty for `debian-13` and `fedora-44-minimal`, and the README now says so while noting that their running and failed units were recorded.
- Comparison lead: **fixed** ("The text files that both Qubes agent packages ship are the same on Debian and on Fedora, except for 86 scripts whose interpreter lines differ.").
- "in 60 seconds", "in 8 seconds": **fixed**. req-stock.pcap.txt has forbidden packets from 13:44:58.98 to 13:45:59.37, now "about a minute"; net-run.log shows two 8-second sends, now "each client sent for 8 seconds, one after the other".
- "The two fixes that were rerun": **fixed** ("The change of qubes-core-agent-linux#715 and an alternative to the proposed firewall fix also work on Debian 13").
- Reruns setup and names sentences: **fixed** ("The live tests of the first run used ..."; "The logs of the first run show them with the prefix `test-`, and the log of the second run with `check-`").
- Menu README lead: **fixed** ("A single desktop entry file with invalid UTF-8 stops the automatic menu updates of its qube.").
- Flatpak README dom0 sentences: **fixed** ("The two main logs don't show which entries dom0 created"; the menu sentence now says no file of qubes-core-agent-linux at `release4.3` mentions Flatpak and links the dpkg trigger (`qubes-core-agent.postinst` lines 218-221) and the DNF5 action (`qubes-post-update.actions` line 4), the hooks that run `qubes.PostInstall`; Fedora 44 carries `libdnf5-plugin-actions` and the spec builds the DNF4 plugin only below Fedora 41).
- Comparison scripts need the original layout: **fixed**; the README now gives the layout that the `INV` line of `difftables.py` expects and how it maps to `inventory/`.
- Editorial decisions: **agreed**, unchanged.

## Gemini 4 Neon, blocking

1. Timing and KSM caveats contradict each other across pages. **Fixed**, same change as Astra 6; the comparison README also excludes the steps that timed out (vchan timeouts in openinvm-debian-13-minimal.log and pipeline-fedora-44-xfce.log).

## Gemini 4 Neon, non-blocking

- Audit page: "repeated the close request the same way" is compressed. **Fixed** ("The second run repeated that window selection with a helper of its own ... The log of the first run doesn't record which window its helper hit.").
- Menu table header. **Fixed.** receive.py at `992d022c` lines 145-150 decodes the pulled lines as ASCII and skips non-ASCII ones ("simply ignore non-ASCII lines"). The header is now "A line that doesn't decode", the qube row reads the input "as UTF-8 text", and the dom0 row says a line is skipped "also when it is valid UTF-8 that isn't ASCII".
- W3 light verbs: **fixed** ("were tested live", "The log doesn't repeat that check after ...", "The record of that bug tests hostile values separately").
- S2 subjects: **fixed** ("A GitHub search found no report of ... in the Qubes issue tracker or repositories" on the audit page and the four finding READMEs; "The Debian 13 Xfce and GNOME templates have no AppArmor profile for a Qubes tool").
- Narration of checking passes on the audit page: **fixed**; the sentence now states only that the two package comparisons ran later the same day, on the published packages and repository indices. The attribution stays in the `Models used:` line.
- Names tables: **fixed**; the reruns table now has a row for `test-d13x-fix` (the clone with the `Requires=` drop-in, net-run.log line 1122) and the four `test-d13x-pr*` clones, and the comparison README names `test-usrc` and `H1` from the run notes with links to the records that explain them.
- Author versus committer dates: **fixed**; the column is now "Authored" with the author dates from `git log` (26 September 2014, 5 December 2017, 15 October 2022).
- CHOICE: **agreed**.

## Gemini 4 Carbon, non-blocking (no blocking points)

- `logs/setup/` checksums: **fixed**; debs.sha256 has 16 lines, and the file list now says "the checksums of the 16 Debian packages that updated the clone".
- Test-level table on the audit page: **fixed**; the bare-metal row now names the Xfce firewall qubes and opening files in the Xfce qubes, and the virtual-machine row adds the firewall qubes and file opens of the minimal templates (boot_id 886f147c in minimal-firewall-check.log and openinvm-debian-13-minimal.log).
- Names: **fixed**; the reruns row for the `test-d13x-*` clones, a note in the comparison README that minimal-firewall-check.log ends with the cleanup list of the shared firewall script, and a note in the menu README that the header of the second run also starts `check-fed`.
- D0 points: **fixed** (light verbs and subjects as above; the `instrumented-run.log` bullet is split into two sentences; `992d022` is now `992d022c` on the audit page and in the menu README).
- CHOICE: **agreed**.

## Model line

The review list on all eight pages now reads "GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5", the models that wrote a valid critique in rounds 1 to 3.

## Still open after this round

Nothing blocking is left unanswered.
