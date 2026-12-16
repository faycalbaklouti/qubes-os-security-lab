# Council DOCS-WORKAROUNDS, round 15 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut WORKAROUNDS.md: openai/gpt-6.3-astra | 82 cuts applied, 0 not found | - | - | 83 s |
| reader WORKAROUNDS.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 48 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## WORKAROUNDS.md

Cut text: `/srv/lanes/council/DOCS-WORKAROUNDS/round-15/cut-WORKAROUNDS.md` (82 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Each step says where to run its commands, in **dom0** or in a named qube." WITH "Each step names the qube or **dom0**."
- REPLACE "Each section also says how its steps were tested. Some were run on a live Qubes OS 4.3.2 system, some only in containers or models, and a few are precautions that nobody tested." WITH "Each section says which steps ran live, which ran only in containers or models and which are untested precautions."
- REPLACE "Many checks, under **Am I affected?** and under **Verify**, hide error messages to keep their output short." WITH "Many **Am I affected?** and **Verify** checks hide error messages."
- REPLACE "Packages in a testing repository come sooner, at the risk of more bugs, as the bulletins say." WITH "The bulletins warn that testing packages arrive sooner but may have more bugs."
- REPLACE "That command updates dom0 only. A template has its own testing repositories, and the Qubes OS documentation explains" WITH "That command updates only dom0. For template testing repositories, see"
- REPLACE "Run this in dom0. It changes nothing." WITH "Run this in dom0."
- REPLACE "Run this in `sys-firewall` and in `sys-net`. It changes nothing." WITH "Run this in `sys-firewall` and `sys-net`."
- REPLACE "The three values show the conditions that the reports name. They don't prove that your machine can be attacked in all three ways." WITH "The three values show the reported conditions, not whether all three attacks work on your machine."
- REPLACE "A qube that boots the kernel of its own distribution needs the update of that distribution." WITH "A qube that boots its own distribution's kernel needs that distribution's update."
- DELETE "That was wrong and is retracted."
- REPLACE "Before you change anything, write down the line that `qvm-prefs <net-qube> | grep kernelopts` prints for each net qube, so that you can put the value back." WITH "Before changing each net qube, save the output of `qvm-prefs <net-qube> | grep kernelopts` for Undo."
- REPLACE "The loop hides an error when it reads the old value. So compare each new `kernelopts` line with the one you wrote down. The new line should show the old value followed by the two options." WITH "The loop hides read errors. Check that each new `kernelopts` line contains the saved value followed by the two options."
- REPLACE "You can use a `modprobe.d` file instead, which nobody tested." WITH "An untested alternative is a `modprobe.d` file."
- REPLACE "The two values show that the options took effect. Also check that the qubes behind it still reach the network, DNS and your VPN. No test showed that they prevent a crash, so don't count on them as a fix." WITH "The values confirm that the options took effect, not that they prevent a crash. Check that downstream qubes still reach the network, DNS and your VPN."
- REPLACE "The command `rpm -q xen-hvm-stubdom-linux` names a package. It can't prove a QEMU memory bug or its fix." WITH "`rpm -q xen-hvm-stubdom-linux` identifies the package, not a QEMU memory bug or its fix."
- REPLACE "The evidence was invalid. Trace 20 built the model with `-DFIXED=0` for the run before the fix, but the code tested `#ifdef FIXED`. That selected the fixed code, just as `-DFIXED=1` did." WITH "Trace 20 used `-DFIXED=0` before the fix, but `#ifdef FIXED` selected the fixed code with either value, 0 or 1."
- REPLACE "Two Xen candidates came from reading source and from standalone tests." WITH "Both candidates came from source review and standalone tests."
- REPLACE "A missing `EAGER_FPU` setting only matches the condition that the first candidate names, and it doesn't show that your hardware can be attacked." WITH "A missing `EAGER_FPU` matches the first candidate's condition but doesn't prove your hardware is vulnerable."
- DELETE "The Verify part below shows how to check that."
- REPLACE "We only checked that they apply to copies of the source. We never built or booted them." WITH "We checked only that they apply to source copies, not that they build or boot."
- REPLACE "For the second, the fix is `xen-hypervisor` 4.19.6-9, as the Workaround says." WITH "For the second, use `xen-hypervisor` 4.19.6-9."
- REPLACE "The Qubes XSA tracker marks each advisory in the table below as not affecting the security of Qubes OS, so none of them gets a Qubes security update. That was its state on 15 December 2026." WITH "On 15 December 2026 the Qubes XSA tracker classified every advisory below as not affecting Qubes OS security, so none gets a Qubes security update."
- REPLACE "Source and model review proposed five ways for a qube or a stubdomain to crash Xen. Three of them are the bugs that XSA-550, XSA-548 and XSA-551 in the table above fix." WITH "Source and model review suggested five ways a qube or stubdomain could crash Xen. XSA-550, XSA-548 and XSA-551 fix three of them."
- REPLACE "Two sets of local bugs can be reached only by members of the group `qubes`." WITH "Only members of the `qubes` group can reach these local bugs."
- DELETE "Each runs QEMU for the qube it is named after."
- REPLACE "There is none. No `sysctl` setting and no boot option closes it." WITH "No workaround exists, including a `sysctl` setting or boot option."
- REPLACE "No kernel with another value was tested, so another value doesn't rule out the bug." WITH "Other values were not tested and don't rule out the bug."
- DELETE "A fixed package doesn't help until dom0 has restarted into it."
- REPLACE "A compromised qube can show a small popup window without the colored border that tells you which qube a window belongs to." WITH "A compromised qube can show a small popup without the colored border that identifies its qube."
- REPLACE "Only the second line shows that the GUI daemon of the qube uses the setting. It reads the file that `qvm-start-daemon` writes when it starts that daemon. The feature value alone doesn't show it." WITH "Only the second line confirms that the qube's GUI daemon uses the setting."
- DELETE "A value that you kept on purpose stays."
- REPLACE "Example A and Example B in the block are alternatives. A replaces the rules of the qube with one `drop` rule, and B keeps the rules it has now." WITH "Choose A to replace the rules with one `drop` rule or B to keep the current rules."
- REPLACE "Example B only writes the rules the qube already has to disk, so there is nothing to undo for it. Example A replaces them with a single `drop` rule." WITH "Example B only saves the existing rules and needs no undo."
- REPLACE "The reset gave that rule back, and setting the net qube that was written down gave the old one back." WITH "The reset restored the default rule, and the saved net qube was restored."
- REPLACE "A suspend has a similar effect: the firewall qube keeps the rule for as long as the rule had left when the system went to sleep" WITH "After suspend, the firewall qube keeps the rule for the time remaining at suspend"
- REPLACE "There is nothing to undo. Both options only make the firewall qube apply the rules that dom0 already shows." WITH "Neither option needs undoing. Both apply the rules dom0 already shows."
- REPLACE "No tested workaround fits every setup, so this section has a check and a warning only." WITH "No tested workaround fits every setup."
- REPLACE "The firewall service compares port ranges as text, so `'2000' <= '18080'` and `'80' <= '443'` are both false." WITH "The firewall service compares ports as text, so `'2000' <= '18080'` is false."
- REPLACE "Restarting the qube has the same effect, and so does detaching and attaching its net qube." WITH "Restarting the qube or reconnecting its net qube has the same effect."
- REPLACE "There is nothing to undo. Connections that the rules still allow are set up again by the programs that use them." WITH "No undo is needed. Programs reopen connections the rules still allow."
- REPLACE "The examples call your VPN qube `sys-vpn`. A qube named `work` uses it as its net qube." WITH "In these examples, `work` uses `sys-vpn` as its net qube."
- REPLACE "After the disconnect, Terminal 2 must print `ip=blocked`. That means only that the request failed, not why. Terminal 1 decides whether the test traffic escaped." WITH "After disconnecting, Terminal 2 must print `ip=blocked`. That shows only a failed request. Check Terminal 1 for escaped traffic."
- REPLACE "A file under `/etc` in an ordinary app qube is lost at shutdown, which is why this goes into the template." WITH "Ordinary app qubes lose changes under `/etc` at shutdown."
- REPLACE "Note the capital `T` in `Type=oneshot`. systemd ignores a lower-case `type=` and only logs a warning about it in the journal." WITH "Use `Type=oneshot`. systemd ignores lowercase `type=` and logs only a journal warning."
- REPLACE "Undoing this removes the kill switch, so do it only for a qube that no longer needs one." WITH "Remove the kill switch only if the qube no longer needs it."
- DELETE "Step 1 tells you whether you're affected."
- REPLACE "Terminal 1 should stay silent. The rule works." WITH "Terminal 1 should stay silent."
- REPLACE "Whatever the maintainers decide, don't stop or restart `qubes-firewall` while qubes that must stay blocked are running behind it. Shut them down first." WITH "Shut down qubes that must stay blocked before stopping or restarting their `qubes-firewall` service."
- DELETE "If the maintainers want the documented behavior, the code change exists."
- REPLACE "The four commands change the dom0-wide value. That value governs only the global default disposable template." WITH "The dom0 setting governs only the global default disposable template."
- REPLACE "There is nothing to undo. The last command of the workaround already puts your number back." WITH "The last command restores your original number."
- REPLACE "If `qubes-core-agent` was updated after you copied the file, don't copy it back, because the copy holds the file of the older package." WITH "If `qubes-core-agent` was updated, don't restore the older package's file."
- REPLACE "A client qube of classic Split-GPG, the `qubes.Gpg` service, can make the vault treat a key as ultimately trusted if that key is already in the keyring of the vault." WITH "A classic Split-GPG client (`qubes.Gpg`) can make the vault ultimately trust any key already in its keyring."
- REPLACE "Then check whether trust was already planted. Run this in the vault qube, in bash, as the user that owns the keyring. It uses `<(...)`, which plain `sh` doesn't have." WITH "Check for planted trust in the vault qube as the keyring owner. Use bash because plain `sh` lacks `<(...)`."
- REPLACE "This was shown in a test harness, not on a live desktop, so there is no live test to run here." WITH "This was shown only in a test harness. There is no live test here."
- DELETE "This is a harness result, not a test on a live desktop."
- REPLACE "If a very long number is printed, you are affected: the value is accepted. If `None` is printed, the value is rejected and the fix is in." WITH "A very long number means the parser accepted it and you're affected. `None` means the fix rejected it."
- REPLACE "Nothing tested prevents this before the fix. You can only recover." WITH "Until the fix, only recovery has been tested."
- REPLACE "They tell you what Xen sees. They don't show a problem." WITH "These values describe what Xen sees, not a fault."
- REPLACE "Only the last `rd.qubes.hide_pci=` option on the dom0 kernel command line takes effect. The devices named in earlier ones stay with their dom0 drivers." WITH "On the dom0 kernel command line, devices in earlier `rd.qubes.hide_pci=` options stay with their dom0 drivers."
- REPLACE "The loop hides error messages, so a qube whose read fails is left out." WITH "The loop hides errors and omits qubes it can't read."
- REPLACE "Take the right to start disposables without a prompt away from untrusted qubes." WITH "Prevent untrusted qubes from starting disposables without a prompt."
- REPLACE "The setting makes the menus and tooltips of that qube ordinary windows. It applies from the next start of the GUI daemon of that qube." WITH "The qube's menus and tooltips become ordinary windows when its GUI daemon next starts."
- REPLACE "A device that is not created can't be attacked. This follows by construction and was not tested." WITH "Omitting a device removes that attack path by construction. This was not tested."
- REPLACE "Use the procedure in [10.1](#101-preloaded-disposables-keep-the-firewall-rules-they-started-with), which was run live. It also has the check that it worked." WITH "Follow the live-tested procedure and verification in [10.1](#101-preloaded-disposables-keep-the-firewall-rules-they-started-with)."
- REPLACE "Two scripts, `qubes.USBDetach` and `usb-import`, contain a mistake with the shell exit status. A failed status lookup then counts as exit status 0." WITH "`qubes.USBDetach` and `usb-import` treat a failed status lookup as exit status 0."
- REPLACE "The command below re-runs the model tests of this repository. They ask whether a bug could give an attacker control of the program counter, which is `RIP` or `EIP` on x86." WITH "These tests ask whether a bug could give an attacker control of the program counter (`RIP` or `EIP` on x86)."
- REPLACE "This replaces the keyring of the template for good. The old keyring is destroyed and can't be brought back, and keys that you added to it yourself are removed too." WITH "This permanently destroys the template's old keyring, including any keys you added."
- DELETE "They also give a VPN kill switch without a template edit."
- DELETE "The expected count is 0."
- REPLACE "For connections that are already open at that moment there is only a model result. In the model, the file forgets existing forwarded connections so that they can't keep using the `qubes-accel` fast path." WITH "Only the model tested open connections. The file cleared existing forwarded connections so they couldn't keep using the `qubes-accel` fast path."
- REPLACE "Until Wyng is patched, check the archive by hand before every Wyng run against storage you don't trust. That means before `wyng receive` and `wyng send`. It also means before a backup or restore with `wyng-util-qubes`." WITH "Until Wyng is patched, manually check archives on untrusted storage before every Wyng run, including `wyng receive`, `wyng send` and backups or restores with `wyng-util-qubes`."
- REPLACE "An earlier version of this check joined the two reads with `&&`. `qvm-features` exits with status 1 for a feature that is not set, so the second template was then not read at all." WITH "The old `&&` check skipped the second template when an unset feature made `qvm-features` exit with status 1."
- REPLACE "At the end of the workaround, its last command should print `0`, or `Failed to read` with exit status 2." WITH "The last command should print `0` or `Failed to read` with exit status 2."
- DELETE "This is intended behavior."
- DELETE "If you use such an interface qube, you can narrow its prompts with your own policy."
- REPLACE "The current second version of the script left `apt-get update` working. The first version wrote a mirror address that failed." WITH "Version 2 kept `apt-get update` working. Version 1 wrote a broken mirror address."
- REPLACE "The same record shows one thing that neither the script nor the mailed patches change." WITH "The same record shows an unresolved problem in both fixes."
- REPLACE "The findings below were tested on Qubes OS 4.3.2 running as a KVM guest, and KSM was on at the KVM host." WITH "Tests ran on Qubes OS 4.3.2 under KVM with KSM enabled on the host."
- REPLACE "Proof, from Qubes OS 4.3.2 under KVM:" WITH "Proof:"
- REPLACE "R4.3 keeps the LVM of dom0 away from disks that qubes write. It does so with the devices file `/etc/lvm/devices/system.devices`." WITH "R4.3 uses `/etc/lvm/devices/system.devices` to keep dom0's LVM away from disks that qubes write."
- REPLACE "This was tested as a repair on a system that already had the pool. It was also tested right before and right after `pvcreate` when a pool was added." WITH "This was tested on an existing pool and immediately before and after `pvcreate` for a new pool."

### Reader

1. This is a guide for Qubes OS 4.3.2 users to check whether known problems affect their systems and what they can do about them. It starts with official updates, then covers problems that remain, including which workarounds were tested and how to undo them.

2. Users can lose protections they believe are still in place. For example, named disposables can lose their firewall rules after a restart, a VPN qube can send DNS traffic outside the tunnel, and a qube can keep recording after the microphone appears detached. Other problems affect only particular hardware, optional components or community configurations.

3. The guide gives commands to check exposure, apply workarounds, verify the result and restore previous settings. It distinguishes released fixes from proposed patches and explicitly withdraws earlier advice that lacked evidence or could cause harm.

4. Official updates fix only some of the problems. Users need to know what remains exposed, whether a workaround changes normal behavior, and whether anyone has actually tested it. Grouping the contents by component lets readers go directly to their setup.

5. I would check three things before merging:

   - In 0A, why does the loop that changes `kernelopts` proceed when reading the existing value fails? The instructions warn about losing options only after the write.
   - In 8 and 21.2, do the firewall commands stop if shutting down the VPN qube fails? Both sections warn that resetting the rules briefly allows all traffic, but the command blocks continue after a failed shutdown.
   - In 25.2a, how does a reader distinguish a qube-controlled loop device from a legitimate loop-backed volume before removing every matching entry from the LVM devices file?

6. I would have skimmed these sentences because they describe attribution, patch history or internal review rather than what the reader needs to do:

   - “Our packaging PR `qubes-linux-kernel#1427` was closed without a merge because the maintainer applied XSA-546 directly.”
   - “We closed #11328 on 12 December 2026 after that update.”
   - “None of the advisories in this table credits us.”
   - “The fix was also queued for Linux stable on that day.”
   - “So the maintainer removed the packaging patch again on 15 December 2026 as "Already included upstream" (commit).”
   - “The commit is unit-tested and was reviewed by two models.”
   - “Until 14 December 2026 this section called the behavior a leak.”
   - “We closed our own PR `#242` in its favor.”
   - “Models used: text and undo tests by Claude Fable 5.2, revisions by Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, findings and patches by the models named in the linked records.”

7. There is no collapsed “Testing and verification” section in this rendering. I would open the linked test records for the workarounds that change firewall rules, boot settings or storage configuration. I particularly want to see whether the tests followed the published command order and restored non-default settings.
