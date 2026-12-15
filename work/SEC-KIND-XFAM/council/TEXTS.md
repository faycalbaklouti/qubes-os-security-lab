# TEXTS (arbiter round): exact edits per item, 27 to apply

Each block: target, new title, placement relative to the raw `anchor` (occurs once), the paragraph exactly as inserted, and exact replacements in the same edit (each occurs once). QubesOS/qubes-issues#11391 and QubesOS/qubes-builderv2#273 are not edited. Checker result before and after each edit: check-report.json.

## QubesOS/qubes-builder-gentoo#15

New title: prepare-chroot-base: use HTTPS and parse gpg --decrypt [sec:low]

Anchor (raw): `` Someone on the network path can make `prepare-chroot-base` a ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who controls the network path of a template build needs no signing key. Only builds of a Gentoo template are affected, and R4.3 publishes no Gentoo template ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)). Shown: in the Qubes CI container, stock `c668a71` accepted a `.DIGESTS` made of a Gentoo-signed file plus an unsigned SHA512 line, and it extracted the modified stage3. With the fix, `prepare-chroot-base` rejected that `.DIGESTS`.

## QubesOS/qubes-core-agent-windows#21

New title: vm-file-editor: fix temp path separator and use an explicit editor [sec:mid]

Anchor (raw): `` In a Windows qube, `qubes.OpenInVM` (`vm-file-editor.exe`) s ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised qube can run commands in another qube, the Windows qube, by sending a batch file once the user approves the `qubes.OpenInVM` prompt, which doesn't show the file name. Only Windows qubes with Qubes Windows Tools installed are affected, and the tools are optional. Shown: on Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, `payload.bat` sent with `qvm-open-in-vm` wrote a marker file and started Calculator. With the fix, `vm-file-editor.exe` opened the batch file in Notepad.

## QubesOS/qubes-core-agent-windows#20

New title: open-url: open only http(s)/ftp URLs, bound line length [sec:mid]

Anchor (raw): `` In a Windows qube, `open-url.exe` passed up to 4096 bytes fr ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised qube allowed to call `qubes.OpenURL` can run programs in another qube, the Windows qube. The default policy asks first, and the prompt doesn't show the URL. Only Windows qubes with Qubes Windows Tools installed are affected, and the tools are optional. Shown: on Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, a Fedora qube started Calculator with two requests and `cmd.exe` with a third, each without arguments. With the fix, `open-url.exe` refused all three.

## QubesOS/qubes-issues#11364

New title: Qubes Windows Tools: qubes.OpenInVM executes .exe and .bat files sent by the calling qube [sec:mid]

Anchor (raw): `` In a Windows qube with Qubes Windows Tools installed, `qubes ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised qube can run commands in another qube, the Windows qube, once the user approves the `qubes.OpenInVM` prompt. Only Windows qubes with Qubes Windows Tools installed are affected, and the tools are optional. Shown: on Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, `payload.bat` sent with `qvm-open-in-vm` ran its commands (QubesOS/qubes-core-agent-windows#21).

Replacements in the same edit:

- old: "running it under Wine 10.0 (not tested in a live Windows qube)."
  new: "running it under Wine 10.0. The live run in a Windows 11 qube with Qubes Windows Tools 4.3.0-1, with `payload.bat`, is in QubesOS/qubes-core-agent-windows#21."
  why: Was stale: the live Windows run exists. Expected behavior (quoted by Atrate) is untouched.

- old: "qvm-open-in-vm win payload.exe"
  new: "qvm-open-in-vm win payload.bat"
  why: The live Windows 11 run used payload.bat; payload.exe ran only under Wine. This string occurs once, in Steps to reproduce.

- old: "`payload.exe` (or `payload.bat`) executes in `win`,"
  new: "`payload.bat` (or `payload.exe`, under Wine) executes in `win`,"
  why: Actual behavior led with payload.exe, which ran only under Wine; the live Windows run used payload.bat.

## QubesOS/qubes-core-admin#1015

New title: dispvm: refresh preloads on template firewall or tag change [sec:mid]

Anchor (raw): `` Updating a disposable template's firewall rules or tags does ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a disposable preloaded before the user tightens the template's firewall keeps its old network access when it is handed out. Untrusted content opened in it can bypass the new rules and reach destinations they block. R4.3 initial setup [preselects](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623) preloaded disposables on machines with at least [15 GB of RAM](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194). Shown: on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, after a `drop` rule was added to the template, `qvm-run --dispvm` still ran in the waiting preload, and all 3 pings came back. With the fix, qubesd replaced the preload, and no ping came back.

Replacements in the same edit:

- old: "| Pings from `qvm-run --dispvm` | 3/3 left the NetVM | 0 |"
  new: "| Pings from `qvm-run --dispvm` | 3 of 3 answered | none answered |"
  why: The run recorded ping replies, not packets leaving the NetVM.

## QubesOS/qubes-app-linux-split-ssh#3

New title: start-agent: read .ssh-add-option without a -r test [sec:mid]

Anchor (raw): `` On a Fedora-based vault, `split-ssh-agent@.service` loads ke ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised client qube with access to the agent can sign with keys held in another qube, the vault, without the restrictions the user set for them. Only qubes-split-ssh setups with `.ssh-add-option` files in a Fedora vault are affected. Shown: on Qubes OS 4.3.2 with qubes-split-ssh 1.1.0, the client signed with all three restricted keys after a vault boot. One of them signed 47 s after the service started, although its lifetime was 30 s. With the fix, the agent refused the confirm-only and host-restricted keys, and the 30 s key signed at 17 s and was gone at 74 s.

## QubesOS/qubes-core-agent-linux#714

New title: firewall: match IPv6 protocol with meta l4proto [sec:low]

Anchor (raw): `` With IPv6 enabled, firewall rules with `proto=tcp`, `proto=u ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised qube can send traffic past the `drop` rules that its net qube enforces for it. Sending packets with an extension header needs `CAP_NET_RAW`, which root in a default app qube has. Only qubes with IPv6 enabled and `drop proto=...` rules are affected. IPv6 is off by default, and allow-list rules fail closed. Shown: on Qubes OS 4.3.2 with qubes-core-agent 4.3.48, all 4 packets with a Destination Options header passed the `drop` rules. The firewall dropped the same packets without that header, and with the fix it dropped all 4.

Replacements in the same edit:

- old: "Scope: IPv6 is off unless the `ipv6` feature is set. Sending such packets needs `CAP_NET_RAW` (as a normal user, `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`), which a default AppVM gives through passwordless sudo. Allow-list rule sets (`accept ...` then `drop`) are not bypassed.\n\n"
  new: ""
  why: The new paragraph states these three facts; the PR has no human comment.

## arkenoi/qubes-win-idd-driver#10

New title: Testbed kit: tag.Set @anyvm policy lets win-idd-mgmt open a shell in another qube, and screenshot service falls back to dom0 windows [sec:low]

Anchor (raw): `` Two `dom0` isolation bugs affect the optional developer test ``

Placement: Insert as the new first paragraph, right before paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: with either bug below, a compromised win-idd-mgmt qube can get out of the testbed and reach another qube or dom0. Only the optional developer testbed scripts are affected, not the user RPM. Shown: on Qubes OS 4.3.2, `win-idd-mgmt` opened a shell in an unrelated qube and received a PNG of a dom0 window (arkenoi/qubes-win-idd-driver#11).

## QubesOS/qubes-core-admin-client#543

New title: backup: drop restore-only tags from restored qubes [sec:low]

Anchor (raw): `` During a paranoid-mode restore, the DisposableVM may set tag ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who controls a backup that the user restores with `--paranoid-mode` can leave `backup-restore-mgmt` on a restored qube, because the restore disposable applies the tags that the backup lists. This matters only with `--paranoid-mode`, the mode meant for untrusted backups, and that option is off by default. Shown: on Qubes OS 4.3.2 with qubes-core-admin-client 4.3.36, the restored qube kept the tag and listed all qubes with `admin.vm.List`. With the fix, the call was refused.

Replacements in the same edit:

- old: "Not tried: a backup whose `qubes.xml` already carries the tag."
  new: "Not tried: a restore with a modified restore disposable."
  why: The old line contradicted the test paragraph above it, whose backup already carried the tag. Before this PATCH, align the "Not covered" line of the linked proof README (tracker) with this sentence.

## QubesOS/qubes-issues#11392

New title: qvm-create-windows-qube: install.sh checks signature of 2019 root commit instead of HEAD [sec:mid]

Anchor (raw): `` `install.sh` verifies the OpenPGP signature of the 2019 root ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who controls the GitHub repository that `install.sh` clones can put code into `/usr/bin` in dom0 without any maintainer signing key. `install.sh` prints "Good signature" for the signed 2019 root commit, so checking the printed key doesn't help. Only users who install the tool with `install.sh` are affected. Shown: on Qubes OS 4.3.2, stock `install.sh` printed "Good signature" and installed a tampered `qvm-create-windows-qube` from an unsigned commit into dom0 (QubesOS/qvm-create-windows-qube#102).

Replacements in the same edit:

- old: " Not tested live on `dom0`."
  new: ""
  why: Was stale; the grounds paragraph points to the live dom0 run in QubesOS/qvm-create-windows-qube#102.

## arkenoi/qubes-dispvm-fetch#1

New title: --file / --sha256 mode extracts extra unverified tar members into dom0 [sec:low]

Anchor (raw): `` In `--file` / `--sha256` mode (`1cb87db8`), `receive()` extr ``

Placement: Insert as the new first paragraph, right before paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised disposable can write extra files into dom0 although only the hash of the requested file was checked. Only `--file --sha256` mode is affected, and the extra files have mode `0644` in the output directory. Shown: on Qubes OS 4.3.2, stock `1cb87db` wrote `planted-extra.txt` into dom0 next to the verified file (arkenoi/qubes-dispvm-fetch#2).

Replacements in the same edit:

- old: " Low priority because it requires an already-compromised disposable and extracted files are mode `0644`."
  new: ""
  why: The new paragraph carries the precondition and the 0644 limit.

- old: "Opening a PR that restricts single-file extraction (`39/39` bypass checks + `25/25` `hostile.sh` + real `curl`/`tar` pass; preserves `--git` multi-file clones)."
  new: "Fix: #2."
  why: Was stale: the PR is open.

- old: "Full output of the tests mentioned above (verbatim; only lab host names removed):"
  new: "Earlier tests with a simulated disposable outside dom0:"
  why: The sentence it referred to is gone; the fold below is the earlier non-dom0 harness.

## QubesOS/qubes-antievilmaid#49

New title: aem: validate label, refuse symlinks, harden mounts [sec:mid]

Anchor (raw): `` The AEM scripts only check that the AEM device label starts ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who has brief access to the AEM stick can relabel it `aem/../../../lib`, and the boot-time seal service in dom0 then mounts the stick over `/usr/lib`. That is the evil-maid access AEM is meant to detect. A symlink on the stick also makes a manual `anti-evil-maid-seal` run delete and write files in dom0. Only AEM setups are affected, and AEM is not installed by default. Shown: in a Fedora 41 VM set up like dom0 (LUKS2, emulated TPM 2.0), the signed anti-evil-maid 4.2.1 mounted the relabelled stick over `/usr/lib` at boot. A manual seal deleted a file and wrote sealed blobs through the symlink. The package built from this branch refused both.

## Whonix/onion-grater#16

New title: Group regex anchors, isolate opt-in profiles, fix merger [sec:mid]

Anchor (raw): `` Fixes the issues reported in #15. With any opt-in profile en ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised workstation can read those events, and the gateway (`sys-whonix` on Qubes-Whonix) needs only one opt-in profile and a second workstation. Shown: on Whonix 18 KVM images and on Qubes-Whonix 18, without the `HS_DESC` filter, workstation A received every `HS_DESC` event about workstation B's onion service and lookups. With the filter, A received none, except when B visited an onion that A had fetched itself before sending `SIGNAL NEWNYM` (the known limit below).

## QubesOS/qubes-issues#11382

New title: qubes-antievilmaid: ext4 label prefix check allows path traversal (aem/../../../...) during seal and unseal [sec:mid]

Anchor (raw): `` `anti-evil-maid` checks `[[ ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who has brief physical access to the AEM stick can change its label. That is the evil-maid access AEM is meant to detect. Only AEM setups are affected, and AEM is not installed by default. Shown: in a Fedora 41 VM set up like dom0 with an emulated TPM 2.0, the unseal step of the signed anti-evil-maid 4.2.1 accepted a stick labelled `aem/../../../lib`. The seal service then mounted it over `/usr/lib` (QubesOS/qubes-antievilmaid#49).

Replacements in the same edit:

- old: "(container simulation confirmed mounting over `/usr/lib`; no live TPM boot or `dom0` code execution demonstrated)"
  new: "(confirmed in a container simulation and in a VM boot with an emulated TPM 2.0 in QubesOS/qubes-antievilmaid#49, without demonstrating `dom0` code execution)"
  why: Said there was no TPM boot; the VM boot with an emulated TPM 2.0 is now shown.

- old: "a loop device; no TPM boot, no dom0 ("
  new: "a loop device, with no TPM boot and no dom0 ("
  why: Scopes the container note to that run.

## QubesOS/qubes-gentoo#41

New title: qubes.eclass: verify requested tag directly and fix netvm [sec:low]

Anchor (raw): `` This fixes two problems in the Gentoo overlay. `qubes.eclass ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who controls a Git mirror can make the build of a Gentoo template use an older signed version of a Qubes package than the ebuild requests. The attacker puts an unsigned newer tag on an older signed commit. Only Gentoo templates are affected, and R4.3 publishes none ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)). The attacker can only pick among versions the Qubes developers signed. Shown: in a gentoo-minimal chroot, the stock eclass accepted an unsigned tag `v4.99.0` on the signed `v4.2.26` commit. With the fix, it refused the tag.

## QubesOS/qvm-create-windows-qube#102

New title: install.sh: verify HEAD signature and clean up on exit/Ctrl-C [sec:mid]

Anchor (raw): `` `install.sh` checks the GPG signature of the 2019 root commi ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who controls the GitHub repository that `install.sh` clones can put code into `/usr/bin` in dom0 without any maintainer signing key. `install.sh` prints "Good signature" for the signed 2019 root commit, so checking the printed key doesn't help. Only users who install the tool with `install.sh` are affected. Shown: on Qubes OS 4.3.2, stock `install.sh` installed a tampered `qvm-create-windows-qube` from an unsigned commit into dom0. With the fix, it stopped at `git verify-commit HEAD`.

Replacements in the same edit:

- old: "GitHub web-UI merges or keys outside `maintainers.asc` will fail."
  new: "GitHub web-UI merges or keys outside `maintainers.asc` will fail. `install.sh` still imports `maintainers.asc` from the same clone. From reading the code, a commit signed with a key added there would pass the new check, but that case was not tested. With the fix, `install.sh` prints the key that signed `HEAD`, so a user who compares its fingerprint with the published one sees the foreign key."
  why: States the limit of the fix in the existing Caveat paragraph.

## QubesOS/qubes-issues#11358

New title: Paranoid backup restore can leave backup-restore-mgmt on a restored qube [sec:low]

Anchor (raw): `` After `qvm-backup-restore --paranoid-mode`, a restored qube ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who controls the backup can put the `backup-restore-mgmt` tag on a restored qube, because the restore disposable applies the tags that the backup lists. This matters only with `--paranoid-mode`, the mode meant for untrusted backups, and that option is off by default. Shown: on Qubes OS 4.3.2, the restored qube kept the tag (below), and in QubesOS/qubes-core-admin-client#543 it listed all qubes with `admin.vm.List`.

Replacements in the same edit:

- old: "This was found by reading the code; I have not run a restore with a modified DisposableVM. To check:"
  new: "A live restore of a backup that lists the tag is below and in QubesOS/qubes-core-admin-client#543. A restore with a modified disposable was not run. To check:"
  why: The new paragraph reports the live restores.

- old: "I have not shown any effect beyond the Admin API permissions this tag grants."
  new: "In QubesOS/qubes-core-admin-client#543 the restored qube used the tag to list all qubes with `admin.vm.List`. No other effect was shown."
  why: The new paragraph reports the admin.vm.List call.

## QubesOS/qubes-issues#11363

New title: Qubes Windows Tools: qubes.OpenURL starts local programs in the target Windows qube [sec:mid]

Anchor (raw): `` In a Windows qube with Qubes Windows Tools installed, `qubes ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised qube allowed to call `qubes.OpenURL` can run programs in another qube, the Windows qube, once the user approves the prompt, which doesn't show the URL. Only Windows qubes with Qubes Windows Tools installed are affected, and the tools are optional. Shown: on Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, a Fedora qube started Calculator and `cmd.exe` with requests ending in a NUL byte (QubesOS/qubes-core-agent-windows#20).

Replacements in the same edit:

- old: "running the binary under Wine 10.0 (not tested in a live Windows qube)."
  new: "running the binary under Wine 10.0. The live run in a Windows 11 qube with Qubes Windows Tools 4.3.0-1 is in QubesOS/qubes-core-agent-windows#20."
  why: Was stale: the live Windows run exists.

- old: "printf 'C:\\\\Windows\\\\System32\\\\calc.exe\\n' | qrexec-client-vm win qubes.OpenURL"
  new: "printf 'C:\\\\Windows\\\\System32\\\\calc.exe\\0' | qrexec-client-vm win qubes.OpenURL"
  why: The live Windows run used requests ending in a NUL byte; without it the request usually fails there (QubesOS/qubes-core-agent-windows#20).

## QubesOS/qubes-issues#11387

New title: qubes-gentoo: qubes.eclass verifies any tag on the target commit instead of the requested tag [sec:low]

Anchor (raw): `` `eclass/qubes.eclass` loops over `git tag --points-at= ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who controls a Git mirror can make the build of a Gentoo template use an older signed version of a Qubes package than the ebuild requests. Only Gentoo templates are affected, and R4.3 publishes none ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)). The attacker can only pick among versions the Qubes developers signed. Shown: in a gentoo-minimal chroot, the stock eclass accepted an unsigned tag `v4.99.0` on the signed `v4.2.26` commit (QubesOS/qubes-gentoo#41).

Replacements in the same edit:

- old: "(`nftables`, `conntrack-tools`, `python-daemon`)"
  new: "(`nftables`, `conntrack-tools`, `iproute2`)"
  why: Expected behavior asked for python-daemon, which the 4.2.38 agent no longer needs; QubesOS/qubes-gentoo#41 adds iproute2. Nobody quoted it.

- old: "Corrected 12 Dec: the harness output below labels the ebuild part \"FIREWALL FAIL-OPEN\". That label is wrong. A live run shows the current ebuild fails closed: nothing leaves the NetVM."
  new: "The harness output below labels the ebuild part \"FIREWALL FAIL-OPEN\". That label is wrong: a live run shows that the current ebuild fails closed and nothing leaves the NetVM."
  why: Drops the "Corrected 12 Dec" diary prefix; same facts.

- old: "So the current ebuild fails closed, and qubes-gentoo#41 alone still fails closed. But a template that has `conntrack-tools` without `python-daemon` forwards traffic the qube's firewall rules should drop. qubes-gentoo#41 is being updated to add both missing runtime dependencies, `net-firewall/conntrack-tools` and `dev-python/python-daemon`."
  new: "So the current ebuild fails closed. A template that has `conntrack-tools` without `python-daemon` and runs an agent older than 4.2.35 forwards traffic the qube's firewall rules should drop. The QubesOS/qubes-gentoo#41 rows in the table come from an earlier version of that PR. Its current version adds `conntrack-tools` and `iproute2` to the ebuild. The 4.2.38 agent built from it no longer needs `python-daemon`. A NetVM with that build passed the allowed pings and blocked the rest ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/README.md))."
  why: Was stale: QubesOS/qubes-gentoo#41 is updated and its live run passes.

- old: "The eclass tag-rollback part was not re-run live."
  new: "The eclass tag-rollback part was re-run for QubesOS/qubes-gentoo#41 in a gentoo-minimal chroot, with an unsigned `v4.99.0` tag on the signed `v4.2.26` commit."
  why: The new paragraph reports that re-run.

## QubesOS/qubes-issues#11372

New title: Preloaded disposables keep stale firewall rules and tags after template changes [sec:mid]

Anchor (raw): `` Changing a disposable template's firewall rules or tags does ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a disposable preloaded before the user tightens the template's firewall keeps its old network access when it is handed out. Untrusted content opened in it can bypass the new rules and reach destinations they block. R4.3 initial setup [preselects](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623) preloaded disposables on machines with at least [15 GB of RAM](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194). Shown: on Qubes OS 4.3.2 with `preload-dispvm-max 2`, the first two requests after the firewall change still returned HTTP 200.

Replacements in the same edit:

- old: "The fix itself is shown by the unit tests below, not by a live run."
  new: "The live run with the fix is in QubesOS/qubes-core-admin#1015."
  why: Was stale: #1015 has the live run with the fix.

- old: "The tag case is shown by unit tests only."
  new: "The tag case is shown live in QubesOS/qubes-core-admin#1015."
  why: Was stale: #1015 shows the tag case live.

## mirage/qubes-mirage-firewall#239

New title: OpenBSD-like NetVM (--ipv4-gw): dsthost= rules fail to resolve and unresolved drop rules fail open [sec:low]

Anchor (raw): `` In the documented OpenBSD-like NetVM topology (`AppVMs -> qu ``

Placement: Insert as the new first paragraph, right before paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised client qube can send packets past a drop rule for a host name in its net qube, the mirage firewall, whenever the firewall can't resolve the name. That happens in the OpenBSD-like topology, where the firewall has no uplink for its own lookups, and in normal setups when DNS lookups time out or fail. Only setups with a `drop dsthost=` rule ahead of an `accept` are affected. Shown: on Qubes OS 4.3.2, `main` at `80bdb884` forwarded TCP SYNs to the blocked address in both cases, with a Fedora qube standing in for the OpenBSD gateway ([results](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/244.md), [environment](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/README.md)).

Replacements in the same edit:

- old: "Update (12 Dec): item 2 (unresolved drop rules) is fixed in #242, tested end to end on Qubes OS 4.3.2. Items 1 and 3 need larger changes and are not in that PR."
  new: "palainp's open #244 addresses items 1 and 2, and an end-to-end run on Qubes OS 4.3.2 confirms it. #244 does not cover item 3."
  why: Was stale: #242 was closed unmerged on 13 Dec; palainp's #244 fixes items 1 and 2.

## arkenoi/qubes-win-idd-driver#11

New title: testbed: scope tag.Set policy and drop dom0 window fallback [sec:low]

Anchor (raw): `` Fixes the two optional testbed-kit bugs reported in #10: ``

Placement: Insert as the new first paragraph, right before paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: with either bug below, a compromised win-idd-mgmt qube can get out of the testbed and reach another qube or dom0. Only the optional developer testbed scripts are affected, not the user RPM. Shown: on Qubes OS 4.3.2, before the fix, `win-idd-mgmt` opened a shell in an unrelated qube and received a PNG of a dom0 window. With the fix, the tag and shell calls were refused, and the screenshot service returned no image.

## QubesOS/qubes-issues#11386

New title: qubes-builder-gentoo: raw awk on .DIGESTS after gpg --verify accepts unsigned appended hashes [sec:low]

Anchor (raw): `` `prepare-chroot-base` fetches Gentoo stage3 over plain `http ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: an attacker who controls the network path of a template build needs no signing key. Only builds of a Gentoo template are affected, and R4.3 publishes no Gentoo template ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)). Shown: in the Qubes CI container, stock `c668a71` accepted a `.DIGESTS` made of a Gentoo-signed file plus an unsigned SHA512 line, and it extracted the modified stage3 (QubesOS/qubes-builder-gentoo#15).

## Whonix/onion-grater#15

New title: Opt-in profiles let a workstation see other workstations' onion services [sec:mid]

Anchor (raw): `` Four bugs in `onion-grater` (`347c8f0a`) affect Qubes-Whonix ``

Placement: Insert as the new first paragraph, right before paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: through bug 4 below, a compromised Whonix-Workstation can read which onion services the other workstations on its gateway (sys-whonix on Qubes-Whonix) publish and look up. Only gateways that serve two or more workstations with one of the opt-in profiles are affected. Shown: on Qubes-Whonix 18 with the shipped onion-grater 3:14.4-1 and the Bisq profile, workstation A received all 39 `HS_DESC` events caused by workstation B's onion service and lookups ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d6b9a4618e18182c8dc6d745dcd107cac27d72a1/proofs/Whonix__onion-grater__16/qubes-whonix/README.md)).

Replacements in the same edit:

- old: "4. Cross-VM `HS_DESC` event observation remains open (filtering it broke legitimate clients in testing and was left out of the patch)."
  new: "4. `HS_DESC` events reach every workstation that subscribes to them, not only the one whose onion service or lookup they concern."
  why: Item 4 described a patch state; it now states the bug like items 1 to 3.

- old: "Tested patch (`22/22` unit tests pass, not booted in a live Whonix VM):\n- [34-whonix-onion-grater-isolation-and-merger-v2.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/34-whonix-onion-grater-isolation-and-merger-v2.diff)"
  new: "Fix: #16."
  why: Pointed to a superseded diff and said "not booted in a live Whonix VM" under a paragraph that reports the live run.

## QubesOS/qubes-issues#11396

New title: split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [sec:mid]

Anchor (raw): `` In a Fedora-based vault, `split-ssh-agent@<agent>.service` l ``

Placement: Insert as a new paragraph under "### Brief summary", right after its first paragraph (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised client qube with access to the agent can sign with keys held in another qube, the vault, without the restrictions the user set for them. Only qubes-split-ssh setups with `.ssh-add-option` files in a Fedora vault are affected. Shown: on Qubes OS 4.3.2 with qubes-split-ssh 1.1.0, the client signed with all three restricted keys after a vault boot. One of them signed 47 s after the service started, although its lifetime was 30 s (QubesOS/qubes-app-linux-split-ssh#3).

## arkenoi/qubes-dispvm-fetch#2

New title: Restrict --file/--sha256 receive() to requested member [sec:low]

Anchor (raw): `` In `--file --sha256` mode, `qubes-dispvm-fetch` checks the h ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: a compromised disposable can write extra files into dom0 while the tool logs "SHA-256 verified in dom0". Only `--file --sha256` mode is affected, and the extra files have mode `0644` in the output directory. Shown: on Qubes OS 4.3.2, stock `1cb87db` wrote `planted-extra.txt` into dom0. With the fix, `receive()` rejected the archive and wrote nothing.

## QubesOS/qubes-core-agent-linux#715

New title: qubes-open: refuse to open desktop entries [sec:mid]

Anchor (raw): `` On Xfce templates, a qube that may call `qubes.OpenInVM` on ``

Placement: Insert as a new paragraph right after paragraph 1 (the paragraph that starts with the `anchor` text).

Paragraph:

Security grounds: the sending qube can be a compromised one, and the user only has to approve the `qubes.OpenInVM` prompt, which doesn't show the file name. The default Fedora and Debian Xfce templates are affected. Shown: on Qubes OS 4.3.2, opening a `.desktop` file in view-only mode ran its `Exec=` command in qubes based on the Fedora 44 and Debian 13 Xfce templates. With the fix, `qubes-open` refused the file.

Replacements in the same edit:

- old: "By default `qubes.OpenInVM` to another qube asks for confirmation, and the prompt doesn't show the file name. A disposable target is allowed without asking, but there the command only runs inside the disposable."
  new: "By default, opening the file in `@dispvm` needs no confirmation, and the command then runs inside the new disposable."
  why: The new paragraph states the prompt condition; this keeps only the disposable case, worded as the default policy.
