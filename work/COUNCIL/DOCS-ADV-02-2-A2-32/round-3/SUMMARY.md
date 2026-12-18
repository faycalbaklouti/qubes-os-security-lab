# Council DOCS-ADV-02-2-A2-32, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 38 s |
| reader 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-32/round-3/cut-32-MEDIUM-fwupd-heads-whonix-flag-debian14-jcat-and-pciback-dracut.md` (18 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The Heads updater ignored your request to use Tor for the archive."
- DELETE "The Tor fix is merged upstream."
- DELETE "They are still worth fixing."
- DELETE "The PCI item silently leaves devices in dom0 that the user meant to keep out of it."
- REPLACE "| Threat model | Outside the QSB bar. None was shown to be triggered from a qube. |" WITH "| Threat model | Outside the QSB bar. |"
- REPLACE "| Shown by | A lab-assisted live test for the Heads leak, a dom0 reboot in a KVM virtual machine and dom0's shipped script on a synthetic sysfs for the PCI item, and container and sanitizer tests |" WITH "| Shown by | Lab-assisted live tests, a dom0 reboot under KVM, synthetic sysfs, container and sanitizer tests |"
- DELETE "Its second step never received `--whonix`."
- REPLACE "All Debian builds (`bookworm`, `trixie`, `forky`) list only `0001` in `debian-pkg/debian/patches/series` and leave out `0002`–`0011`." WITH "Debian builds (`bookworm`, `trixie`, `forky`) list only `0001` in `debian-pkg/debian/patches/series`, omitting `0002`–`0011`."
- REPLACE "validation of the `version` in the `FwupdHeads` XML" WITH "validation of `FwupdHeads` XML `version`"
- REPLACE "support for the `cdn.fwupd.org` and `fwupd.org` prefixes of `--url=`" WITH "support for `cdn.fwupd.org` and `fwupd.org` as `--url=` prefixes"
- REPLACE "The early-boot script `qubes-pciback.sh` reads the option with dracut's single-value `getarg`." WITH "At boot, `qubes-pciback.sh` uses dracut's single-value `getarg`."
- REPLACE "Wrapping the unbind/bind loop in `( set -e ... ) || { ... die ... }` disables `set -e` throughout the subshell in POSIX sh and Bash, which silently ignores failed writes on every device except the last." WITH "Wrapping the unbind/bind loop in `( set -e ... ) || { ... die ... }` disables `set -e` throughout the subshell in POSIX sh and Bash."
- REPLACE "Multiple lines from the first command mean the PCI bug affects you." WITH "Multiple lines from the first command indicate the PCI bug."
- REPLACE "In a Debian update qube, `jcat` `0.2.5` together with a count of `0` from the last command means patch `0009` is missing." WITH "In a Debian update qube, `jcat` `0.2.5` and a final count of `0` mean patch `0009` is missing."
- REPLACE "Restore your previous `updatevm` afterwards." WITH "Restore your previous `updatevm`."
- REPLACE "The manifest counts the fwupd patch as already contacted through fwupd/fwupd#11575, which carries the Heads fix. No separate report of the Debian series or the other hardening is recorded." WITH "The manifest counts the Heads fix in fwupd/fwupd#11575 as contact for the fwupd patch. It records no separate report for the Debian series or other hardening."
- REPLACE "Results, proof files and commands to repeat the checks" WITH "Results, proofs and rerun commands"
- REPLACE "Debian 12, Debian 13 and Whonix don't crash. Only a user-upgraded Debian 14 update qube crashed in container tests." WITH "Only a user-upgraded Debian 14 update qube crashed in container tests. Debian 12, 13 and Whonix didn't."

### Reader

1. This advisory covers a Heads firmware download that bypassed Tor, a boot option that can leave PCI devices attached to dom0, and several packaging and input-proxy bugs. It distinguishes the fixes already shipped from those still under review or kept in the tracker. None of the findings demonstrated an attack from an untrusted qube.

2. Users who repeat `rd.qubes.hide_pci=` can leave devices they intended to isolate attached to dom0. Before the Heads fix, users requesting updates over Tor could download the firmware directly, although neither current LVFS feed contains a Heads release. Users who upgraded their update qube to Debian 14 with `jcat` 0.2.5 can encounter a crash. The input proxy can free invalid memory with `--name`, and its fuzzer misses options after the first input.

3. The Heads fix passes the Whonix setting through to the firmware download. The Debian patch restores missing VM fixes, and the PCI patch makes repeated boot options work. The advisory also lists additional firmware checks and input-proxy fixes, but the exact input-proxy changes aren't stated in the visible text.

4. The Heads fix honors the user's existing routing choice. The PCI fix addresses dracut's single-value argument lookup, which discards earlier device groups. The rationale for grouping the other changes with these findings isn't stated.

5. I'd check whether the Heads detection command reliably identifies affected packages rather than just a particular source formatting style. I'd also check that the final PCI patch handles failed writes as well as repeated options, and that the Debian 14 workaround or fixed package is identified for affected users.

6. I would have skimmed these sentences:

   - “The manifest counts the Heads fix in fwupd/fwupd#11575 as contact for the fwupd patch.”
   - “It records no separate report for the Debian series or other hardening.”
   - “Standalone harnesses and static analysis covered fwupd, jcat, `qubes-pciback.sh` and the input proxy, among others.”
   - “Only a user-upgraded Debian 14 update qube crashed in container tests.”
   - “Debian 12, 13 and Whonix didn't.”

7. There is no collapsed “Testing and verification” section. I read the visible “Fix and how it was tested” section and would open the linked PCI proof because it distinguishes the final patch's reboot test from the earlier synthetic test and superseded prototype.
