# Council DOCS-ADV-02-2-A2-32, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md: openai/gpt-6.3-astra | 26 cuts applied, 0 not found | - | - | 48 s |
| reader 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-32/round-2/cut-32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md` (26 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Heads firmware updater downloaded its archive without Tor even when you asked for Tor, and a PCI device named in one of several repeated boot options stays attached to dom0 instead of being hidden." WITH "The Heads updater ignored your request to use Tor for the archive. Repeating the PCI boot option leaves all but the last group of devices attached to dom0."
- DELETE "The Tor fix is merged upstream."
- REPLACE "If you list devices to hide in more than one `rd.qubes.hide_pci=` option, merge them into one comma-separated option, as [the workaround](#am-i-affected--immediate-workarounds) shows." WITH "Combine repeated `rd.qubes.hide_pci=` options into [one comma-separated list](#am-i-affected--immediate-workarounds)."
- DELETE "The PCI item needs the boot option to be repeated."
- DELETE "They are still worth fixing."
- REPLACE "The Heads leak breaks an anonymity choice the user made, and maintainers labelled its issue `privacy` and `P: major`." WITH "The Heads leak overrides the user's anonymity choice. Maintainers labelled it `privacy` and `P: major`."
- DELETE "The PCI item silently leaves devices in dom0 that the user meant to keep out of it."
- DELETE "LVFS currently offers no Heads releases."
- REPLACE "Live tests in Qubes VMs and in Debian 12 and 13 containers against live LVFS showed that Debian 12 and 13 and Whonix (`jcat` `0.2.3`) do **not** crash." WITH "Debian 12, Debian 13 and Whonix (`jcat` `0.2.3`) did **not** crash in Qubes VM and Debian 12/13 container tests against live LVFS."
- REPLACE "The VMs were `debian-13-xfce` with `2.0.16-3+deb13u1` and `sys-whonix` with `2.0.16-2+deb13u1` ([Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt))." WITH "See [Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt)."
- REPLACE "In container tests, only a user-upgraded Debian 14 update qube (`forky`, `2.0.16-3+deb14u1` from the Qubes `forky` apt suite, `jcat` `0.2.5`) crashed with `FileNotFoundError` before the fix and passed after it." WITH "In container tests, only a user-upgraded Debian 14 update qube with `jcat` `0.2.5` crashed with `FileNotFoundError` before the fix and passed afterwards."
- REPLACE "a check that the update qube name is a valid Qubes name" WITH "validation of the update qube name against Qubes naming rules"
- REPLACE "If the kernel command line has `rd.qubes.hide_pci=00:14.0 rd.qubes.hide_pci=02:00.0` as separate options, instead of `rd.qubes.hide_pci=00:14.0,02:00.0`, then `00:14.0` is silently skipped" WITH "With `rd.qubes.hide_pci=00:14.0 rd.qubes.hide_pci=02:00.0` on the kernel command line, the script silently skips `00:14.0`"
- REPLACE "That device stays bound to dom0's own kernel driver instead of being hidden in `pciback`, which breaks its isolation from dom0." WITH "The device stays bound to dom0's driver instead of `pciback`, breaking isolation from dom0."
- REPLACE "With the non-default `--name` option, the receiver of `qubes-input-proxy` frees a string it never allocated, an invalid `free()` under ASan." WITH "With the non-default `--name` option, the input proxy receiver frees a string it never allocated."
- REPLACE "Two helper scripts also filtered uevents in a locale-dependent way." WITH "Uevent filtering in two helper scripts depended on the locale."
- REPLACE "More than one line from the first command means the PCI item affects you." WITH "Multiple lines from the first command mean the PCI bug affects you."
- REPLACE "For the PCI item, if several `rd.qubes.hide_pci=` lines appear:" WITH "If several `rd.qubes.hide_pci=` lines appear:"
- REPLACE "The tested packages and sources were" WITH "Tests covered"
- REPLACE "They also included `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`." WITH "Also tested: `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`."
- REPLACE "Parts [2] and [3] of Trace 37 were an inline prototype that the final patch superseded." WITH "The final patch superseded the inline prototype in Trace 37, parts [2] and [3]."
- REPLACE "The check covered the fwupd and jcat, `qubes-pciback.sh` and input-proxy code among others, with standalone harnesses and static analysis." WITH "Standalone harnesses and static analysis covered fwupd, jcat, `qubes-pciback.sh` and the input proxy, among others."
- REPLACE "All 24 shell scripts have `0` `eval` calls." WITH "None of the 24 shell scripts calls `eval`."
- REPLACE "To re-run them from a clone of this repository:" WITH "To rerun both checks from a clone:"
- REPLACE "Correction: Debian 12, Debian 13 and Whonix don't crash." WITH "Debian 12, Debian 13 and Whonix don't crash."
- REPLACE "Finding IDs and the hostile reviews (links)" WITH "Finding IDs and hostile reviews"

### Reader

1. This advisory covers a Heads firmware download that bypassed Tor, a boot option that leaves PCI devices attached to dom0, and several smaller fwupd and input-proxy bugs. The Heads fix has shipped, but the PCI fix is still open. None of the findings demonstrated an attack from an untrusted qube.

2. Users who repeat `rd.qubes.hide_pci=` silently leave every device group except the last attached to dom0. Before the Heads fix, users requesting Tor could download firmware over clearnet, although neither production LVFS feed currently offers Heads releases. A user-upgraded Debian 14 update qube with `jcat` 0.2.5 can crash. The input-proxy receiver can free an invalid pointer with `--name`, its fuzzer misses options after the first input, and two helper scripts filter events differently across locales.

3. The Heads fix passes the Tor choice through to the archive download. The PCI fix handles repeated boot options so earlier devices also bind to `pciback`. The Debian patch restores missing VM changes, including the `jcat` fix. The advisory lists additional fwupd checks. The exact input-proxy fixes are not stated in the visible text.

4. Both main fixes honor choices the user already made. The Heads download lost the flag between steps, and the PCI script used a dracut function that returns only one value. The reason for grouping these findings and the input-proxy bugs in one advisory is not stated.

5. I’d check why the opening table mentions only synthetic sysfs evidence for PCI when the page later gives a stronger before-and-after reboot result. I’d also check whether the Heads detection command handles a multiline download call, which stable package first shipped the fix, and whether the final PCI patch reports failed device bindings. Why does the upstream table say the remaining fwupd changes have no user impact when the page documents a Debian 14 crash?

6. I would have skimmed these sentences:

   - “The Heads leak overrides the user's anonymity choice.”
   - “See [Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt).”
   - “The patches are `fwupd-contrib-qubes-2.0.16-3.patch` and `qubes-fwupd-main.patch` for fwupd, `qubes-core-admin-linux-pciback-main.patch` with `r43` for the PCI item, and `qubes-app-linux-input-proxy-main.patch` for the input proxy.”
   - “Tests covered `fwupd-qubes-dom0-2.0.16-3.fc41` in dom0, and `fwupd-qubes-vm` as `2.0.16-3.fc44`, `2.0.16-3+deb13u1` live in `debian-13-xfce`, `2.0.16-2+deb13u1` live in `sys-whonix` and the Qubes apt `forky` `2.0.16-3+deb14u1` in a container.”
   - “Also tested: `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`.”
   - “Container and sanitizer tests are `45/45` Python fwupd tests with Debian 12, 13 and 14 live-LVFS container checks, `53/53` shell tests of `pciback` on `dracut` 103 and 108, and for the input proxy `12/12` GCC and Clang `-Wall -Wextra -Werror` ASan/UBSan/LSan C tests and `23/23` script tests ([build summary](../../verification/verified-patches/frontiers/build-fwupd-input-pciback-SUMMARY.md)).”
   - “Standalone harnesses and static analysis covered fwupd, jcat, `qubes-pciback.sh` and the input proxy, among others.”
   - “Debian 12, Debian 13 and Whonix don't crash.”
   - “Only a user-upgraded Debian 14 update qube crashed in container tests.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.”

7. There is no collapsed “Testing and verification” section. I would read the visible “Fix and how it was tested” section and open the linked PCI reboot proof. The distinction between a synthetic sysfs test and a real reboot matters for the outstanding fix.
