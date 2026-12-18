# Council DOCS-ADV-02-2-A2-32, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 38 s |
| reader 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-32/round-1/cut-32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md` (21 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The Heads firmware updater downloaded its archive without Tor even when you asked for Tor, and a PCI device named in one of several repeated boot options stays attached to dom0 instead of being hidden."
- DELETE "The page also covers smaller fwupd and input-proxy bugs."
- DELETE "They are still worth fixing."
- DELETE "The PCI item silently leaves devices in dom0 that the user meant to keep out of it."
- REPLACE "Heads updates over Tor fetched the archive over the clearnet" WITH "Heads firmware downloads bypassed Tor"
- REPLACE "Today's production LVFS feeds publish no Heads releases, so no user downloads such an archive from LVFS now." WITH "LVFS currently offers no Heads releases."
- REPLACE "Debian builds of the VM package carry only one of eleven patches" WITH "Debian builds omit ten VM patches"
- REPLACE "Only a Debian 14 update qube that a user upgraded (`forky`, `2.0.16-3+deb14u1` from the Qubes `forky` apt suite, with `jcat` `0.2.5`) crashes, in container testing, with `FileNotFoundError` before the fix. It passes after it." WITH "In container tests, only a user-upgraded Debian 14 update qube (`forky`, `2.0.16-3+deb14u1` from the Qubes `forky` apt suite, `jcat` `0.2.5`) crashed with `FileNotFoundError` before the fix and passed after it."
- REPLACE "The same patch also adds smaller hardening:" WITH "The same patch adds:"
- REPLACE "The script also runs its unbind and bind loop in a way that disables `set -e`, so a failed write on any device but the last is silently ignored." WITH "The unbind/bind loop disables `set -e`, silently ignoring failed writes on all but the last device."
- REPLACE "The input proxy frees a string it doesn't own, and its fuzzer missed most options" WITH "Input proxy and fuzzer bugs"
- DELETE "It is bounded to defence in depth because today's production LVFS stable and testing feeds contain zero `heads.*` entries."
- REPLACE "A missing `optind = 0` before `getopt_long()` left the internal `getopt` state unreset in OSS-Fuzz (`input-proxy-receiver_fuzzer.c`)." WITH "The OSS-Fuzz harness (`input-proxy-receiver_fuzzer.c`) omitted `optind = 0` before `getopt_long()`."
- REPLACE "The second command prints the Heads download call: without `whonix=whonix` in it, the installed tool still has the Heads leak." WITH "If the second command prints a download call without `whonix=whonix`, the Heads leak is present."
- REPLACE "For the Heads leak, if you use custom `--url=` Heads metadata over Tor before the fix is installed:" WITH "Before the fix, if you use custom `--url=` Heads metadata over Tor:"
- REPLACE "Set `qubes-prefs updatevm sys-whonix` for the duration of the `qubes-fwupdmgr` run, and check that `qubes-prefs updatevm` prints `sys-whonix`." WITH "Run `qubes-prefs updatevm sys-whonix` during the `qubes-fwupdmgr` run. Check that `qubes-prefs updatevm` prints `sys-whonix`."
- DELETE "The evidence comes in two tiers."
- DELETE "The round-2 hostile patch review passed all 5 patch series."
- REPLACE "A separate check asked whether untrusted input from another qube could take over an instruction pointer (`RIP`) in these components, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`)." WITH "Before and after the fix, no tested input from an untrusted qube took over the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution (`PC_CONTROLLED = 0`)."
- REPLACE "What the two proofs found, the proof files and the commands to re-run them" WITH "Results, proof files and commands to repeat the checks"
- REPLACE "The scope of the Debian item was corrected: Debian 12 and 13 and Whonix don't crash, and only a Debian 14 update qube that a user upgraded does, in container testing." WITH "Correction: Debian 12, Debian 13 and Whonix don't crash. Only a user-upgraded Debian 14 update qube crashed in container tests."

### Reader

1. This advisory covers a Heads firmware download that bypassed Tor, a boot option that can leave PCI devices attached to dom0, and several firmware updater and input-proxy bugs. It explains who is affected, how to check for the problems, and which fixes have reached upstream.

2. Users who repeated `rd.qubes.hide_pci=` can leave devices they meant to isolate under dom0’s control. Before the merged fix, Heads users requesting Tor could download firmware over clearnet, although the current LVFS feeds offer no Heads releases. Users who upgraded their update qube to Debian 14 can hit a crash. The input proxy has an invalid free with `--name`, and its fuzzer misses options after the first input. The user-visible effect of the locale-dependent filtering is not stated.

3. The Heads fix preserves the Tor choice for the firmware download. The advisory links patches for the Debian packaging, PCI and input-proxy problems, and lists additional fwupd checks. How the final PCI and input-proxy patches work is not stated in the visible text.

4. Passing `--whonix` through both download steps respects the user’s anonymity choice. Combining PCI addresses into one option works because the boot script reads only one value. The rationale for grouping the other fixes and hardening changes together is not stated.

5. I’d check whether the final PCI patch was tested on a real boot with multiple devices, since the cited live test used a fake sysfs and the later runs used a superseded prototype. I’d also ask which package version contains the Heads fix, whether the affected-version checks distinguish missing files from unpatched installations, and what supports the categorical claim that no qube can trigger any of these bugs.

6. I skimmed these sentences:

   - “The PCI item needs the boot option to be repeated.”
   - “The VMs were `debian-13-xfce` with `2.0.16-3+deb13u1` and `sys-whonix` with `2.0.16-2+deb13u1` ([Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt)).”
   - “The patches are `fwupd-contrib-qubes-2.0.16-3.patch` and `qubes-fwupd-main.patch` for fwupd, `qubes-core-admin-linux-pciback-main.patch` with `r43` for the PCI item, and `qubes-app-linux-input-proxy-main.patch` for the input proxy.”
   - “The tested packages and sources were `fwupd-qubes-dom0-2.0.16-3.fc41` in dom0, and `fwupd-qubes-vm` as `2.0.16-3.fc44`, `2.0.16-3+deb13u1` live in `debian-13-xfce`, `2.0.16-2+deb13u1` live in `sys-whonix` and the Qubes apt `forky` `2.0.16-3+deb14u1` in a container.”
   - “They also included `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`.”
   - “The check covered the fwupd and jcat, `qubes-pciback.sh` and input-proxy code among others, with standalone harnesses and static analysis.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.”

7. There’s no collapsed “Testing and verification” section. I’d read the visible “Fix and how it was tested” section and open Trace 37 to distinguish the evidence for the final PCI fix from the prototype results.
