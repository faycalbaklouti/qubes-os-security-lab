# XEN-BAREMETAL-20261221: summary

## For the orchestrator first

intlab's SSH host keys changed once, at 11:30:13 UTC on 21 Dec. In the first Xen boot, cloud-init took the boot for a new instance and generated new keys (cause and fix in NOTES.md, step 2). cloud-init is now disabled on intlab, so the keys stay.

The shared `/root/.ssh/known_hosts` on aws2 still has the old keys, so `ssh intlab` fails there with `REMOTE HOST IDENTIFICATION HAS CHANGED` until intlab's three entries are replaced. I didn't edit that file, because the brief limits this lane to intlab and its record folder. This lane pinned the new keys in its own file after checking that they belong to intlab (the previous boot in intlab's journal is the boot I rebooted from, and `/boot/xen-4.22.0.gz` has the hash of my build). To replace the entries:

```
ssh-keygen -R "$(ssh -G intlab | awk '/^hostname /{print $2}')" -f /root/.ssh/known_hosts
cat /srv/lanes/XEN-BAREMETAL-20261221/tmp/intlab_known_hosts >> /root/.ssh/known_hosts
```

The new fingerprints:

```
256  SHA256:4rf6WFPxWU5rmKoq/+UsirLY5ejyNX3gdCWxbAMyzgc (ED25519)
256  SHA256:t2ANlkcVsXW/eqvxc1YL5VVZFmcQuI5X3fR8j4gIxiQ (ECDSA)
3072 SHA256:03ibax1J5TTpIqugbuI5SHfjxlcci1jsan6DEJpoy9M (RSA)
```

cloud-init printed the same fingerprints to the serial console at 11:30:14 UTC, under Xen, between `-----BEGIN SSH HOST KEY FINGERPRINTS-----` lines. Finding them in the instance's console output checks the keys independently. It also confirms that Xen's serial console reaches the AWS console output, which I couldn't check from inside the host.

## Result

Done. Xen 4.22.0 with the qubes-vmm-xen main patches (the kit's r44, release build) boots on intlab's hardware with Ubuntu 24.04 as a PV dom0. It runs HVM and PV guests: XTF `test-hvm64-example` and `test-pv64-example` passed in both Xen boots. Plain Ubuntu is still the GRUB default, and intlab is back in it. The recipe for lanes is `/srv/qubes-lab/xenbm/README.md` on intlab, with a copy here.

| Boot | Kernel up (UTC) | Result |
|---|---|---|
| Xen, first one-time boot | 11:25:58 | Xen 4.22.0 with `hvm` and `hap` in `virt_caps`, XTF passed. cloud-init changed the host keys (above). |
| Xen, second one-time boot, with `tsx=0` as a one-boot option | 12:07:49 | `tsx=0` reached Xen (`TSX-` instead of `TSX+`) and was cleared after use. The keys stayed the same, and XTF passed. |
| Plain Ubuntu, normal reboot | 12:25:01 | SSH back 826 s after the reboot command with the same keys. `quiet` on the command line, cloud-init disabled, no failed unit. |

What the two leads need to know:

- IA32_VMX_MISC reads `0x7004c1e7` on all 96 threads under plain Ubuntu, so bit 30 is set. Xen doesn't print this MSR, and dom0 can't read VMX MSRs under Xen.
- The CPU has TSX_CTRL and no TAA_NO, so it is TAA-affected. Xen keeps TSX on (`TSX+`) because `smt=off` and VERW flushing are in use, and `tsx=0` for one boot turns it off (`TSX-`). HVM guests get `rtm` by default and `hle` only in the max policy.

## Where the work differs from the brief, and why

| Brief | What I did | Why |
|---|---|---|
| `console=com1 com1=115200,8n1` | `console=com1 com1=115200,8n1,0xe9c00000,0,8f:00.0`, and dom0 gets `8250.nr_uarts=0` | A c5.metal has no legacy COM1 at port 0x3f8. ACPI SPCR and Linux put the serial console on Amazon's MMIO UART at PCI 8f:00.0. |
| The kit's Xen options | The same, without `noreboot` | On bare metal, a crash must reset the host so that it comes back in plain Ubuntu. |
| Plain Ubuntu entry unchanged | `quiet` added to the plain Ubuntu boot (`/etc/default/grub.d/90-xenbm.cfg`) | Without it, Ubuntu writes about 190 KB to the serial console in its first seconds, which would push a Xen crash log out of the console window after the reset. |
| Nothing about cloud-init | cloud-init disabled; its netplan (`dhcp6`) and apt mirror changes from the Xen boot undone | Under Xen, cloud-init doesn't recognise AWS and regenerates the host keys on every switch between Xen and Ubuntu, after a 4-minute wait. |
| Boot Xen once | Two one-time Xen boots, then a normal reboot to Ubuntu | The second Xen boot, with `tsx=0` as a one-boot option, checked that option and that the host keys stay with cloud-init disabled. The README relies on both. It cost one extra reboot of about 15 minutes. |
| README contents | Also a `LOCK` convention, stock copies of both hypervisors in `stock/`, and the host key fingerprints | A reboot or a patched hypervisor on this one host affects every lane that uses it. |

## Not verified

- That Xen's console output reaches the AWS console output (see above). Xen registered the serial console and printed no UART error.
- Xen's reset after a panic. The brief rules out crash tests. Xen's panic path ends in the same `machine_restart()` as a normal reboot from Xen, which worked twice.
- In the README, a real patch with `patch` and `patch -R`, the stock restore, the tool rebuild, the `LOCK` file and the 25-minute branch of the wait loop didn't run. Everything else in it did (NOTES.md, step 6).

## Model record

Every step ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5`). At about 12:30 UTC every model field in this lane's transcript (`/srv/lanes/XEN-BAREMETAL-20261221/out.jsonl` on aws2) named it: 328 times `claude-opus-5-5` and 6 times `anthropic/claude-opus-5-5`. No refusal-fallback model answered.

| Step | Model |
|---|---|
| Survey of intlab, the kit and the Xen source | Claude Opus 5.5 |
| Build recipe (`build-xen.sh`), GRUB entries (`42_xenbm`, `90-xenbm.cfg`), `xen-check.sh` | Claude Opus 5.5 |
| Build, install and boots of Xen | Claude Opus 5.5 |
| Host key and cloud-init diagnosis and fix | Claude Opus 5.5 |
| XTF runs | Claude Opus 5.5 |
| NOTES.md, README.md, SUMMARY.md | Claude Opus 5.5 |

Nothing in this lane is meant for submission, and no other model reviewed the scripts.

## Files

On intlab, `/srv/qubes-lab/xenbm/`: `README.md`, `bin/build-xen.sh`, `bin/xen-check.sh`, `grub/42_xenbm`, `grub/90-xenbm.cfg`, `stock/`, and in `logs/` the build logs, the check reports, and the Xen, dom0, guest and cloud-init logs of each boot.

Here: `NOTES.md` (commands and output of each step), `README.md` (a copy), `files/` (copies of the four recipe files), `logs/`, `SUMMARY.md` and `STATUS`. `logs/` holds the build logs, the check reports and the Xen and dom0 logs of each boot, the XTF guest logs and a cloud-init excerpt, with IP addresses, the host name, the instance id and MAC addresses masked.

`style-check --kind issue` on the README: its FAILs are the rules for public posts (internal host names and paths, process words, KSM outside a timing claim, the disclosure line). This README is an internal lab recipe, like the kit's. I fixed all of its sentence-level WARNs, and none is left.
