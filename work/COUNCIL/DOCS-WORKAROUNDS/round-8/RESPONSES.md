# Round 8 (15 December 2026, 17:06 UTC): responses

## What happened in this round

`council.py` was started at 17:06:26 UTC and cut off with the lane at about 17:18 UTC, before it wrote its `SUMMARY.md`. Two critics had answered by then: GPT 6.3 Astra (17:13, 4 blocking and 10 non-blocking points, "blocks submission") and Gemini 4 Neon (17:14, no blocking and 5 non-blocking points, "ready"). Gemini 4 Carbon was still running and left no answer. So the round has two valid critiques from two families, and by the tool's rule it is blocking, with 4 points. It was not run again: every point is answered below, and round 9 reviews the result.

The answers and revisions were written in session 11 (from 21:10 UTC) by Claude Opus 5.5, chosen by the writer gate at 21:10:56 UTC under the rule of 15 December while Claude Fable 5.2 is constrained. `sources-round-8.md` (in the round-9 inputs) quotes every source named here. The read-only checks were run on a shared Qubes OS 4.3.2 test system (dom0 `qubes-core-dom0` 4.3.53, `xen-hypervisor` 4.19.6-7); the full log, with its boot ID, stays internal (`labcheck-s11/`).

`git diff --shortstat` against the round-8 input: page 35 insertions and 21 deletions, record 2 and 2. The page diff against the tracker base went from 1709 insertions and 492 deletions to 1721 and 490. It grew because of the four blocking points, the new facts of 15 December below and three paragraph splits. `check.py`: all 85 original command blocks unchanged and in their sections, 38 new blocks (one more: the `grep` of section 11), no link target dropped, no anchor unresolved. One more old inline string is gone: the broken `xenstore-ls` glob of section 1 (non-blocking point 3).

## GPT 6.3 Astra

### Blocking

1. Section 11, the runtime policy directory. Accepted. `qrexec/__init__.py` of `qubes-core-qrexec` defines `POLICYPATH = /etc/qubes/policy.d` and `RUNTIME_POLICY_PATH = /run/qubes/policy.d`. The default loader reads `[RUNTIME_POLICY_PATH, POLICYPATH]`, takes each file name once (the `/run` copy first) and sorts all files by name (`load_policy_dirs` in `qrexec/policy/parser.py`). On the test system the directory exists and is empty. The page now gives a third command, `grep -rn '^qubes\.Gpg\b' /run/qubes/policy.d/`, in its own block after the two inherited ones, which stay unchanged. The text says: "dom0 reads the files of both directories together, in the order of their names, and the first rule that matches a call decides. So read the rules in that order, including those lines, before you rule out access. A line with `allow` or `ask` names a qube that could attack the vault, unless an earlier rule denies that call." The critic's replacement was not taken word for word, because a command the reader can run says more than "Check `/run/qubes/policy.d/` too".
2. 0A, the kernel condition and the shared disposable template. Accepted, and fixed at the cause rather than with another condition. The redirect to the disposable template came from the old page (its note: "if `sys-firewall` is a named disposable, apply this to its disposable template `default-dvm`"). It isn't needed: a named disposable has its own `kernelopts` property, and an explicit value takes precedence over the default (`_default_kernelopts` in `qubes/vm/qubesvm.py` is only the default). On the test system a never-started named disposable of `default-dvm` was created, the page's commands were run on it, and its line went from `D` to `-` with the two options, while `default-dvm` stayed `D` with its old value; `qvm-prefs -D` gave the `D` line back, and the qube was removed. So the paragraph now drops the redirect, and says: "On a named disposable, such as a disposable `sys-firewall`, the commands give it a value of its own and don't change its disposable template." The kernel condition is added: "They take effect only if dom0 provides the kernel of the net qube, which is the default. In that case `qvm-prefs <net-qube> kernel` prints a kernel version." (`templates/libvirt/xen.xml` emits `<cmdline>` only inside `{% if vm.kernel %}`; `_default_kernelopts` returns an empty string without a kernel; on the test system `qvm-prefs sys-firewall kernel` printed `6.18.64-1.fc41`.) The PCI condition decides only what the default is; the loop reads the current value with `qvm-prefs "$vm" kernelopts` and appends to it, so it is right with or without PCI devices, and the page doesn't need that sentence. In the Undo part, "The disposable-template variant was not tested." is gone with the variant.
3. 21.1 and 21.2, the immediate alternatives. Accepted. 21.1: "If you installed the file in `sys-dns` itself and can't restart right away, run it there with `sudo /rw/config/qubes-firewall.d/50-sys-dns-fail-closed`." and, at the end of that paragraph, "Only a restart loads the file if you put it into a template or a disposable template." 21.2: "If the file is in `/rw` of the VPN qube itself, running `sudo systemctl restart qubes-firewall` there works too."
4. Section 7, `conntrack` errors hidden. Accepted. Both dom0 commands are inherited blocks (old page lines 519 and 536), so they stay byte for byte, and the fix is in the text of Verify: "The dom0 commands of this section hide their error messages, so an empty list alone doesn't prove the result. To see them, run `qvm-run -p -u root "$NETVM" "conntrack -L -s $IP"`. Its output then ends with a summary such as `conntrack v1.4.9 (conntrack-tools): 0 flow entries have been shown.` That line shows that the check ran." Checked on the test system, listing only, for the documentation address 192.0.2.1 in `sys-firewall`: the page's form printed nothing; the form without `2>/dev/null || true` printed that summary line and exited 0. The tool comes with the Qubes agent (`Requires: conntrack-tools` in `rpm_spec/core-agent.spec.in` line 342, `conntrack` in `debian/control` line 166), so it is missing mainly in templates that Qubes OS doesn't build.

### Non-blocking

1. Round-7 blockers 1 to 4 kept. No change was asked.
2. Section 1, line 355. Fixed: "The last command shows the setting of your kernel. The tested kernel had `# CONFIG_DEBUG_KOBJECT is not set`."
3. Section 1, the `xenstore-ls` glob. Accepted; the inherited command was wrong. On the test system the old form printed `xenstore-ls: xs_directory (/local/domain/13/device/vbd/*/state): Invalid argument` and exited 1. The directory form lists each disk with lines like `state = "4" ... (n13,r0)`. The text now reads: "You can see them in dom0 with `xenstore-ls -p /local/domain/$(xl domid <vm>)/device/vbd`. Each `state` line there ends with `(n<domid>,r0)`, which makes the qube the owner of the node."
4. Section 5, `qvm-run` starts a stopped qube. Fixed in the text, the block is inherited: "Run this in dom0 while the qube you check is running, so that its net qube runs too. Otherwise `qvm-run` starts the net qube. Apart from that, it changes nothing."
5. The top section. Fixed: "The Qubes OS security updates in the table below fix several problems on this page. QSB-130, also in the table, fixes two other Xen bugs." The repository sentences now say "dom0", and the sentence on the risk of testing repositories moved before the command. The paragraph is split in two.
6. Section 3, check 4 inconclusive. Fixed: "Check 4 prints the `feature-pre-set` handler lines for the feature `net.fake-ip`. ... If the check prints nothing, it can't tell."
7. Section 21, the introduction. Fixed: "Both parts normally use a file in `/rw/config/qubes-firewall.d/` inside one qube, and the steps say where it goes with `custom-persist`." The heading stays, as the critic accepts.
8. Record, row label. Fixed: "Test template and its three app qubes".
9. Record, line 75. Fixed, and the sentence now says what the script did: "That order was not run. The script wrote the file inside the VPN qube before it applied layer 1, as [How it was run](#how-it-was-run) says." The four `NO` comparisons stay.
10. Structure and model lines kept. No change was asked.

### Choice

B for the opening, the headings and the optional parts, C for testing reversible changes: the page as it stands. The section 7 fix follows the critic's rule that a check should report an inconclusive result rather than a silent success.

## Gemini 4 Neon

### Blocking

None.

### Non-blocking

1. Line 11, dom0 scope and QSB-130. Fixed with GPT's point 5: "QSB-130, also in the table, fixes two other Xen bugs", "the dom0 `current` repository", "The other dom0 updates".
2. 0A, the order of the steps. Resolved by GPT's blocking point 2: with the redirect gone, the paragraph runs in the order of the work (test system, kernel condition, write the line down, check who uses the net qube, set the options), and the restart stays in Verify.
3. Line 355. Fixed, as GPT's point 2.
4. Line 508, which handlers `grep` prints. Fixed: "the `feature-pre-set` handler lines for the feature `net.fake-ip`".
5. 18.5, "is not shipped yet". Fixed: "PR `qubes-core-agent-linux#710` for issue #11375 was still open on 15 December 2026." (GitHub snapshot of 20:39 UTC: `OPEN`.)

## Gemini 4 Carbon

No answer: the run was cut off while it was working.

## New facts of 15 December, found by the fact check of session 11

These came from the sources, not from a critic, and changed six places.

- XSA-552 ("x86: race between update and replacement of a vCPU's time area") was published at 19:21 UTC. It describes the second candidate of 0D: a write into another vCPU's time area while that vCPU replaces or removes it, in Xen 4.18 and later, only from multi-vCPU guests. Our write-up of that candidate (patch `11327-02`) describes the same race. XSA-552 credits an automated scan by AMD and Anthropic's OSS-Scanner service, not us.
- `qubes-vmm-xen` `release4.3`: `b645d88` "Apply XSA-552 patches" and `60777e8` "version 4.19.6-9" (15 December, 20:33 UTC). The package `xen-hypervisor` 4.19.6-9 is in dom0 `current-testing` (metadata revision of 20:58 UTC) and `security-testing` (21:00 UTC). `current` is unchanged since 13:47 UTC. The QSB list ended at QSB-130 and the Qubes XSA tracker at XSA-551 when read at 21:2x UTC.
- Changes: a paragraph after the update table; 0D (a paragraph on XSA-552, a sentence in Am I affected?, two in Permanent fix); 0E (4.19.6-9 adds only XSA-552); 0G and 18.1 ("up to" and "through" 4.19.6-9). No other statement of the page changed state: the 73 cited issues and PRs have the same state in `docs/submissions.md` (20:54 UTC) and the snapshot (20:39 UTC) as at the base.
