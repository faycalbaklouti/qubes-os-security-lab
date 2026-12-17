# Final texts after the arbiter round (SEC-KIND-XFAM-grounds)

The exact text of each edit as the judge would apply it: the title change, the new first paragraph (placed before the quoted anchor paragraph) and every in-body replacement. Generated from final/*.json. Items marked "held" wait for their hold_until condition; items marked "no edit" are kept for the record only.

## arkenoi/qubes-dispvm-fetch#1 (apply)

Title: --file / --sha256 mode extracts extra unverified tar members into dom0 [bug:low]
-> --file / --sha256 mode extracts extra unverified tar members into dom0 [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "In `--file` / `--sha256` mode (`1cb87db8`), `receive()` extr"

A compromised disposable can write extra files into dom0 although only the hash of the requested file was checked. Only `--file --sha256` mode is affected, and the extra files have mode `0644` in the output directory. Reproduced on Qubes OS 4.3.2: stock `1cb87db` wrote `planted-extra.txt` into dom0 next to the verified file (arkenoi/qubes-dispvm-fetch#2).

Replace once:
>  Low priority because it requires an already-compromised disposable and extracted files are mode `0644`.
with:
(nothing)

Replace once:
> Opening a PR that restricts single-file extraction (`39/39` bypass checks + `25/25` `hostile.sh` + real `curl`/`tar` pass; preserves `--git` multi-file clones).
with:
> Proposed fix: #2.

Replace once:
> Full output of the tests mentioned above (verbatim; only lab host names removed):
with:
> Earlier tests with a simulated disposable outside dom0:

## arkenoi/qubes-dispvm-fetch#2 (apply)

Title: Restrict --file/--sha256 receive() to requested member [bug:low]
-> Restrict --file/--sha256 receive() to requested member [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "In `--file --sha256` mode, `qubes-dispvm-fetch` checks the h"

Security grounds: a compromised disposable can write extra files into dom0 while the tool logs "SHA-256 verified in dom0". Only `--file --sha256` mode is affected, and the extra files have mode `0644` in the output directory. Shown: on Qubes OS 4.3.2, stock `1cb87db` wrote `planted-extra.txt` into dom0. With the fix, `receive()` rejected the archive and wrote nothing.

## arkenoi/qubes-win-idd-driver#10 (apply)

Title: Testbed kit: tag.Set @anyvm policy lets dev qube escalate to vault, and screenshot service falls back to dom0 windows [bug:low]
-> Testbed policy lets win-idd-mgmt open a shell in another qube and capture dom0 windows [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "Two `dom0` isolation bugs affect the optional developer test"

A compromised `win-idd-mgmt` qube can get a shell in another qube and images of dom0 windows. Reproduced on Qubes OS 4.3.2: `win-idd-mgmt` opened a shell in an unrelated qube and received a PNG of a dom0 window (arkenoi/qubes-win-idd-driver#11).

Replace once:
> can tag `vault` with `win-idd-testbed`, which immediately unlocks `qubes.VMShell` in `vault`
with:
> can tag any qube, for example a vault, with `win-idd-testbed`, which immediately unlocks `qubes.VMShell` in that qube

## arkenoi/qubes-win-idd-driver#11 (apply)

Title: testbed: scope tag.Set policy and drop dom0 window fallback [bug:low]
-> testbed: scope tag.Set policy and drop dom0 window fallback [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "Fixes the two optional testbed-kit bugs reported in #10:"

Security grounds: a compromised `win-idd-mgmt` qube can get a shell in another qube and images of dom0 windows. Shown: on Qubes OS 4.3.2, before the fix, `win-idd-mgmt` opened a shell in an unrelated qube and received a PNG of a dom0 window. With the fix, the tag and shell calls were refused, and the screenshot service returned no image.

## mirage/qubes-mirage-firewall#239 (apply)

Title: OpenBSD-like NetVM (--ipv4-gw): dsthost= rules fail to resolve and unresolved drop rules fail open [bug:mid]
-> OpenBSD-like NetVM (--ipv4-gw): dsthost= rules fail to resolve and unresolved drop rules fail open [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "In the documented OpenBSD-like NetVM topology (`AppVMs -> qu"

A compromised client qube can send packets past a drop rule for a host name in its net qube, the mirage firewall, whenever the firewall can't resolve the name. That happens in the OpenBSD-like topology, where the firewall has no uplink for its own lookups, and in normal setups when DNS lookups time out or fail. Only setups with a `drop dsthost=` rule ahead of an `accept` are affected. Reproduced on Qubes OS 4.3.2: `main` at `80bdb884` forwarded TCP SYNs to the blocked address in both cases, with a Fedora qube standing in for the OpenBSD gateway ([results](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/244.md), [environment](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/README.md)).

Replace once:
> Update (12 Dec): item 2 (unresolved drop rules) is fixed in #242, tested end to end on Qubes OS 4.3.2. Items 1 and 3 need larger changes and are not in that PR.
with:
> palainp's open #244 addresses items 1 and 2. I ran it end to end on Qubes OS 4.3.2. #244 does not cover item 3.

## QubesOS/qubes-app-linux-split-ssh#3 (apply)

Title: start-agent: read .ssh-add-option without a -r test [bug:mid]
-> start-agent: read .ssh-add-option without a -r test [sec:mid]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "On a Fedora-based vault, `split-ssh-agent@.service` loads ke"

Security grounds: a compromised client qube with access to the agent can sign with keys held in another qube, the vault, without the restrictions the user set for them. Only qubes-split-ssh setups with `.ssh-add-option` files in a Fedora vault are affected. Shown: on Qubes OS 4.3.2 with qubes-split-ssh 1.1.0, the client signed with all three restricted keys after a vault boot. One of them signed 47 seconds after the service started, although its lifetime was 30 seconds. With the fix, the agent refused the confirm-only and host-restricted keys. The 30-second key signed at 17 seconds and was gone at 74 seconds.

## QubesOS/qubes-builder-gentoo#15 (apply)

Title: prepare-chroot-base: use HTTPS and parse gpg --decrypt [bug:mid]
-> prepare-chroot-base: use HTTPS and parse gpg --decrypt [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "Someone on the network path can make `prepare-chroot-base` a"

Security grounds: an attacker who controls the network path of a Gentoo template build can make the build extract a modified stage3 as root, without any signing key. Only builds of a Gentoo template are affected, and neither R4.3 template repository lists one ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)). Shown: in the Qubes CI container, stock `c668a71` accepted a `.DIGESTS` made of a Gentoo-signed file plus an unsigned SHA512 line, and it extracted the modified stage3. With the fix, `prepare-chroot-base` rejected that `.DIGESTS`.

## QubesOS/qubes-builderv2#273 (no edit)

Title: installer: verify RPM signatures on downloaded templates [bug:mid]
-> installer: verify RPM signatures on downloaded templates [sec:high]

DO NOT APPLY (resolved upstream, see changes_from_sweep). Fixes QubesOS/qubes-issues#11391; matches its [sec:high] and `P: major` label. Only codecov comment. Insert paragraph after paragraph 1.

## QubesOS/qubes-core-admin-client#543 (held)

Title: backup: drop restore-only tags from restored qubes [bug:mid]
-> backup: drop restore-only tags from restored qubes [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "During a paranoid-mode restore, the DisposableVM may set tag"

Security grounds: an attacker who controls a backup can leave a qube restored from it with restore-only Admin API permissions, such as listing all qubes. The restore disposable applies the tags that the backup lists, and the `backup-restore-mgmt` tag grants these permissions. The attack needs a restore with `--paranoid-mode`, the mode meant for untrusted backups, which is off by default. Shown: on Qubes OS 4.3.2 with qubes-core-admin-client 4.3.36, the restored qube kept the tag and listed all qubes with `admin.vm.List`. With the fix, the call was refused.

Replace once:
> Not tried: a backup whose `qubes.xml` already carries the tag.
with:
> Not tried: a restore with a modified restore disposable.

Hold until: Apply only after a tracker commit has changed the "Not covered" line of proofs/QubesOS__qubes-core-admin-client__543/README.md to "Not tried: a restore with a modified restore disposable." (text given here, so no new prose is needed) and that commit is published. In the same PATCH as #543's new paragraph, replace the proof permalink commit fd4738b4c79bb6e577852dd62aece31ed8cc2d2c in #543 with the new commit. Apply #543 and QubesOS/qubes-issues#11358 together, so the issue and its fix keep the same tag.

## QubesOS/qubes-core-admin#1015 (apply)

Title: dispvm: refresh preloads on template firewall or tag change [bug:mid]
-> dispvm: refresh preloads on template firewall or tag change [sec:mid]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "Updating a disposable template's firewall rules or tags does"

Security grounds: untrusted content opened in a preloaded disposable can bypass firewall rules that the user added to the disposable template after the disposable was preloaded. The disposable keeps its old network access when it is handed out. R4.3 initial setup [preselects](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623) preloaded disposables on machines with at least [15 GB of RAM](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194). Shown: on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, after a `drop` rule was added to the template, `qvm-run --dispvm` still ran in the waiting preload, and all 3 pings came back. With the fix, qubesd replaced the preload, and no ping came back.

Replace once:
> | Pings from `qvm-run --dispvm` | 3/3 left the NetVM | 0 |
with:
> | Pings from `qvm-run --dispvm` | all 3 answered | none answered |

## QubesOS/qubes-core-agent-linux#714 (apply)

Title: firewall: match IPv6 protocol with meta l4proto [bug:low]
-> firewall: match IPv6 protocol with meta l4proto [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "With IPv6 enabled, firewall rules with `proto=tcp`, `proto=u"

Security grounds: a compromised qube can send traffic past the drop rules that its net qube enforces for it. Sending packets with an extension header needs `CAP_NET_RAW`, which root in a default app qube has. Only qubes with IPv6 enabled and `drop proto=...` rules are affected. IPv6 is off by default, and allow-list rules fail closed. Shown: on Qubes OS 4.3.2 with qubes-core-agent 4.3.48, all 4 packets with a Destination Options header passed the `drop` rules. The firewall dropped the same packets without that header, and with the fix it dropped all 4.

Replace once:
> Scope: IPv6 is off unless the `ipv6` feature is set. Sending such packets needs `CAP_NET_RAW` (as a normal user, `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`), which a default AppVM gives through passwordless sudo. Allow-list rule sets (`accept ...` then `drop`) are not bypassed.
> 
> 
with:
(nothing)

## QubesOS/qubes-core-agent-linux#715 (apply)

Title: qubes-open: refuse to open desktop entries [bug:mid]
-> qubes-open: refuse to open desktop entries [sec:mid]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "On Xfce templates, a qube that may call `qubes.OpenInVM` on"

Security grounds: a compromised qube can run a command in another qube by sending it a desktop entry file to open. The default policy asks the user first, and the `qubes.OpenInVM` prompt doesn't show the file name. A disposable target needs no confirmation, but the command then runs only inside the new disposable. The default Fedora and Debian Xfce templates are affected. Shown: on Qubes OS 4.3.2, opening a `.desktop` file in view-only mode ran its `Exec=` command in qubes based on the Fedora 44 and Debian 13 Xfce templates. With the fix, `qubes-open` refused the file.

Replace once:
> By default `qubes.OpenInVM` to another qube asks for confirmation, and the prompt doesn't show the file name. A disposable target is allowed without asking, but there the command only runs inside the disposable.
> 
> 
with:
(nothing)

## QubesOS/qubes-core-agent-windows#20 (apply)

Title: open-url: open only http(s)/ftp URLs, bound line length [bug:mid]
-> open-url: open only http(s)/ftp URLs, bound line length [sec:mid]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "In a Windows qube, `open-url.exe` passed up to 4096 bytes fr"

Security grounds: a compromised qube allowed to open URLs in another qube, the Windows qube, can run programs there instead. The default policy asks the user first, and the `qubes.OpenURL` prompt doesn't show the URL. Only Windows qubes with the optional Qubes Windows Tools are affected. Shown: on Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, a Fedora qube started Calculator with two requests and `cmd.exe` with a third, each without arguments. With the fix, `open-url.exe` refused all three.

## QubesOS/qubes-core-agent-windows#21 (apply)

Title: vm-file-editor: fix temp path separator and use an explicit editor [bug:mid]
-> vm-file-editor: fix temp path separator and use an explicit editor [sec:mid]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "In a Windows qube, `qubes.OpenInVM` (`vm-file-editor.exe`) s"

Security grounds: a compromised qube can run commands in another qube, the Windows qube, by sending it a batch file to open. The default policy asks the user first, and the `qubes.OpenInVM` prompt doesn't show the file name. Only Windows qubes with the optional Qubes Windows Tools are affected. Shown: on Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, `payload.bat` sent with `qvm-open-in-vm` wrote a marker file and started Calculator. With the fix, `vm-file-editor.exe` opened the batch file in Notepad.

## QubesOS/qubes-gentoo#41 (apply)

Title: qubes.eclass: verify requested tag directly and fix netvm [bug:low]
-> qubes.eclass: verify requested tag directly and fix netvm [sec:low]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "This fixes two problems in the Gentoo overlay. `qubes.eclass"

Security grounds: an attacker who controls a Git mirror can make a Gentoo template build use an older signed version of a Qubes package than the ebuild requests. The attacker puts an unsigned newer tag on an older signed commit. Only Gentoo templates are affected, and neither R4.3 template repository lists one ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)). The attacker can only pick among versions the Qubes developers signed. Shown: in a gentoo-minimal chroot, the stock eclass accepted an unsigned tag `v4.99.0` on the signed `v4.2.26` commit. With the fix, it refused the tag.

## QubesOS/qubes-issues#11358 (held)

Title: Paranoid backup restore can leave backup-restore-mgmt on a restored qube [bug:mid]
-> Paranoid backup restore can leave backup-restore-mgmt on a restored qube [sec:low]

New first paragraph (first paragraph of Brief summary), before the paragraph that starts with: "After `qvm-backup-restore --paranoid-mode`, a restored qube"

An attacker who controls a backup can leave a qube restored from it with restore-only Admin API permissions, such as listing all qubes. The restore disposable applies the tags that the backup lists, and the `backup-restore-mgmt` tag grants these permissions. The attack needs a restore with `--paranoid-mode`, the mode meant for untrusted backups, which is off by default. Reproduced on Qubes OS 4.3.2: the restored qube kept the tag (see Additional information), and in QubesOS/qubes-core-admin-client#543 it listed all qubes with `admin.vm.List`.

Replace once:
> This was found by reading the code; I have not run a restore with a modified DisposableVM. To check:
with:
> A live restore of a backup that lists the tag is below and in QubesOS/qubes-core-admin-client#543. A restore with a modified disposable was not run. To check:

Replace once:
> I have not shown any effect beyond the Admin API permissions this tag grants.
with:
> In QubesOS/qubes-core-admin-client#543 the restored qube used the tag to list all qubes with `admin.vm.List`. No other effect was shown.

Hold until: Apply only after a tracker commit has changed the "Not covered" line of proofs/QubesOS__qubes-core-admin-client__543/README.md to "Not tried: a restore with a modified restore disposable." (text given here, so no new prose is needed) and that commit is published. In the same PATCH as #543's new paragraph, replace the proof permalink commit fd4738b4c79bb6e577852dd62aece31ed8cc2d2c in #543 with the new commit. Apply #543 and QubesOS/qubes-issues#11358 together, so the issue and its fix keep the same tag.

## QubesOS/qubes-issues#11363 (apply)

Title: Qubes Windows Tools: qubes.OpenURL starts local programs in the target Windows qube [bug:mid]
-> qubes.OpenURL starts local programs in Windows qubes with Qubes Windows Tools [sec:mid]

New first paragraph (first paragraph of Brief summary), before the paragraph that starts with: "In a Windows qube with Qubes Windows Tools installed, `qubes"

A compromised qube allowed to open URLs in another qube, the Windows qube, can run programs there instead. The default policy asks the user first, and the `qubes.OpenURL` prompt doesn't show the URL. Only Windows qubes with the optional Qubes Windows Tools are affected. Reproduced on Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11: a Fedora qube started Calculator and `cmd.exe` with requests ending in a NUL byte (QubesOS/qubes-core-agent-windows#20).

Replace once:
> running the binary under Wine 10.0 (not tested in a live Windows qube).
with:
> running the binary under Wine 10.0. The live run in a Windows 11 qube with Qubes Windows Tools 4.3.0-1 is in QubesOS/qubes-core-agent-windows#20.

Replace once:
> printf 'C:\\Windows\\System32\\calc.exe\n' | qrexec-client-vm win qubes.OpenURL
with:
> printf 'C:\\Windows\\System32\\calc.exe\0' | qrexec-client-vm win qubes.OpenURL

## QubesOS/qubes-issues#11364 (apply)

Title: Qubes Windows Tools: qubes.OpenInVM executes .exe and .bat files sent by the calling qube [bug:mid]
-> qubes.OpenInVM runs batch files in Windows qubes with Qubes Windows Tools [sec:mid]

New first paragraph (first paragraph of Brief summary), before the paragraph that starts with: "In a Windows qube with Qubes Windows Tools installed, `qubes"

A compromised qube can run commands in another qube, the Windows qube, by sending it a batch file to open. The default policy asks the user first, and the `qubes.OpenInVM` prompt doesn't show the file name. Only Windows qubes with the optional Qubes Windows Tools are affected. Reproduced on Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11: `payload.bat` sent with `qvm-open-in-vm` ran its commands (QubesOS/qubes-core-agent-windows#21).

Replace once:
> running it under Wine 10.0 (not tested in a live Windows qube).
with:
> running it under Wine 10.0. The live run in a Windows 11 qube with Qubes Windows Tools 4.3.0-1, with `payload.bat`, is in QubesOS/qubes-core-agent-windows#21.

Replace once:
> qvm-open-in-vm win payload.exe
with:
> qvm-open-in-vm win payload.bat

Replace once:
> `payload.exe` (or `payload.bat`) executes in `win`,
with:
> `payload.bat` (or `payload.exe`, under Wine) executes in `win`,

## QubesOS/qubes-issues#11372 (apply)

Title: Preloaded disposables keep stale firewall rules and tags after template changes [bug:mid]
-> Preloaded disposables keep stale firewall rules and tags after template changes [sec:mid]

New first paragraph (first paragraph of Brief summary), before the paragraph that starts with: "Changing a disposable template's firewall rules or tags does"

Untrusted content opened in a preloaded disposable can bypass firewall rules that the user added to the disposable template after the disposable was preloaded. The disposable keeps its old network access when it is handed out. R4.3 initial setup [preselects](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623) preloaded disposables on machines with at least [15 GB of RAM](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194). Reproduced on Qubes OS 4.3.2 with `preload-dispvm-max 2`: the first two requests after the firewall change still returned HTTP 200.

Replace once:
> The fix itself is shown by the unit tests below, not by a live run.
with:
> The live run with the fix is in QubesOS/qubes-core-admin#1015.

Replace once:
> The tag case is shown by unit tests only.
with:
> The tag case is shown live in QubesOS/qubes-core-admin#1015.

Replace every occurrence of `LIVE LAB: Qubes OS 4.3.2 on AWS nested KVM (latest + security-testing)` with `LIVE LAB: Qubes OS 4.3.2 on nested KVM (latest + security-testing)` (Drops the cloud provider name; keeps the nested-VM test tier.)

Replace every occurrence of `/srv/qubes-lab/runs/2026-11-30-hostile2/lab1/` with `<run dir>/` (Replaces the internal lab path with a visible placeholder.)

## QubesOS/qubes-issues#11386 (apply)

Title: qubes-builder-gentoo: raw awk on .DIGESTS after gpg --verify accepts unsigned appended hashes [bug:mid]
-> Gentoo template build accepts unsigned hashes appended to a signed .DIGESTS file [sec:low]

New first paragraph (first paragraph of Brief summary), before the paragraph that starts with: "`prepare-chroot-base` fetches Gentoo stage3 over plain `http"

An attacker who controls the network path of a Gentoo template build can make the build extract a modified stage3 as root, without any signing key. Only builds of a Gentoo template are affected, and neither R4.3 template repository lists one ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)). Reproduced in the Qubes CI container: stock `c668a71` accepted a `.DIGESTS` made of a Gentoo-signed file plus an unsigned SHA512 line, and it extracted the modified stage3 (QubesOS/qubes-builder-gentoo#15).

## QubesOS/qubes-issues#11387 (apply)

Title: qubes-gentoo: qubes.eclass verifies any tag on the target commit instead of the requested tag [bug:low]
-> Gentoo overlay checks any tag on the commit instead of the requested tag [sec:low]

New first paragraph (first paragraph of Brief summary), before the paragraph that starts with: "`eclass/qubes.eclass` loops over `git tag --points-at="

An attacker who controls a Git mirror can make a Gentoo template build use an older signed version of a Qubes package than the ebuild requests. The attacker puts an unsigned newer tag on an older signed commit. Only Gentoo templates are affected, and neither R4.3 template repository lists one ([community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)). The attacker can only pick among versions the Qubes developers signed. Reproduced in a gentoo-minimal chroot: the stock eclass accepted an unsigned tag `v4.99.0` on the signed `v4.2.26` commit (QubesOS/qubes-gentoo#41).

Replace once:
> (`nftables`, `conntrack-tools`, `python-daemon`)
with:
> (`nftables`, `conntrack-tools`, `iproute2`)

Replace once:
> Corrected 12 Dec: the harness output below labels the ebuild part "FIREWALL FAIL-OPEN". That label is wrong. A live run shows the current ebuild fails closed: nothing leaves the NetVM.
with:
> The harness output below labels the ebuild part "FIREWALL FAIL-OPEN". That label is wrong: a live run shows that the current ebuild fails closed and nothing leaves the net qube.

Replace once:
> So the current ebuild fails closed, and qubes-gentoo#41 alone still fails closed. But a template that has `conntrack-tools` without `python-daemon` forwards traffic the qube's firewall rules should drop. qubes-gentoo#41 is being updated to add both missing runtime dependencies, `net-firewall/conntrack-tools` and `dev-python/python-daemon`.
with:
> So the current ebuild fails closed. If a template has `conntrack-tools` but not `python-daemon` and runs an agent older than 4.2.35, a net qube based on it forwards traffic that the firewall rules should drop. The QubesOS/qubes-gentoo#41 rows in the table come from an earlier version of that PR. Its current version adds `conntrack-tools` and `iproute2` to the ebuild. The 4.2.38 agent built from it no longer needs `python-daemon`. A net qube with that build passed the allowed pings and blocked the rest ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/README.md)).

Replace once:
> The eclass tag-rollback part was not re-run live.
with:
> The eclass tag-rollback part was re-run for QubesOS/qubes-gentoo#41 in a gentoo-minimal chroot, with an unsigned `v4.99.0` tag on the signed `v4.2.26` commit.

## QubesOS/qubes-issues#11391 (no edit)

Title: qubes-builderv2: ISO builder does not verify RPM signatures on downloaded templates [bug:mid]
-> qubes-builderv2: ISO builder does not verify RPM signatures on downloaded templates [sec:high]

DO NOT APPLY (resolved upstream, see changes_from_sweep). Maintainers applied labels `security` and `P: major`; [sec:high] matches `P: major`. 8 comments (ryrona2, marmarek); none quotes Brief summary. Insert paragraph only.

## QubesOS/qubes-issues#11392 (apply)

Title: qvm-create-windows-qube: install.sh checks signature of 2019 root commit instead of HEAD [bug:mid]
-> install.sh of qvm-create-windows-qube checks the signature of the 2019 root commit instead of HEAD [sec:mid]

New first paragraph (first paragraph of Brief summary), before the paragraph that starts with: "`install.sh` verifies the OpenPGP signature of the 2019 root"

An attacker who controls the GitHub repository that the qvm-create-windows-qube installer clones can put code into dom0 without any maintainer signing key. `install.sh` prints "Good signature" for the signed 2019 root commit, so checking the printed key doesn't help. Only users who install the tool with `install.sh` are affected. Reproduced on Qubes OS 4.3.2: stock `install.sh` printed "Good signature" and installed a tampered `qvm-create-windows-qube` from an unsigned commit into dom0 (QubesOS/qvm-create-windows-qube#102).

Replace once:
>  Not tested live on `dom0`.
with:
(nothing)

## QubesOS/qubes-issues#11396 (apply)

Title: split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [bug:mid]
-> split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [sec:mid]

New first paragraph (first paragraph of Brief summary), before the paragraph that starts with: "In a Fedora-based vault, `split-ssh-agent@<agent>.service` l"

A compromised client qube with access to the agent can sign with keys held in another qube, the vault, without the restrictions the user set for them. Only qubes-split-ssh setups with `.ssh-add-option` files in a Fedora vault are affected. Reproduced on Qubes OS 4.3.2 with qubes-split-ssh 1.1.0: the client signed with all three restricted keys after a vault boot. One of them signed 47 seconds after the service started, although its lifetime was 30 seconds (QubesOS/qubes-app-linux-split-ssh#3).

## QubesOS/qvm-create-windows-qube#102 (apply)

Title: install.sh: verify HEAD signature and clean up on exit/Ctrl-C [bug:mid]
-> install.sh: verify HEAD signature and clean up on exit/Ctrl-C [sec:mid]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "`install.sh` checks the GPG signature of the 2019 root commi"

Security grounds: an attacker who controls the GitHub repository that the installer clones can put code into dom0 without any maintainer signing key. `install.sh` prints "Good signature" for the signed 2019 root commit, so checking the printed key doesn't help. Only users who install the tool with `install.sh` are affected. Shown: on Qubes OS 4.3.2, stock `install.sh` installed a tampered `qvm-create-windows-qube` from an unsigned commit into dom0. With the fix, it stopped at `git verify-commit HEAD`.

Replace once:
> GitHub web-UI merges or keys outside `maintainers.asc` will fail.
with:
> GitHub web-UI merges or keys outside `maintainers.asc` will fail. `install.sh` still imports `maintainers.asc` from the same clone, so I expect a commit signed with a key added there to pass the new check. I didn't test that case. With the fix, `install.sh` prints the key that signed `HEAD`, so a user who compares its fingerprint with the published one sees the foreign key.

## Whonix/onion-grater#15 (apply)

Title: Regexes with a top-level `|` bypass the `$` anchor, opt-in profiles allow cross-VM onion control and DisableNetwork, and the merger crashes on empty events [bug:mid]
-> Opt-in profiles let a workstation see other workstations' onion services [sec:mid]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "Four bugs in `onion-grater` (`347c8f0a`) affect Qubes-Whonix"

A compromised Whonix-Workstation can read the Tor events that show which onion services the other workstations on its gateway publish and look up (sys-whonix on Qubes-Whonix). The opt-in profiles let a workstation subscribe to `HS_DESC` events, and onion-grater passes on those events for every onion service on the gateway. Only gateways that serve two or more workstations with one of the opt-in profiles are affected. Reproduced on Qubes-Whonix 18 with the shipped onion-grater 3:14.4-1 and the Bisq profile: workstation A received all 39 `HS_DESC` events caused by workstation B's onion service and lookups ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d6b9a4618e18182c8dc6d745dcd107cac27d72a1/proofs/Whonix__onion-grater__16/qubes-whonix/README.md)).

Replace once:
> 4. Cross-VM `HS_DESC` event observation remains open (filtering it broke legitimate clients in testing and was left out of the patch).
with:
> 4. `HS_DESC` events reach every workstation that subscribes to them, not only the one whose onion service or lookup they concern.

Replace once:
> Tested patch (`22/22` unit tests pass, not booted in a live Whonix VM):
> - [34-whonix-onion-grater-isolation-and-merger-v2.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/34-whonix-onion-grater-isolation-and-merger-v2.diff)
with:
> Proposed fix: #16.

## Whonix/onion-grater#16 (apply)

Title: Group regex anchors, isolate opt-in profiles, fix merger [bug:mid]
-> Group regex anchors, isolate opt-in profiles, fix merger [sec:mid]

New first paragraph (first paragraph of the body), before the paragraph that starts with: "Fixes the issues reported in #15. With any opt-in profile en"

Security grounds: a compromised workstation can read the Tor events that show which onion services the other workstations on the same gateway publish and look up (sys-whonix on Qubes-Whonix). The gateway needs only one opt-in profile and a second workstation. Shown: on Whonix 18 KVM images and on Qubes-Whonix 18, without the `HS_DESC` filter, workstation A received every `HS_DESC` event about workstation B's onion service and lookups. With the filter, A received none, except when B visited an onion that A had fetched itself before sending `SIGNAL NEWNYM` (the known limit described below).

Replace once:
> a real Whonix <version> gateway
with:
> a real Whonix gateway, version <version>
