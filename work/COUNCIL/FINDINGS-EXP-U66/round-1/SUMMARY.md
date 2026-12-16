# Council FINDINGS-EXP-U66, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 45 cuts applied, 0 not found | - | - | 67 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 48 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U66/round-1/cut-docs-prose.patch` (45 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Like any newly installed template, this one is meant to be updated after the install."
- DELETE "Nothing prompts the update, though."
- REPLACE "With the default settings of dom0, the update check of the template doesn't start, so dom0 never shows the template as having updates." WITH "With dom0's defaults, the template's update check doesn't start, so dom0 shows no pending updates."
- REPLACE "A running drop 2 template listed no installed patch either, and `syspatch -c` offered 17, all nine patches outside the kernel among them." WITH "The running drop 2 template listed no installed patches. `syspatch -c` offered 17, including all nine userland patches."
- REPLACE "A different hash rules out an identical copy of the file in the archive, but it does not show which change is missing." WITH "A different hash doesn't show which change is missing."
- REPLACE "Both images show the same state when they are read without booting." WITH "Both unbooted images show the same state."
- REPLACE "Seven more findings make no security claim of their own. One is the update check that stays off, which belongs to the same report." WITH "The other seven findings make no security claim. The same report covers the disabled update check."
- DELETE "From its net qube, an app qube's SSH daemon can be reached, and every app qube of a template shares its SSH host key. The new updates proxy for OpenBSD net qubes forwards a bare line feed and misses IPv4-mapped addresses. `qvm-open-in-vm` with a URL fails for root. On a slow host the install can leave a template that never starts properly. The USB driver race of drop 1 is unchanged, and some packaging items remain."
- REPLACE "The project's repository had published no FreeBSD, OPNsense or Redox release, so the two OpenBSD tester drops were all there was to audit." WITH "The project had released only the two OpenBSD tester drops."
- REPLACE "The update check of row 2 is why nothing prompts the update of row 1, so the report covers both." WITH "The failed update check explains the missing prompt, so the report covers both."
- REPLACE "The first run found the items above, and a second run on another system tried to refute them. Where the two differ, the second run stands, and the pages linked here follow it." WITH "A second run on another system challenged the findings. Where the runs disagree, these pages use the second result."
- REPLACE "The first run printed the key of the app qube but didn't compare it with the key of the template. The second run showed that both are the same key." WITH "The first run printed only the app qube's key. The second confirmed it matched the template's."
- REPLACE "These notes also checked the first run's summary against its logs and narrowed four more claims:" WITH "The first run's logs narrow four more claims:"
- REPLACE "These checks passed under the conditions shown, and they cover what was tested, not the whole template." WITH "These results apply only to the conditions shown."
- REPLACE "The package, the image and the source were read on a Linux host, and drop 2 was not installed or booted. So each row below is image or source evidence only." WITH "The table covers only the package, image and source inspected on Linux without installing or booting drop 2."
- REPLACE "53 files of that package were recovered from the image, and all 53 are identical to the source." WITH "All 53 package files recovered from the image match the source."
- REPLACE "One leftover now sits in a slot that drop 2 uses. Its [release notes]" WITH "The drop 2 [release notes]"
- REPLACE "The file was missing in the running template of both runs." WITH "Both live runs confirmed the file was missing."
- REPLACE "Every app qube starts from its template's root volume, so all app qubes of one installed template will present this key." WITH "All app qubes from that installed template will present this key."
- DELETE "IPv6 changed."
- REPLACE "In both runs the install ended with exit code 0 and left the template without its `qrexec` feature." WITH "Both installs exited 0 but left the template without its `qrexec` feature."
- REPLACE "A start with a 3600-second limit and a start in debug mode both had no answer from the qrexec agent when the run stopped them" WITH "Neither the 3600-second start nor the debug start reached the qrexec agent before the test stopped them"
- DELETE "The second gap of drop 1 is gone."
- DELETE "So with dom0's defaults the check stays off in drop 2 too."
- REPLACE "The driver and its kernel patch have 0 changed lines between the two tags, and drop 2 ships a new kernel build" WITH "The driver and kernel patch are unchanged between tags, but drop 2 ships a new kernel build"
- DELETE "The disassembly of that kernel shows the order that the source describes."
- REPLACE "USB attach was run live on drop 2. A virtual storage device from a Fedora qube was attached, read and detached cleanly" WITH "In a live drop 2 test, a virtual storage device from a Fedora qube attached, read and detached cleanly"
- REPLACE "Normal use like that doesn't hit the race, no run tried to hit it, and it is still not reproduced." WITH "Neither run tried to trigger the race, and it remains unreproduced."
- REPLACE "These results cover what was tested and not the whole template." WITH "These results cover only the tested paths."
- DELETE ", as the run records say"
- REPLACE "The clipboard test in the second direction is the case that drop 2's GUI agent patch fixes." WITH "The Fedora-to-OpenBSD test covers the case fixed by drop 2's GUI agent patch."
- DELETE "Drop 1 was not run with this test."
- DELETE "The sound and USB code in the OpenBSD qube didn't change between the two drops."
- REPLACE "Some logs hold tries that failed for reasons of the test itself. They are not used as evidence." WITH "The following test failures are excluded from the evidence."
- REPLACE "The image-inspection log has one section that doesn't show what its heading says. Its zlib lines show a call to `inflate_fast` but no comparison with a patched library." WITH "Despite its heading, the image-inspection log shows a call to `inflate_fast`, not a comparison with a patched zlib."
- REPLACE "In an OpenBSD app qube of drop 2, root can't send a URL to another qube with the Qubes tool for it. `qvm-open-in-vm` stops with `doas: Operation not permitted` and exit code 1, while the normal user gets past that step." WITH "In a drop 2 OpenBSD app qube, `qvm-open-in-vm` exits 1 for root with `doas: Operation not permitted`. The normal user gets past that step."
- REPLACE "Root rarely needs this path, and nothing crosses a boundary. It is a small functional bug, tagged `[bug:low]`." WITH "Root rarely needs this path, and no boundary is crossed (`[bug:low]`)."
- DELETE "The timeout in the second run came after `doas` had let the call through. It concerns the connection to that target qube in that run, and the first run's user call completed."
- REPLACE "This folder has no logs of its own. The two runs are in the logs linked above, and their scripts are" WITH "The scripts for the two logs linked above are"
- REPLACE "Drop 2 lets an OpenBSD qube that provides network serve the Qubes updates proxy to templates." WITH "In drop 2, an OpenBSD net qube can serve the updates proxy to templates."
- REPLACE "Its proxy passes a bare line feed in the request line on to the upstream server, and the same line feed splits the proxy's own log line in two." WITH "The proxy forwards a bare line feed in the request line and splits its own log entry at that line feed."
- REPLACE "The project's documents say that the net qube role isn't part of drop 2." WITH "The project excludes the net qube role from drop 2."
- REPLACE "The proxy's log in the net qube shows why the mapped address failed, and the split log line:" WITH "The net qube's proxy log shows the connection error and split entry:"
- REPLACE "The body is read with the length that the caller states, with no upper limit" WITH "The proxy reads the caller's stated body length without a size limit"
- REPLACE "These changes would close the gaps. None of them was written, built or tested." WITH "None of these proposed changes was written, built or tested."

### Reader

1. This updates the advisory for the community OpenBSD 8.0 template after two live tests of tester drop 2. It confirms that the missing security patches and disabled update check persist, documents seven other findings, and corrects several conclusions from the first run.

2. People who follow the tester guide for either drop can end up running OpenBSD qubes without security patches and without a prompt to install them. One missing patch fixes a DNS resolver buffer overflow that an untrusted net qube could try to exploit. The audit did not demonstrate exploitation.

3. It replaces predictions based on the drop 2 image with live results where available, adds the audit notes and supporting evidence, updates the existing proof pages, and records the upstream report. It doesn't change the template itself.

4. The second run checks which findings hold on another system and narrows claims that the first run's evidence didn't support. Keeping the missing patches and failed update check in one report makes sense because the latter explains why testers get no reminder to install the former.

5. Before merging, I'd ask:

   - Why did `syspatch -c` offer 17 patches in drop 2 versus 35 in drop 1? The distinction matters when reading the release notes.
   - Does “nothing prompts that update” go beyond what was checked? The audit confirms the missing update flag but says nobody observed the widget.
   - Why does the audit say no result depends on timing when the installation finding concerns a 120-second timeout and the two runs had different recovery outcomes?
   - Can the drop 1 notes reconcile “This audit publishes findings 2 to 8 here only” with the next sentence saying finding 2 was included in the public report?
   - Can the findings table distinguish the suspected USB race from the reproduced bugs more clearly?

6. I would have skipped these sentences:

   - “Tester drop 2 followed drop 1 by a day.”
   - “The project had released only the two OpenBSD tester drops.”
   - “Rows 1 to 3, 6 and 7 continue drop 1 findings.”
   - “A second run on another system challenged the findings.”
   - “Both runs removed their qubes and the template afterwards.”
   - “The sound and USB code didn't change between the two drops, so these results probably hold for drop 1 too.”
   - “So these live results probably hold for drop 1's sound and USB code too, but drop 1 itself was not run.”
   - “The drop 2 logs were prepared as the drop 2 notes say.”

7. There is no “Testing and verification” fold in the supplied text. If there were one, I'd open it to check the two patch counts, the evidence for the missing update notification, and whether the workaround was actually tested on drop 2. The last distinction matters because the advisory recommends an update that only ran on drop 1.
