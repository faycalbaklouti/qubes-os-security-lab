# FACTS: QubesOS/qubes-core-admin-linux#251 (for the prose step)

Written after the shape round, from the final diff (commit 32b4331d, tree 5ba87bf2) and the proof pages. The prose step writes the body again from this list (D1.1, D2.9); the body on the PR now was last edited by Gemini 4 Carbon (12 Dec 17:27 UTC, attribution record), so none of it is reused. Title unchanged: `dracut: honour repeated rd.qubes.hide_pci options [bug:mid]`.

| Step | Fact | Place |
|---|---|---|
| Symptom | When the option that hides PCI devices from dom0 (`rd.qubes.hide_pci=`) is given more than once on the kernel command line, only the devices in the last occurrence are hidden. Devices in earlier occurrences stay bound to their dom0 drivers, without a warning. | V, first (sentence 1 without code names) |
| Who and when | Users who give the option more than once, for example one option per device. Hiding a device that should stay away from dom0 silently fails at boot. | V |
| Cause | The dracut hook reads the option with `getarg`, which returns only the last occurrence. | V |
| Change | The hook now collects the values of all occurrences with `getargs` and passes them to the comma-separated list handling it already has. A bare option without a value is still ignored. | V |
| Why this design | dracut's own helper, in the one hook that reads the option; the existing parsing and checks stay. | V, one clause at most |
| Behaviour change | Values in earlier occurrences are now used, so an invalid value there stops the boot, as a single invalid option already does. | V (changes the merge decision) |
| Limitation | `rd.qubes.hide_pci=rd.qubes.hide_pci` (a value equal to the option name) is now ignored like a bare option; stock stops the boot on it. | F or P (proof page) |
| Related case | `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci` (a list, then a bare option) hides nothing on stock and `00:1f.2` with this change. | P |
| Verification 1 | 12 Dec: RPMs built from the base `a2ff2c3` and from this tree; initramfs rebuilt with `dracut -f --hostonly --no-compress`; dom0 rebooted with `rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3` in a Qubes OS 4.3.2 dom0 running in a KVM virtual machine. Stock left `00:1f.2` on `ahci` and hid only `00:1f.3`; this tree bound both to `pciback`. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251/README.md | V (one sentence and the link); its table and the before/after logs in F |
| Verification 2 | 15 Dec: no-hostonly initramfs images built by dracut 103 (as in dom0) from stock, this tree and this tree with the commit reverted; the hook's option handling run from each image with its own tools for nine command lines. Stock and revert keep only the last list; this tree keeps both; six other command lines give the same result in all three. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c78b361b7643a28ba3aaaf110ee283a5e9d426c7/proofs/QubesOS__qubes-core-admin-linux__251-nohostonly/README.md | V (one clause) or F |
| UKI | A unified kernel image wraps the same initramfs file (`uki-generate`). | X, or F if a reviewer would ask |
| Not tested | A dom0 reboot on bare metal. | V, the one untested item |
| Release | R4.3 is affected (same hook on release4.3); the commit cherry-picks cleanly onto release4.3 261db2e (checked 15 Dec). | F or X (D2.3: only if a backport is needed) |
| References | `Fixes QubesOS/qubes-issues#11359` in the PR text | V, trailer |
| Models | `Models used: finding by an unrecorded model, patch by Claude Opus 5.5, verification by Claude Opus 5.5, review by Gemini 4 Carbon, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by <prose model>.` (the commit message of 15 Dec is by Claude Opus 5.5; the earlier body text by Gemini 4 Carbon is replaced) | V, trailer, then `Written with AI assistance.` last |

Facts left out on purpose: merge checks with other open PRs, the dracut 107 harness of 10 Dec, host and kernel versions beyond the release.
