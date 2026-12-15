# Answers to council round 5 (FINDINGS-EXP-U54, prose)

Round 5 had two valid critiques, GPT 6.3 Astra (7 blocking, 10 non-blocking) and Gemini 4 Neon (7 blocking, 9 non-blocking). Gemini 4 Carbon timed out after 900 s with an empty answer, so it counts as no review. Every point was checked against the logs, the scripts and the source at `7824c4da` before it was answered. The author is Claude Opus 5.5, through the writer gate.

Shortstat before round 5: 71 files changed, 9277 insertions. After: 71 files changed, 9277 insertions(+). Sentences were replaced in place, so the line count barely moves.

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| A-B1, N-B1 | both | The 18 files absent from the drop 2 image are not all static libraries. | Fixed. `drop2-04-errata-check.log` lines 20 to 135: nine patch signature files under `/var/syspatch`, six static libraries, two manual pages and the `dbupdate` program. The advisory and the drop 2 page now say exactly that. |
| A-B2 | Astra | The lead and the folder README imply that the fixed resolver was shown after the update. | Fixed. Both runs show `Installing patch 015_libcasr` and the in-qube check printed `no objdump in guest` (`second-run-05-full-update.log` lines 110, 208, 209). The advisory lead now says the service installed the fix, that qubes will get the patched library when they restart, and that the patched resolver code was not checked. The folder README says the same. |
| A-B3 | Astra | "These steps ran on drop 1, on two virtualized systems" mixes two different sequences, and the install example is the bare-metal one. | Fixed. The workaround now says that the second run ran the steps in this order and that the first run ran the same update service without the relink check (`first-run-16-update.log` lines 15 to 39, `second-run-full-update.sh` lines 41 to 53). The later, now redundant, sentence about the relink check was removed. The base-errata page labels its install command as the bare-metal one and says that the virtualized second run added `--skip-start` (`second-run-full-update.sh` line 25). |
| A-B4 | Astra | The IPv6 and IPv4 sentences for drop 2 generalize from configuration to behaviour. | Fixed on all four places. They now say "app qube", name the ICMPv6 messages that the rules still let in, say that in a net qube the script leaves the packet filter to the net qube code (source lines 53 to 71), give the X11 exception of the stock rules (`drop2-02-image-check.log` lines 183 to 189), and say that none of it was run. |
| A-B5 | Astra | The `doas` default is stated too broadly. | Fixed. The drop 2 page cites the release notes for the default and links source lines 40 to 50 for the conditions (app qube or disposable with a GUI). The audit notes and the install page say "app qubes with a GUI" and "never in templates or net qubes". "Only `0` as off" is gone, because an unreadable key also turns the calls off. |
| A-B6 | Astra | The deletion list names `syspatch`, and the echo sentence claims exact arguments. | Fixed. Only the first script deletes and recreates six subdirectories (`drop2-01-fetch-and-extract.sh` line 22); the fourth keeps the archives in `syspatch` (`drop2-04-errata-check.py` line 26). The echo sentence now says the downloads are printed without their time limit and that the scripts hold the exact calls. |
| A-B7, N-B3 | both | The drop 2 leftovers are not the same list as in drop 1, and the `/etc/profile` and mail claims go beyond the log. | Fixed. The drop 2 page, the image hygiene page and the audit notes name the leftovers seen in both images (two older kernels, the fork server, the deleted directory of the build-only service, the build name), say that the deleted service file under `/etc/qubes-rpc` is no longer listed and that two deleted backup directories are (`drop2-02-image-check.log` lines 269 to 277 against `first-run-02-image-inspection.log` lines 378 to 384), describe the mail file by its size with its contents not read, and describe `/etc/profile` by its first-line comment, with the fix attributed to the release notes. |
| N-B2 | Neon | "No saved log shows X library code in the helpers" contradicts the 18 `libXpm` symbols in the image log. | Fixed. The audit notes now say that no saved log shows whether the X library code in the helpers is patched, as the advisory and the base-errata page say (`first-run-02-image-inspection.log` line 324). |
| N-B4 | Neon | "Six net qube programs" counts the client network script, and `rc.local` and the feature script are overstated. | Fixed on the drop 2 page and the net qube page. They now say that the net qube programs are in the image, that `rc.local` starts the net qube script after the network setup script, and that the feature script asks for the firewall feature when the net qube script and the firewall agent are installed (`drop2-02-image-check.log` lines 236 to 249). |
| N-B5 | Neon | The dom0 file list after the install leaves out the second listing. | Fixed. The row now names the first listing (two libvirt files, for the template and the download disposable), says what the search left out, and summarizes the later listing in the same log (menu and desktop files for both qubes, session files, a GnuPG configuration file, the RPM database's shared-memory file; `first-run-10-install.log` lines 325 to 377). |
| N-B6 | Neon | The source-tree key match is attributed to the first run's release log. | Fixed. The row now says that the release asset and the site hold the same key (first run, `cmp` on line 37), and that the second run's log reports the source-tree match without printing its commands (`second-run-01-release-signatures.log` lines 36 to 38). |
| N-B7 | Neon | "The repository file did not change" is not in the log. | Fixed. Both pages now say what the log shows: at drop 2 the file in the source and on the site still has `enabled=1` and `gpgcheck=1` (`drop2-03-source-check.log` lines 124 to 133). An empty `git diff` of the file between the tags was seen while answering, but it is not in a published log, so the pages don't claim it. |

## Non-blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| A-N1 | Astra | The folder README repeats its title. | Fixed. It opens with what the pages cover. |
| A-N2, N-N7 | both | The precondition sentence is long and has two possessives. | Fixed. Split into three sentences, with one possessive at most. |
| A-N3 | Astra | "does not start" and "replaces the root image" need their status. | Fixed. "In drop 1 the automatic check did not start"; "that upgrade would replace". |
| A-N4 | Astra | "The checks of input from other qubes passed" is broad. | Fixed. It now says that the tested paths held and names the three refused names. |
| A-N5 | Astra | The checks page says drop 2 was read from the package and image only. | Fixed: package, image and source. |
| A-N6 | Astra | The release notes don't mark all four reports as fixed. | Fixed. "They describe fixes for four tester reports, one of them not yet confirmed by its reporter" (`drop2-03-source-check.log` lines 186 to 197). |
| A-N7 | Astra | Rename "How to reproduce" on the repository key page. | Rejected. The brief asks every proof README for a reproduction part, and the section already says that the commands that built the dummy package were not kept. |
| A-N8 | Astra | "Two lines in the guide after the install step" is a fragment. | Fixed. It is now a sentence, and the paragraph below the commands keeps the start-error condition. |
| A-N9 | Astra | A log is the actor of "downloads OpenBSD's signed hash list". | Fixed. "The fourth script downloads ...", with the log as the link. |
| A-N10 | Astra | The grounds table repeats the lead. | Rejected. The brief asks that the four grounds come first, and the table lets a reader check each one apart. The lead is the summary in plain words. |
| N-N1 | Neon | The advisory lead overstates what the runs checked. | Fixed with A-B2. |
| N-N2 | Neon | The deletion list and its W11. | Fixed with A-B6. The sentence still names the six subdirectories, because a reader has to know them before pointing the scripts at a directory. |
| N-N3 | Neon | "The same 26 kernel errata as drop 1" is not compared by name in the log. | Fixed. "36 patches and 26 kernel errata, from `001_ppp` to `035_pfafto`, the same count as in drop 1" (`drop2-02-image-check.log` lines 57 to 100). |
| N-N4 | Neon | Present tense for an unbooted image. | Fixed with A-B4: "By the configuration in the image", "would pass", and the ICMPv6 exceptions. |
| N-N5 | Neon | The bare-metal probe followed both changes. | Fixed. "The bare-metal run made both changes before it probed again" (`second-run-bare-metal.sh` lines 180 to 186). |
| N-N6 | Neon | `lab-host` is missing from the host names. | Fixed, in two sentences to stay within two identifiers each. |
| N-N7 | Neon | Long sentences and a semicolon on the drop 2 page. | Fixed. The guide sentence and the IPv6 list item are split, and the semicolon in row 8 is a period. |
| N-N8 | Neon | Three or more identifiers in some sentences. | Fixed for row 3 of the drop 2 page and the accounts sentence of the checks page. Kept for line 37 of the drop 2 page, which names the three output lines that a reader must read because the first script does not stop on a failed check. |
| N-N9 | Neon | Possessives on packages, kernels, drivers, agents, scripts and archives. | Fixed on every page where they occurred (17 places). Possessives on "run" stay, since a run is neither a program nor a file. |

## Also changed in this answer

- Every `Models used:` line named Gemini 4 Carbon as a reviewer. Carbon has returned no valid critique in any round (round 4 holds no Carbon file, round 5's is empty), so the name was removed from all 13 lines.
- Five sentences that the round 5 edits made too long or too dense (S6, W11, W12 from `style-check`) were split.
