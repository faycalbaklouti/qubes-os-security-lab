import sys, os
os.chdir('/srv/qubes-lab/tracker')
A = 'advisories/02-outside-threat-model-worth-fixing/'
def g(p):
    import glob
    m = glob.glob(p); assert len(m) == 1, p; return m[0]
GH = 'https://github.com/'
E = []
def e(path, old, new): E.append((path, old, new))

# ---------- section 1: claims stronger than their evidence ----------
e('README.md', '**405 verified patches**',
  '**405 verified patches** (Corrected 12 Dec: "verified" here means built, checked in test harnesses, containers or the lab, and reviewed; the patches that were also run end to end on a real system are listed in [`proofs/`](proofs/README.md))')
f41 = g(A + '41-*.md')
e(f41, 'HIGH / complete `dom0` lockscreen & login auth bypass in affected opt-in `qubes-app-yubikey` PAM setups',
  'HIGH / YubiKey factor skipped at `dom0` login in affected opt-in `qubes-app-yubikey` PAM setups (Corrected 12 Dec: not a complete bypass, since a configured `login-pass` is still required; only the `dom0` PAM stack was run, with `pamtester`, not the screen locker or `lightdm`)')
e(f41, 'log in through `lightdm` **without the YubiKey**',
  'log in through `lightdm` **without the YubiKey** (Corrected 12 Dec: shown through the `dom0` PAM stack with `pamtester` on bare metal; the screen locker and `lightdm` themselves were not run)')
e(f41, "unlocking `dom0`'s screenlocker and `lightdm` login with **no YubiKey**",
  "unlocking `dom0`'s screenlocker and `lightdm` login with **no YubiKey** (Corrected 12 Dec: shown with `pamtester` against the `dom0` PAM stack, [proof](../../proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md); the screen locker and `lightdm` were not run)")
e('advisories/README.md', 'closed the deferred duplicate-IP firewall guard (',
  'filed the duplicate-IP firewall guard (Corrected 12 Dec: `#11365` is open and PR `#1011` is not merged; marmarek said on 11 Dec that `qvm-clone` copying the IP is intended; ')
f26 = g(A + '26-*.md')
e(f26, 'and no booted run was done since;',
  'and no booted run was done since (Corrected 12 Dec: a booted run was done later, with ASan `xenstored` on a nested Xen `staging` host, a real `libxl` soft reset and the Qubes Linux stubdomain, [proof](../../proofs/xen__xenstored__release-stubdom-uaf/README.md); this was upstream `staging`, not a Qubes 4.3.2 dom0);')
f59 = g(A + '59-*.md')
e(f59, 'No upstream issue or PR is linked here yet.',
  'Corrected 12 Dec: filed upstream as issue [`linuxboot/heads#2280`](https://github.com/linuxboot/heads/issues/2280) with both patches linked (no PR, because Heads requires a real-name sign-off).')
f64 = g(A + '64-*.md')
e(f64, 'Nothing here was run in a live dom0 or a live Windows qube.',
  'Nothing here was run in a live dom0 or a live Windows qube. Corrected 12 Dec: later runs on bare-metal Qubes OS 4.3.2 covered the `qubes-os-helper` fix ([proof](../../proofs/Gizooyx__qubes-os-helper__2/README.md)), the QWT-NG testbed fix ([proof](../../proofs/arkenoi__qubes-win-idd-driver__11/README.md)) and `qubes-dispvm-fetch` ([proof](../../proofs/arkenoi__qubes-dispvm-fetch__2/README.md)); the Windows handlers were still not run in a live Windows qube.')
f62 = g(A + '62-*.md')
e(f62, 'That run confirmed 1 and 2, withdrew the patch for 17, and corrected the reason given for 18. |',
  'That run confirmed 1 and 2, withdrew the patch for 17, and corrected the reason given for 18. Corrected 12 Dec: more items were run live since: quBSD on FreeBSD 14.5 in KVM ([proof](../../proofs/BawdyAnarchist__quBSD__14/README.md)); the Mirage unikernels as real qubes on bare-metal Qubes OS 4.3.2 ([mirage-qubes#84](../../proofs/mirage__mirage-qubes__84/README.md), [shared-memory-ring#46](../../proofs/mirage__shared-memory-ring__46/README.md), [dnshole#13](../../proofs/palainp__qubes-mirage-dnshole__13/README.md), [miragevpn#25](../../proofs/robur-coop__qubes-miragevpn__25/README.md), [ssh-agent#20](../../proofs/reynir__qubes-mirage-ssh-agent__20/README.md)); qusal on bare metal ([proof](../../proofs/ben-grande__qusal__148/README.md)); the `rust-vmm` grant fix on bare-metal Xen 4.19.6 ([proof](../../proofs/QubesOS__rust-vmm__1/README.md)); `onion-grater#16` on real Whonix 18 KVM images ([proof](../../proofs/Whonix__onion-grater__16/README.md)); `kloak#60` in a Debian 13 KVM guest ([proof](../../proofs/Whonix__kloak__60/README.md)). The other Whonix and Kicksecure items, Gentoo and the Wayland agent are still harness-only. |')

# ---------- section 4: upstream state changes not reflected ----------
e('README.md', 'Maintainer issue & PR tracker (12 Dec 2026: 97 `QubesOS/*` PRs, 7 merged, 10 closed; 59 `qubes-issues` issues, 44 open)',
  'Maintainer issue & PR tracker (Corrected 12 Dec, GitHub API at 15:15 UTC: 102 `QubesOS/*` PRs, 7 merged, 10 closed; 67 `qubes-issues` issues, 52 open; both counts include a separate performance session\'s items)')
e('verification/maintainer-triage/README.md',
  'this account has opened 100 pull requests on `QubesOS/*` (83 open, 7 merged, 10 closed without merge) and 64 issues in `QubesOS/qubes-issues` (49 open).',
  'this account has opened 102 pull requests on `QubesOS/*` (85 open, 7 merged, 10 closed without merge) and 67 issues in `QubesOS/qubes-issues` (52 open) (Corrected 12 Dec at 15:15 UTC; the earlier figures were 100 PRs with 83 open and 64 issues with 49 open).')
e(f41, 'The yubikey PAM fix waits for an end-to-end run before it goes out as a `[low priority]` PR.',
  'Corrected 12 Dec: the yubikey PAM fix went out on 12 December 2026 as [`QubesOS/qubes-app-yubikey#25`](https://github.com/QubesOS/qubes-app-yubikey/pull/25) (open) after an end-to-end `pamtester` run on bare-metal Qubes OS 4.3.2 ([proof](../../proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md)).')
f07 = g(A + '07-*.md')
e(f07, '# Split-GPG: a client qube can make the key vault trust the wrong key, or crash it\n\n',
  '# Split-GPG: a client qube can make the key vault trust the wrong key, or crash it\n\n> **Upstream (checked 12 December 2026):** [`QubesOS/qubes-issues#11398`](https://github.com/QubesOS/qubes-issues/issues/11398) (open; filed 12 Dec 2026 as an issue with the patch linked, no PR). Corrected 12 Dec: this line was missing.\n\n')
f28 = g(A + '28-*.md')
e(f28, '(open, HW42 asked for separate issues).',
  '(open, HW42 asked for separate issues). Corrected 12 Dec: split on 12 Dec 2026; the policy-handler hang is now [`#11399`](https://github.com/QubesOS/qubes-issues/issues/11399) (open), and [`QubesOS/qubes-core-qrexec#256`](https://github.com/QubesOS/qubes-core-qrexec/pull/256) (open) fixes both.')
f39 = g(A + '39-*.md')
e(f39, 'usbip RFC v2, 12 Dec 2026 [`<179705376184.2692759.3157093445238577862@proton.me>`](https://lore.kernel.org/all/179705376184.2692759.3157093445238577862@proton.me/).',
  'usbip RFC v2, 12 Dec 2026 [`<179705376184.2692759.3157093445238577862@proton.me>`](https://lore.kernel.org/all/179705376184.2692759.3157093445238577862@proton.me/). Corrected 12 Dec: also `[RFC PATCH 0/4] usbip: fix use-after-free and cleanup bugs in stub and vhci`, linux-usb, 12 Dec 2026 `<179707125195.2941208.7396187423049414477@proton.me>` ([proof](../../proofs/linux__usbip__stub-rx-vhci-four-fixes/README.md)), and [`v4l2loopback/v4l2loopback#685`](https://github.com/v4l2loopback/v4l2loopback/pull/685) (open, [proof](../../proofs/v4l2loopback__v4l2loopback__qbuf-bytesused/README.md)). The automated `sashiko-bot` review of the usbip mails flags the missing `Signed-off-by:`, which is expected for these anonymous RFCs.')
f40 = g(A + '40-*.md')
e(f40, '(open, approved by omeg);',
  '(open, approved by omeg); Corrected 12 Dec: [`QubesOS/qubes-core-agent-windows#21`](https://github.com/QubesOS/qubes-core-agent-windows/pull/21) (open; on 10 Dec omeg accepted the temp-path fix but asked to drop the extension blocklist and use an explicit editor), [`QubesOS/qubes-gui-agent-windows#15`](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15) and [`#16`](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16) (open, both approved by omeg on 10 Dec);')
f55 = g(A + '55-*.md')
e(f55, 'direct mail to the Wyng maintainer (10 Dec 2026); Codeberg has no account for this project, so no issue or PR.',
  'direct mail to the Wyng maintainer (10 Dec 2026); Codeberg has no account for this project, so no issue or PR. Corrected 12 Dec: the maintainer answered on 11 Dec 2026 and opened [`tasket/wyng-backup#311`](https://codeberg.org/tasket/wyng-backup/issues/311) on Codeberg with a mitigation; related issues are to be linked there.')
f56 = g(A + '56-*.md')
e(f56, '(4 review comments from ben-grande, 11 Dec 2026, not yet answered)',
  '(4 review comments from ben-grande on 11 Dec 2026; Corrected 12 Dec: answered on 12 Dec with revised commit `5d329b7` and three replies)')
e(f56, '[`Rudd-O/ansible-qubes#23`](https://github.com/Rudd-O/ansible-qubes/pull/23) (open).',
  '[`Rudd-O/ansible-qubes#23`](https://github.com/Rudd-O/ansible-qubes/pull/23) (open). Corrected 12 Dec: also sent on 12 Dec 2026 after end-to-end runs: [`unman/shaker#36`](https://github.com/unman/shaker/pull/36), [`#37`](https://github.com/unman/shaker/pull/37) and [`#38`](https://github.com/unman/shaker/pull/38), [`Rudd-O/qubes-shared-folders#29`](https://github.com/Rudd-O/qubes-shared-folders/pull/29), [`Rudd-O/qubes-pass#16`](https://github.com/Rudd-O/qubes-pass/pull/16), [`codewhitesec/qubes-keepass#14`](https://github.com/codewhitesec/qubes-keepass/pull/14) and [`nil0x42/qubes-screenshooter#4`](https://github.com/nil0x42/qubes-screenshooter/pull/4) (all open).')
f62a = f62
e(f62a, 'Alpine `qports` and `qubes-builder-alpine` live on a Forgejo instance without an account here, so they were not contacted.',
  'Alpine `qports` and `qubes-builder-alpine` live on a Forgejo instance without an account here. Corrected 12 Dec: they were contacted by e-mail to the author on 12 Dec 2026 (`<179706235706.2821853.11098308739323581918@proton.me>`, with a follow-up after the end-to-end runs, `<179707759743.3248091.18259957295434899743@proton.me>`).')
e(f62a, '[`mirage/qubes-mirage-firewall#241`](https://github.com/mirage/qubes-mirage-firewall/pull/241) (open);',
  '[`mirage/qubes-mirage-firewall#241`](https://github.com/mirage/qubes-mirage-firewall/pull/241) (open; Corrected 12 Dec: palainp reviewed it on 12 Dec and pointed to `Randomconv`, as in `robur-coop/mnet`; revised to `48746c8`);')
e(f62a, '[`palainp/qubes-mirage-dnshole#13`](https://github.com/palainp/qubes-mirage-dnshole/pull/13) (open);',
  '[`palainp/qubes-mirage-dnshole#13`](https://github.com/palainp/qubes-mirage-dnshole/pull/13) (open; Corrected 12 Dec: palainp agreed with point 1 on #12 and asked about point 2; the PR was revised to `7781c7e8` after his review);')
e('proofs/README.md', '| QubesOS/qubes-app-linux-split-gpg (fix not submitted yet) and the split-gpg workaround |',
  '| QubesOS/qubes-app-linux-split-gpg ([qubes-issues#11398](https://github.com/QubesOS/qubes-issues/issues/11398), issue with the patch linked; Corrected 12 Dec) and the split-gpg workaround |')
e('proofs/README.md', '| v4l2loopback/v4l2loopback (bytesused clamp PR) |', '| [v4l2loopback/v4l2loopback#685](https://github.com/v4l2loopback/v4l2loopback/pull/685) (bytesused clamp) |')
e('proofs/README.md', '| unman/shaker git-qrexec stdin (not yet filed) |', '| [unman/shaker#38](https://github.com/unman/shaker/pull/38) git-qrexec stdin (Corrected 12 Dec: filed) |')
e('proofs/README.md', '| QubesOS/qubes-app-yubikey (PR yk-auth empty key) |', '| [QubesOS/qubes-app-yubikey#25](https://github.com/QubesOS/qubes-app-yubikey/pull/25) (yk-auth empty key) |')
e('proofs/README.md', '| nil0x42/qubes-screenshooter (PR, refs #3) |', '| [nil0x42/qubes-screenshooter#4](https://github.com/nil0x42/qubes-screenshooter/pull/4) (refs #3) |')
e('proofs/README.md', '| codewhitesec/qubes-keepass (PR, fixes #10) |', '| [codewhitesec/qubes-keepass#14](https://github.com/codewhitesec/qubes-keepass/pull/14) (fixes #10) |')
e('proofs/README.md', '| core-admin main: empty payload for admin.vm.firewall.Set / notes.Set (issue + PR) |',
  '| core-admin main: empty payload for admin.vm.firewall.Set / notes.Set ([qubes-issues#11400](https://github.com/QubesOS/qubes-issues/issues/11400) + [qubes-core-admin#1019](https://github.com/QubesOS/qubes-core-admin/pull/1019)) |')
M = 'docs/audit-completion-and-submission-manifest-2026-12-11.md'
e(M, 'Pending: a `[low priority]` issue first, with the patch linked, after an end-to-end run with the patched package.',
  'Corrected 12 Dec: sent on 12 Dec 2026 after an end-to-end run on bare metal, as issue [`QubesOS/qubes-issues#11398`](https://github.com/QubesOS/qubes-issues/issues/11398) with the patch linked (no PR).')
e(M, 'Pending: a `[low priority]` PR without a qubes-issues ticket, after an end-to-end run with the patched package.',
  'Corrected 12 Dec: sent on 12 Dec 2026 after an end-to-end run on bare metal, as [`QubesOS/qubes-app-yubikey#25`](https://github.com/QubesOS/qubes-app-yubikey/pull/25) (no qubes-issues ticket).')
e(M, 'Pending: a PR that says "Refs #10" rather than closing the issue, because the whole tool was not run on Xfce, after an end-to-end run with the patched package.',
  'Corrected 12 Dec: sent on 12 Dec 2026 after the whole tool was run end to end on bare-metal Xfce, as [`codewhitesec/qubes-keepass#14`](https://github.com/codewhitesec/qubes-keepass/pull/14) (fixes #10).')
e(M, '| `qubes-screenshooter` (1) | Pending: a `[low priority]` PR after an end-to-end run with the patched package. |',
  '| `qubes-screenshooter` (1) | Corrected 12 Dec: sent on 12 Dec 2026 after an end-to-end run on bare metal, as [`nil0x42/qubes-screenshooter#4`](https://github.com/nil0x42/qubes-screenshooter/pull/4) (refs #3). |')
e(M, '(expired GitHub CLI signing key). |',
  '(expired GitHub CLI signing key). Corrected 12 Dec: also [`unman/shaker#38`](https://github.com/unman/shaker/pull/38) (Fedora clients hang because `git-qrexec`\'s logging line reads git\'s stdin). |')
e(M, '| `wyng-backup` (2) | Not sent as an issue or PR: Codeberg, no credentials here. The maintainer was e-mailed directly on 10 Dec 2026. |',
  '| `wyng-backup` (2) | Not sent as an issue or PR: Codeberg, no credentials here. The maintainer was e-mailed directly on 10 Dec 2026. Corrected 12 Dec: he answered on 11 Dec and opened [`tasket/wyng-backup#311`](https://codeberg.org/tasket/wyng-backup/issues/311) with a mitigation. |')
ROW920 = '| [`mirage/qubes-mirage-firewall#241`](https://github.com/mirage/qubes-mirage-firewall/pull/241), [`#242`](https://github.com/mirage/qubes-mirage-firewall/pull/242) | heads `15dbfed1` and `e76dc9a2` |\n'
NEW = ''.join(r + '\n' for r in [
 '| 12 Dec 10:27 | `[RFC PATCH 0/4] usbip: fix use-after-free and cleanup bugs in stub and vhci` (two `stub_rx` use-after-frees, URB array cleanup, unsent vhci unlinks; [proof](../proofs/linux__usbip__stub-rx-vhci-four-fixes/README.md)) | linux-usb; To Valentina Manea, Shuah Khan, Greg Kroah-Hartman | `<179707125195.2941208.7396187423049414477@proton.me>` and 4 patches |',
 '| 12 Dec 11:00 | End-to-end follow-up to the `xenstored` release/stubdomain RFC ([proof](../proofs/xen__xenstored__release-stubdom-uaf/README.md)) | xen-devel, same Cc | `<179707316281.3086952.18110411252814334992@proton.me>` |',
 '| 12 Dec 11:31 | Converted to draft: the live Xen 4.19.6 grant run passed, but the QEMU vhost-user grant frontend it fixes is not shipped in Qubes 4.3.2 | [`QubesOS/rust-vmm#1`](https://github.com/QubesOS/rust-vmm/pull/1) | draft |',
 '| 12 Dec 12:14 | Correction to the Devuan mail: the firewall numbers compared different stop methods, patch 2/2 fixes only the `qubes-network-restart` case, and `deb.devuan.org` in patch 1/2 has no HTTPS certificate | e-mail, same thread | `<179707757559.3247860.1183095056139485143@proton.me>` |',
 '| 12 Dec 12:14 | Follow-up to the Alpine mail after the end-to-end runs: 1/4 and the builder fix confirmed, 2/4 withdrawn, 3/4 reason corrected (v2 attached), 4/4 not run | e-mail, same thread | `<179707759743.3248091.18259957295434899743@proton.me>` |',
 '| 12 Dec 12:20 | Clamp `bytesused` of queued output buffers ([proof](../proofs/v4l2loopback__v4l2loopback__qbuf-bytesused/README.md)) | [`v4l2loopback/v4l2loopback#685`](https://github.com/v4l2loopback/v4l2loopback/pull/685) | PR |',
 '| 12 Dec 12:22 | End-to-end follow-up to the GRUB RFC ([proof](../proofs/gnu-grub__grub__multiboot-xen-cmdline/README.md)); held for list moderation because the sender is not subscribed | `grub-devel@lists.freedesktop.org`, same Cc | `<179707812793.3310668.7475098066016758014@proton.me>` |',
 '| 12 Dec 13:28 | `git-qrexec` logging line reads git\'s stdin, so Fedora clients hang ([proof](../proofs/unman__shaker__git-qrexec-stdin/README.md)) | [`unman/shaker#38`](https://github.com/unman/shaker/pull/38) | PR |',
 '| 12 Dec 13:37 | `yk-auth` accepts logins when the key file is empty or invalid ([proof](../proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md)) | [`QubesOS/qubes-app-yubikey#25`](https://github.com/QubesOS/qubes-app-yubikey/pull/25) | PR |',
 '| 12 Dec 13:37 | A Split GPG client can make the backend trust any key in its keyring, for all clients ([proof](../proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)) | [`QubesOS/qubes-issues#11398`](https://github.com/QubesOS/qubes-issues/issues/11398) | issue, Minor bug template, patch linked |',
 '| 12 Dec 13:38 | Screenshots sent unstripped when `xwininfo` or ImageMagick is missing ([proof](../proofs/nil0x42__qubes-screenshooter__unstripped-send/README.md)); the dom0 script does nothing on Xfce ([proof](../proofs/codewhitesec__qubes-keepass__xfce-window-id/README.md)) | [`nil0x42/qubes-screenshooter#4`](https://github.com/nil0x42/qubes-screenshooter/pull/4), [`codewhitesec/qubes-keepass#14`](https://github.com/codewhitesec/qubes-keepass/pull/14) | PRs |',
 '| 12 Dec 13:40 | Split `#11331` as HW42 asked: the policy-handler hang is now its own issue; `qubes-core-qrexec#256` now fixes both | [`QubesOS/qubes-issues#11399`](https://github.com/QubesOS/qubes-issues/issues/11399), [`#11331`](https://github.com/QubesOS/qubes-issues/issues/11331#issuecomment-7652595005) | new issue, body edit and reply |',
 '| 12 Dec 13:46 | `qubesd` on `main` rejects an empty firewall rule list and empty notes ([proof](../proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md)); marmarek replied that he hit it himself | [`QubesOS/qubes-issues#11400`](https://github.com/QubesOS/qubes-issues/issues/11400), [`QubesOS/qubes-core-admin#1019`](https://github.com/QubesOS/qubes-core-admin/pull/1019) | issue and PR |',
]) + '\nCorrected 12 Dec: the last 13 rows were added by a completeness sweep; these actions had been sent but were not listed here yet.\n'
e(M, ROW920, ROW920 + NEW)

bad = 0
for path, old, new in E:
    s = open(path, encoding='utf-8').read()
    n = s.count(old)
    if n != 1:
        print(f'FAIL {path}: old text found {n} times: {old[:80]!r}'); bad += 1
if bad: sys.exit(1)
for path, old, new in E:
    s = open(path, encoding='utf-8').read()
    open(path, 'w', encoding='utf-8').write(s.replace(old, new, 1))
print('applied', len(E), 'edits in', len({p for p, _, _ in E}), 'files')
