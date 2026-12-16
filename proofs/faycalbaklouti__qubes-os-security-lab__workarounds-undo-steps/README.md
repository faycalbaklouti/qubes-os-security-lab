# Undo steps of the workarounds page, run on Qubes OS 4.3.2

Every setting that could be checked went back to its original value after the undo steps that the [workarounds page](../../advisories/WORKAROUNDS.md) now gives. A script ran them for twelve sections on Qubes OS 4.3.2 on 14 December 2026. In the first try, the undo of section 4 reset the net qube of the test disposable to the default instead of setting its explicit value back (both were `sys-firewall` on that system). So the page now says to write the old value down and set it again. An empty directory stays behind after 9, 21.1 and 21.2.

For each section, the script recorded the original state, applied the workaround on the test qubes, ran the undo and compared the state with the original.

Tier: live, Qubes OS 4.3.2 running in a virtual machine under KVM, test qubes only. This is not a security test. It shows whether the settings go back. It does not show that a workaround stops an attack. The page links the traces for that.

## Environment

| Item | Value |
|---|---|
| Qubes OS | 4.3.2 (R4.3), dom0 in a virtual machine under KVM |
| Xen | 4.19.6 (`xen-hypervisor` 4.19.6-7) |
| dom0 kernel | 6.18.66-2.qubes.fc41 |
| dom0 packages | `qubes-core-dom0` 4.3.53-1, `qubes-core-admin-client` 4.3.36-1, `qubes-core-qrexec-dom0` 4.3.15-1, `qubes-gui-daemon` 4.3.20-1 |
| Test template and its three app qubes | Based on a clone of `fedora-44-xfce` with `qubes-core-agent` 4.3.48-1, `nftables` 1.1.6-2, `systemd` 259.10-1 and the qube kernel 6.18.66-2 |
| Kernel samepage merging | Off in dom0, as `run.log` shows. On in the machine that runs the virtual machine, read from its settings and not in these logs. It does not matter for this test, because the test compares settings, not timing or memory. |
| Time | 14 December 2026, 21:20 to 21:47 UTC, and the policy check at 22:11 UTC |

## Test qubes

| Name in the logs | What it is, and what it stands in for |
|---|---|
| `test-template` | A clone of `fedora-44-xfce`. It is the template of the three app qubes below and stands in for both Whonix templates in 23.2. |
| `test-net` | An app qube that provides network, behind `sys-firewall`. It stands in for the net qube of 0A, `sys-vpn` in 8 and 21.2, the firewall qube of 9 and `sys-dns` in 21.1. |
| `test-app` | An app qube behind `test-net`. It is the client qube, and `untrusted` in 2 and 17.2. |
| `test-hvm` | An app qube in HVM mode with no net qube. It is the HVM qube of 18.1. |
| `test-disp` | A named disposable of `default-dvm` that was never started. It is the named disposable of 4, and the `audiovm` reset of 24.5 ran on it. |

The test system is shared, so the qubes had unique names during the run. In the logs each name was replaced by its role name above. Nothing else in the logs was changed. The four qubes that were started got `maxmem 800` and `qrexec_timeout 300`.

## How it was run

A script in dom0 printed each command and then ran it. Commands for a qube went through `qvm-run --pass-io`. A command block of the page was copied into the qube as a file and run with `bash`. The script replaced the qube names in the blocks with those of the test qubes. In 21.2 it also filled the placeholders for the server with the documentation address 203.0.113.10 and port 51820. These were the only substitutions in the copied blocks. In 8 and 21.2 the script wrote the file inside the VPN qube before it applied layer 1.

Each log line that starts with a time shows where the command ran: in dom0, or in a qube as the named user. `[exit status N]` follows the output. A line `# CHECK <probe> same output as in the original state: yes` compares one probe after the undo with the same probe before the workaround. Probes named `gw-` concern `test-net`. Probes named `app-` concern `test-app`. Probes named `tpl-` concern `test-template`. Some of them read a property of the qube in dom0. The `d-` probes belong to 21.1 and 21.2.

The files are [`run.log`](run.log) for the main run and [`run-section4-netvm.log`](run-section4-netvm.log) for a second, short run for section 4. [`policy-lint.log`](policy-lint.log) is a syntax check of the policy lines that the page prints.

## Results

Each row first gives the state with the workaround, then the state after the undo.

| Section | With the workaround, then after the undo |
|---|---|
| 0A | `kernelopts` has the two options. After a restart, `max_queues` is 1 and `hash_cache_size` is 0.<br>After `qvm-prefs -D` and a restart they are 2 and 64 as before, with the same kernel command line. Setting the value that was written down gave the same property value. That form was checked without a restart. |
| 2 | The feature `gui-override-redirect` is `disabled`.<br>After `qvm-features -D` it is unset as before. The effect on window borders was not checked, see below. |
| 4 | Example A leaves one `drop` rule and writes `firewall.xml`. `netvm ''` clears the net qube.<br>After `qvm-firewall reset` the default rule is back. After `qvm-prefs test-disp netvm sys-firewall` the net qube is as before (second log). In the first log, `qvm-prefs -D` reset it to the default, see below. Whether `reset` leaves `firewall.xml` in place was not checked. |
| 8 | Layer 1 leaves one `accept` rule for the server and an empty `ipv6` feature. With layer 2 the service is `active` and the table `inet vpn_killswitch` is loaded.<br>Afterwards the service, the unit file and the rule file are gone, the table is absent, and the rule list and the feature are as before. |
| 9 | While `qubes-firewall` is stopped, the table `inet qubes-firewall-failclosed` is loaded. Starting the service removes it.<br>Afterwards both files are gone, and stopping the service loads no table. |
| 10.2 | Line 24 reads `== arg.encode():`, and `rpm -V` reports the file as changed.<br>Afterwards the file has its old SHA-256, and `rpm -V` reports nothing for it. The copy in `/root` stays. |
| 17.2 | `default_dispvm` is set to an empty value.<br>After `qvm-prefs -D` the property is at its default again. The default on this system was already `None`, so only the `D` marker of the property line changed. |
| 18.1 | With `virt_mode pvh` the qube reports `PVH` and has no `-dm` domain.<br>With `virt_mode hvm` it reports `HVM` and the `-dm` domain is back, as before. |
| 21.1 | The table `inet sysdns-failclosed` and the rule in `custom-input` are loaded, and `route_localnet` is 1. No resolver was installed in `test-net`, and the client could not resolve `example.com`.<br>Afterwards the table and the rule are gone, `route_localnet` is 0, and the lookup works as before. |
| 21.2 | The layer 1 rule is as in 8. The table `inet vpn-failclosed` is loaded. With both layers loaded and no tunnel, the client could not resolve `example.com`.<br>Afterwards the table is gone, the rule list is as before, and the lookup works as before. |
| 23.2 | The feature `anon-timezone` is 1 on `test-template`. In `test-app`, `qubesdb-read /qubes-timezone` fails.<br>After `qvm-features -D` and a restart it prints `UTC` as before. |
| 24.5 | `audiovm ''` clears the property on `test-disp`.<br>After `qvm-prefs -D` it is `dom0` by default, as before. |

Four comparisons say `NO`, from three causes. The first is the `netvm` comparison in the first log. That undo step was wrong and is now fixed on the page, as described next. In the second, the probe for the GUI daemon found no configuration file in any boot, so it compared two error messages. In the third and fourth, the directory `/rw/config/qubes-firewall.d` exists and is empty after the undo of 21.1 and 21.2. Both compare with the original state, from before 21.1, when the directory didn't exist yet. Section 21.1 created it, and 21.2 used it again. All other comparisons say `yes`.

## What the run changed on the page

1. Section 4. Both named disposables created for this test had an explicit `netvm` value right after they were created. In the first log, the property line after the reset is marked `D` for a default value. The original line is marked `-` for an explicit one. Both lines name `sys-firewall` only because that is also the default net qube of this system. The page now says to write the value down and set it again, and the second log shows that this gives the original line.
2. Sections 0A, 8, 9, 21.1 and 21.2. While `test-app` was running, the shutdown of `test-net` failed. The message was `qvm-shutdown: error: Failed to shut down: test-net`. The page now says to shut down the qubes that use a net qube before it is restarted.
3. Section 21.2. The new qube had no directory `/rw/config/qubes-firewall.d`. The page now says to create it before copying the file.
4. Sections 9, 21.1 and 21.2. After the undo an empty directory stays behind. The page says so.

## Not covered

- No VPN client, tunnel or DNS resolver was installed. The run shows that the rules load and go away again. It does not test them against a leak.
- Sections 2 and 18.2: this system had no GUI daemon configuration file for the test qube in any boot, so only the feature value was checked. The file would be `/var/run/qubes/guid-conf.<xid>`. Why it was missing was not checked. [Trace 42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) shows the file on a system with a desktop. Unsetting the feature of one qube is the same step in 2 and 18.2 and was run. The global form of 18.2 was not.
- In 2, 17.2, 18.2, 23.2 and 24.5 the values were at their default or unset before the workaround. The qubes of 4, 8 and 21.2 had only the default firewall rule, and the qube of 8 had no `ipv6` feature. So the run shows only the way back to a default, except for the net qube of 4, which was set back to its explicit value. Putting back other values or rules of your own was not tested.
- 23.2 and 24.5 ran on stand-ins: one Fedora template for both Whonix templates, and a named disposable for the qubes of 24.5. No `sys-audio` qube was used.
- In 8 and 21.2 the page gives layer 1 first and then says when to start the VPN qube again. That order was not run. The script wrote the file inside the VPN qube before it applied layer 1, as [How it was run](#how-it-was-run) says.
- No policy file was installed, because the test system is shared. That leaves out the policy parts of sections 3, 14.1, 17.2, 17.4, 24.5 and 25.4. For all of them except 24.5, the policy lines were only checked with `qubes-policy-lint`, as files outside the policy directory. All five files passed. In the lines of 17.4 the placeholders were replaced by example names.
- These were not run at all: the GRUB changes of 15 and 16.1, the PAM change of 17.3, and the trust reset and the policy changes of 11. Nor were these single settings and files: the `modprobe.d` variant of 0A, the feature of 18.3, the option of 23.1, the `pf.conf` line of 23.3 and the microphone mute of 24.1. The same holds for the `netvm` step of 24.5, the `unbound.conf` line of 24.6 and setting a removed feature or IP address back in 3. For each of them the page says that its undo was not tested. The example rules of 24.2 were not run either, and the page says so.
- In boot 6 the first name lookup started at 21:36:26 and ended with exit status 2. The next command, a second lookup, started at 21:40:48 and was stopped, which is the `Terminated` line in the log. The command after it ran at 21:41:27.

## Clean-up

All five test qubes were removed. After the main run, `qvm-ls` listed none of them, no logical volume of theirs was left and no device-mapper device was suspended. After the second run, which created and removed the named disposable again, `qvm-ls` listed none. No dom0 package, policy file or global setting was changed. The five scratch files of the policy check were in a work directory outside `/etc/qubes/policy.d`. The last command in [the policy log](policy-lint.log) found no file in the policy directory whose name contains `hardened` or `30-user`. That check can't cover the fifth file, `50-config-input.policy`, because dom0 has its own file of that name there. The removal of the work directory is not in the log. Two qubes of the system were used and not changed. One was `sys-firewall`, the net qube of `test-net`. The other was `default-dvm`, the template of the named disposable.

Models used: test design, run and first text by Claude Fable 5.2, revisions by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
