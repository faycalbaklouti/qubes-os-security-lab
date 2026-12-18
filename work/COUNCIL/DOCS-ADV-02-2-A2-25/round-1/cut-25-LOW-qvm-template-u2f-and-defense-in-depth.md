# <a name="qvm-template-qubes-app-u2f-and-remaining-third-pass-defense-in-depth-findings"></a>qvm-template trusts keys of disabled template repositories, plus smaller U2F, qrexec, backup and Whonix fixes

The dom0 tool that installs templates checks each package against the key of whatever repository the update qube names, including repositories you turned off. So a compromised update qube can make `qvm-template` install a Qubes-signed testing or community template when you chose the stable channel. 

None of these findings is a security vulnerability under the Qubes threat model. The `qvm-template` check still requires a valid Qubes signature on every package, and Qubes OS trusts those keys by default, so the bug only overrides your choice of channel. The U2F PIN commands need a policy that allows `ctap.ClientPin`, which is denied by default, and then they can only lock everyone out of the security key. The Whonix template item needs a dom0 administrator to switch an existing qube to a Whonix template. The rest only deny service, stay inside one qube, are reachable only from dom0, or have no security impact demonstrated.

These bugs are worth fixing because several silently override user choices. 

| Status | 18 December 2026 |
|---|---|
| Severity | LOW. Two items are MEDIUM in their narrow contexts: the U2F PIN commands and the backup chunk race. |
| Threat model | Outside. Each item was downgraded below this tracker's QSB bar, is outside the Qubes threat model, or needs a non-default setup with no exploit shown on a default installation. |
| Shown by | Unit tests, sanitizer harnesses, private mount namespaces, `nft --debug=netlink` and read-only checks in a live dom0. None had a live cross-qube exploit. The long qrexec argument was also run live on 16 December 2026. |
| Upstream | Sent for the qrexec, Whonix firewall, Salt and Xfce items. The rest were not sent, see [Upstream](#upstream). |
| Workaround | None, apart from restarting a qube that lost qrexec |

## <a name="plain-english-summary"></a>Findings at a glance

| Finding | Rating | Upstream |
|---|---|---|
| [qvm-template keys][s-qvmt] | LOW | Not sent |
| [U2F proxy][s-u2f] | MEDIUM and LOW | Not sent |
| [split-gpg2][s-gpg2] | LOW | Not sent |
| [Backup restore][s-backup] | MEDIUM | Not sent, no fix |
| [Whonix template][s-wswitch] | LOW | Not sent |
| [Whonix firewall][s-wfw] | LOW | Sent, open |
| [qrexec][s-qrexec] | LOW | Partly sent |
| [File copy and USB][s-misc] | LOW | Not sent |
| [Stubdomain GUI][s-stub] | LOW | Issue closed |
| [Salt, libvirt, Xfce][s-config] | LOW | Partly sent |

[s-qvmt]: #qvm-template-trusts-the-keys-of-disabled-template-repositories
[s-u2f]: #u2f-proxy-pin-commands-and-response-filtering
[s-gpg2]: #split-gpg2-small-parsing-and-assertion-bugs
[s-backup]: #backup-restore-can-delete-a-chunk-it-already-verified
[s-wswitch]: #a-qube-switched-to-a-whonix-template-keeps-a-clearnet-default-disposable
[s-wfw]: #the-whonix-workstation-firewall-lets-ipv6-packets-out-that-arent-tcp
[s-qrexec]: #qrexec-a-long-argument-and-the-table-of-pending-calls
[s-misc]: #file-copy-usb-proxy-image-converter-and-input-fuzzer
[s-stub]: #the-stubdomain-gui-agent-reads-past-its-buffer-after-a-reconnect
[s-config]: #salt-libvirt-and-xfce-configuration

## <a name="1-qvm-template--qvm-template-gui-trust-gpg-keys-of-disabled-template-repositories-h08-01"></a>qvm-template trusts the keys of disabled template repositories

Qubes OS 4.3.2 ships three template repositories turned off (`enabled = 0`) in `/etc/qubes/repo-templates/qubes-templates.repo`:

- `[qubes-templates-itl-testing]`
- `[qubes-templates-community]`
- `[qubes-templates-community-testing]`

The community key `RPM-GPG-KEY-qubes-4.3-templates-community` is on disk too, with the fingerprint `2721 9F35 8EDC BF66 8131 4B0B 2A4B A672 B8D0 B898`.

`qvm-template` reads the keys of **all** these repositories. It ignores `enabled = 0` and the options `--disablerepo`, `--enablerepo` and `--repoid`. The untrusted update qube tells dom0 which repository each package comes from, and dom0 checks that name only for its format. dom0 then verifies the package against that repository's key.

`qvm-template-gui` runs a second `qvm-template --yes install` without `--repoid`. So a compromised update qube can show `Repository: qubes-templates-itl` during the info lookup and switch to `qubes-templates-community-testing` for the install.

An independent review downgraded this to LOW, as defence in depth. dom0 still requires an authentic RPM signature (`rpmcanon` and `rpmkeys --checksig`), checks the package name `RPMTAG_NAME` and enforces the version order with `rpm.labelCompare`. Qubes OS already imports the Community, Unstable and Devel Host keys into dom0's rpmdb by default, and a compromised template doesn't compromise dom0. The bug can override `enabled = 0` or `--disablerepo` with upstream-signed testing or community templates and spoof the GUI repository label.

A mocked unit test verified this, not a live install. The scripts are `reproducers/H07-H08-u2f-splitgpg2-qvm-template/verify_all.py` and `verify_qvm_template_fix.py`.

The fix is [`h08-01-qubes-core-admin-client-qvm-template-main.patch`](../../patches/verified/core-python/h08-01-qubes-core-admin-client-qvm-template-main.patch) for `main`, with [`r43`](../../patches/verified/core-python/h08-01-qubes-core-admin-client-qvm-template-r43.patch) for `release4.3`. It replaces the [withdrawn combined patch 04](../../patches/third-pass/04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch). The patch makes dom0 determine which repositories are enabled, honouring `enabled=`, `$releasever`/`${releasever}` and the options `--repoid`, `--enablerepo` and `--disablerepo`. It rejects disabled or unknown repositories without falling back to `args.keyring` for unknown ones.

<details>
<summary>Code locations and functions</summary>

The code is in `qubes-core-admin-client/qubesadmin/tools/qvm_template.py:629-689, 759-778, 1065-1067, 1155-1158`, byte-identical in the live dom0 package `python3-qubesadmin-4.3.36-1.fc41`, and in `qubes-manager/qubesmanager/qvm_template_gui.py:762-789`.

`get_keys_for_repos()` reads all sections without checking `enabled = 0` or the command-line options. `qrexec_repoquery()` accepts `entry.reponame` from the update qube with only a regex format check. In `download()` and `install()`, dom0 picks `keys.get(entry.reponame)` and verifies the RPM against that single key. `verify_rpm()` does the signature, name and version checks.

The patch rejects non-enabled or unknown `reponame` values in `qrexec_repoquery()`, `download()` and `install()`.

</details>

## <a name="2-qubes-app-u2f-ctap-21--ctapclientpin--_raw_ok--split-gpg2-hardening-h07-cand-0104"></a>U2F proxy: PIN commands and response filtering

The review of `qubes-app-u2f` (`c3e581b080c4`, v2.0.8, after QSB-120) and `qubes-app-linux-split-gpg2` (`506ed5d5d17d`, v1.1.16, after QSB-124) found `0` bugs at the QSB bar. It verified `4` smaller defects with `reproducers/H07-H08-u2f-splitgpg2-qvm-template/test_invariants.py` (`15/15 passed`). 

### PIN commands that need no touch

Rated MEDIUM in this narrow context. The `ctap.ClientPin` service forwards the administrative commands `SET_PIN` (`0x03`) and `CHANGE_PIN` (`0x04`) with `new_pin_enc`. Neither needs a physical touch. A qube that may use the service can set an unknown PIN or change the global one. That locks all other qubes out of the key until a destructive factory reset.

The same service maps the fields `permissions` and `permissions_rpid` to the CBOR keys `7` and `8`, instead of the CTAP 2.1 keys `9` and `10`. That breaks legitimate CTAP 2.1 tokens that use permissions. It also lets raw qrexec callers pass admin permission masks (`0x3F`) through keys `7` and `8`.

Qubes 4.3 denies `ctap.ClientPin` by default, so an administrator must explicitly allow it. The lockout is a denial of service. No credential can be stolen and no unauthorized assertion made, because `u2f.Authenticate+<hash>` still enforces `allowList` filtering and the commands `0x07..0x0D` remain blocked.

### A denied PIN service still lets one field through

 `CborResponseWrapper.to_bytes()` returns its cached `_raw_ok` whenever it is set. When policy denies `ctap.ClientPin`, `_modify_info()` deletes key `0x06` (`pin_uv_protocols`) from the response data but doesn't clear `_raw_ok`. So key `0x06` still reaches the client qube, and unknown CBOR keys from the untrusted `sys-usb` pass through unstripped. If key `0x06` is absent or GetInfo failed, `_modify_info()` raises `KeyError` or `TypeError` instead.

This weakens schema filtering and breaks functionality. Standard CTAP2 clients ignore unknown keys.

### Smaller U2F proxy bugs

These overlap [`13-LOW-u2f-proxy-and-usb-proxy.md`](13-LOW-u2f-proxy-and-usb-proxy.md). An `elif` leaves CTAP2 enabled when both `ctap1-disable` and `ctap2-disable` files exist. `hidemu.py:178` doesn't check the bounds of `event.output.size`. Empty or short APDU frames raise unhandled exceptions.

They need the non-default pair of disable files, stay inside the qube (`/dev/uhid`), or only end one request.

### Fixes for the U2F proxy

[`h07-qubes-app-u2f-ctap-main.patch`](../../patches/verified/core-python/h07-qubes-app-u2f-ctap-main.patch) adds deep CBOR sanitization and CTAP 2.1 `permissions` checks. Its tests and logs are in the [patch index](../../patches/verified/core-python/README.md). It supersedes the earlier [`10-qubes-app-u2f`](../../patches/third-pass/10-qubes-app-u2f-ctap-validation.patch).

For the smaller bugs, apply it together with [`p5 …qubes-app-u2f-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-u2f-main.patch). The `ctap2-disable` fix remains only in [`patches/qubes-app-u2f.patch`](../../patches/qubes-app-u2f.patch).

## split-gpg2: small parsing and assertion bugs

These overlap [`14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md`](14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md). `estream_unescape` parses 1 hex digit (`char[1:2]`) instead of 2. The `nocomp` flag of `allow_keygen` skips the curve check. Overlong vault UIDs hit the `MAX_LINE_LENGTH` assertion, and `run()` reads buffered bytes after close.

They affect only prompt text, the explicitly unsupported `allow_keygen=yes`, or availability.

The fix is [`s6 …split-gpg2-main.patch`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch) with [`p5 …split-gpg2-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch). They supersede [`patches/qubes-app-linux-split-gpg2.patch`](../../patches/qubes-app-linux-split-gpg2.patch).

<details>
<summary>Code locations of the U2F and split-gpg2 items</summary>

PIN commands: `qubes-app-u2f`, `qubesctap/sys_usb/qctap_client_pin.py:35-37` and `qubesctap/ctap2.py:46-48, 409-465`. `ClientPIN` inherits the `_get_field_key` mapping.

Denied PIN service: `qubes-app-u2f`, `qubesctap/protocol.py:635-648, 673-680` and `client/qctap_proxy.py:96-103, 132-148`. `_modify_info()` deletes the key from `wrapped_resp.data`.

Smaller U2F bugs: `qubes-app-u2f`, `protocol.py:421-433, 566`, `client/hidemu.py:81-109, 178-180` and `ctap1.py:55`.

split-gpg2: `qubes-app-linux-split-gpg2`, `splitgpg2/__init__.py:436, 502, 849, 873, 1090, 1283-1293`.

</details>

## <a name="3-backup-restore-duplicate-enc-chunk-unlink--fifo-drain-h05b-04"></a>Backup restore can delete a chunk it already verified

A compromised backup storage qube can make dom0 delete a verified chunk without knowing the passphrase. The restore doesn't track which chunk names it has seen, and it deletes `<chunk>.enc` after decrypting it.

The storage qube sends a duplicate `<chunk>.enc` while an earlier large chunk is still being imported. The `scrypt` authentication of the duplicate fails, and dom0 then deletes the verified chunk that is still waiting in the extraction queue, while `qfile-dom0-unpacker` is still running. The error marker goes to the tail of the queue, so the extractor works through the queued entries first.

A harness confirmed the deletion. The narrow race was not exploited live, and the final restore outcome is unknown. The review rated it MEDIUM race hardening, not at the QSB bar (`qsb_worthy: false`).

No fix is linked. The [old patch 04 is WITHDRAWN](../../patches/third-pass/04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch), and its original diff touches only `qubesadmin/backup/dispvm.py` and `qubesadmin/tools/qvm_template.py`. It does **not** touch the extractor or the `seen_files` fix it was credited with. The earlier attribution is RETRACTED.

<details>
<summary>Code locations and the test</summary>

The code is in `qubes-core-admin-client/qubesadmin/backup/restore.py:657-660, 1225-1256, 1499-1504, 1554-1625` and `qubes-core-admin-linux/dom0-updates/qfile-dom0-unpacker.c:98, 125`.

`_restore_vm_data()` never tracks already-seen chunk names, and `_verify_and_decrypt()` unlinks `<chunk>.enc` after decrypting (`restore.py:1255`). The duplicate arrives while `ExtractWorker3` is still importing the earlier chunk. When `scrypt` authentication fails, `restore.py:1251` runs `os.unlink(fulloutput)`, which deletes the previously verified chunk already sitting in the `to_extract` FIFO. `qfile-dom0-unpacker` is still alive (`restore.py:1619`). `QUEUE_ERROR` is appended at the tail of `to_extract` (`restore.py:1621`), so `ExtractWorker3` drains the queued entries first.

The test is `reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py::test_04_restore_verify_and_decrypt_unlinks_existing_fulloutput`.

</details>

## <a name="4-h12-05-folded-into-dom0-bom-01--h12-06-whonix-workstation-firewall"></a>Whonix: a re-templated qube and the workstation firewall

### A qube switched to a Whonix template keeps a clearnet default disposable

This has the same root cause as the template-switch item on [page 03](03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md) and [`15-LOW-whonix-wrong-netvm-safety-rails.md`](15-LOW-whonix-wrong-netvm-safety-rails.md), which was judged non-QSB and LOW. It needs a deliberate template switch by a dom0 administrator. The stock `anon-whonix` and newly created Whonix qubes are unaffected. An independent review downgraded the third-pass report to LOW and folded it into that item. 

1. When an administrator switches an existing app qube's template to `whonix-workstation-18`, Qubes adds `@tag:anon-vm` but leaves `default_dispvm` at `default-dvm`, behind `sys-firewall`. `90-default.policy` lets a qube run `qubes.VMShell`, `VMExec` and `VMExecGUI` in `@dispvm` without a prompt, and `80-whonix.policy` doesn't override that. So that re-templated qube can start a clearnet disposable without a prompt.
2. Setting the Whonix workstation or gateway feature by hand doesn't apply the tags and features. A standalone qube flagged that way stays without `@tag:anon-vm` until qubesd restarts.

Both were reproduced in `reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py`.

### The Whonix workstation firewall lets IPv6 packets out that aren't TCP

Inside `table inet filter output`, the rule `ip protocol != tcp counter reject` compiles with an implicit `meta nfproto ipv4` check, as `nft --debug=netlink` confirmed. So IPv6 packets that aren't TCP skip the reject rule and hit `counter accept` at line `424`. Rated LOW and outside the Qubes threat model.

There is no cross-qube impact: `sys-whonix` drops all IPv6 traffic on `vif*` and disables IPv6 forwarding. It is reported as [Whonix/whonix-firewall#21][wf21], with the fix in [Whonix/whonix-firewall#22][wf22].

<details>
<summary>Code locations of the Whonix items</summary>

Template switch: `qubes-core-admin-addon-whonix`, `qubeswhonix/__init__.py:203-255, 277-287`. `on_property_set_template()` adds the tag without updating `default_dispvm`. The policy lines are `90-default.policy:102,131,135`. `on_whonix_ws_feature_set()` and `on_whonix_gw_feature_set()` omit `apply_tags_and_features()`.

Workstation firewall: `whonix-firewall/usr/bin/whonix-workstation-firewall:393-397, 422-425`.

</details>

## <a name="5-additional-verified-non-qsb--hardening-defects-from-h01-h04-h06-h09-and-h11"></a>qrexec: a long argument and the table of pending calls

### A long service argument takes down the caller's qrexec

A qrexec call whose service name and argument exceed about 4 KiB is refused, and the qrexec-daemon of the calling qube exits in dom0. dom0 then can't reach that qube over qrexec until the qube restarts. A command line over 4 KiB that dom0 sends to a qube makes the target's daemon exit. The control vchan ring is 4096 bytes, which was verified live through `gntdev` maps in dom0.

The live run of 16 December 2026 on bare-metal Qubes OS 4.3.2 with the official `qubes-core-qrexec` 4.3.15 packages showed both ([proof][proof261]). The message layouts rule out one qube disabling another's qrexec this way, but this was not tested.

This only denies service. It fails closed, with no policy or firewall bypass. To recover, restart the qube: `qvm-shutdown --wait <QUBE>; qvm-start <QUBE>`.

It is reported as [QubesOS/qubes-issues#11377][i11377], which is open. This audit closed its pull request [QubesOS/qubes-core-qrexec#261][pr261] unmerged on 16 December 2026. With that change in dom0, a long call made the target lose qrexec when the target still ran the official agent.

### Policy handlers and the table of pending calls

After the agent in a qube restarts, the daemon clears its table of pending policy calls without killing the policy handlers that still run. After the reconnect, a stale handler can match a reused `SOCKET<fd>` ident. This was reproduced on `libvchan-socket`. It needs a rare agent restart inside the qube, a stalled request and a colliding file descriptor, and it connects only to targets that policy allows for the same qube. 

An unmatched `MSG_SERVICE_CONNECT` makes the daemon log the ident of a slot one past the end of the table. With all 256 slots full, UBSan confirmed a one-element read past the table at index `256`. It only reads into dom0's log `/var/log/qubes/qrexec.<vm>.log`, and nothing is disclosed to any qube.

A policy handler killed by a signal leaks its pending slot, because the daemon reaps only children that exited normally. A forked per-request child also dereferences NULL when the service name is longer than 255 bytes. That crash is only in `main` (4.4.x), not in 4.3.15. These bugs crash only the forked child, never the daemon, are unreachable under default policies, and deny service only to the caller.

The log read and the leaked slot are reported as [QubesOS/qubes-issues#11331][i11331] and [QubesOS/qubes-issues#11399][i11399]. Pull request [QubesOS/qubes-core-qrexec#256][pr256] fixes both, and all three are open.

<details>
<summary>Code locations of the qrexec items</summary>

Long argument: `qubes-core-qrexec`, `daemon/qrexec-daemon.c:681, 1501, 1546` and `agent/qrexec-agent.c:411, 606`. `libxenvchan_send` returns `-1` for a message larger than the ring.

Agent restart: `daemon/qrexec-daemon.c:599-615, 1620-1625`. `handle_agent_restart()` clears `policy_pending` without killing still-running policy children.

Log read: `daemon/qrexec-daemon.c:603-613`. It logs `policy_pending[i].params.ident` with `i == policy_pending_max + 1`.

Child crash and leaked slot: `daemon/qrexec-daemon-common.c:528-531, 579` (`main`/4.4.x only) and `qrexec-daemon.c:822-823`. The child crashes if `parse_qubes_rpc_command()` returns `NULL`, and `reap_children()` skips signalled children (`!WIFEXITED`).

</details>

## File copy, USB proxy, image converter and input fuzzer

### The file-copy receiver's mount options

In `qfile-unpacker`, a single `mount(..., MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL)` ignores `nodev`, `noexec` and `nosuid`, because a bind mount needs a second `MS_REMOUNT | MS_BIND` call for them. This was verified in a private mount namespace. The live `/home` is already `nosuid,nodev`. The hardening has no effect. No security impact was demonstrated.

The new `flock` logic of the setuid-root `qfile-unpacker` lazily unmounts any mount point passed in `argv[2]` or `$QREXEC_REMOTE_DOMAIN`, without checking that it created that bind mount. This was reproduced in a private mount namespace. It is only in upstream `main` commit `240165e`, **not** in the live 4.3.48. It is an availability and hardening issue for a local user in the same qube. Another qube can't reach it, and the default Qubes user already has passwordless `sudo`.

### USB proxy, image converter and input fuzzer

Four smaller defects have no cross-qube security impact:

1. `USBDevice` overwrites its name with the serial number, a functional bug that [`13-LOW`](13-LOW-u2f-proxy-and-usb-proxy.md) describes.
2. Spaces or quotes in the identity fields of `sys-usb` degrade its own Admin API entry to `UnknownDevice`. Of 4008 property injections, 0 got through.
3. `qvm-convert-img` splits `SRC` at the first `:`. This is same-qube command-line confusion: the GUI wrappers fail closed, and nothing is disclosed across qubes.
4. The upstream `input-proxy` fuzzer never resets `optind`, so it tests capabilities only on its first input. A custom policy-oracle fuzzer and 2.95M exhaustive event checks passed with 0 violations.

<details>
<summary>Code locations of the file-copy, USB, converter and fuzzer items</summary>

Mount options: `qubes-core-agent-linux`, `qubes-rpc/qfile-unpacker.c:247, 271`.

Unmount: `qubes-core-agent-linux`, `qubes-rpc/qfile-unpacker.c:103-117, 242-245, 314-317`.

USB proxy: `qubes-app-linux-usb-proxy`, `core3ext.py:297-312, 396-398`. The name bug is in `self._name`.

Image converter: `qubes-linux-utils`, `qubesimgconverter/__init__.py:304-312`.

Input fuzzer: `qubes-app-linux-input-proxy`, `fuzz/input-proxy-receiver_fuzzer.c:44-71`.

</details>

## The stubdomain GUI agent reads past its buffer after a reconnect

On a stubdomain GUI reconnect, `double_buffer_init()` allocates a new 8192-byte buffer without resetting its offset or count. ASan reports a `heap-buffer-overflow READ of size 7904`.

This only denies service inside the stubdomain. The bytes read out of bounds flow from the less trusted stubdomain toward dom0, where `qubes-guid` aborts on the version mismatch. dom0's own `qubes-guid` calls `double_buffer_init()` only once. The item was part of the bundled issue [QubesOS/qubes-issues#11326][i11326], which this audit closed without a maintainer reaction.

<details>
<summary>Code locations of the stubdomain item</summary>

`qubes-gui-agent-xen-hvm-stubdom`: `gui-common/double-buffer.c:34-42, 66` and `txrx-vchan.c:146`. The fields not reset are `data_offset` and `data_count`.

</details>

## Salt, libvirt and Xfce configuration

### Salt ignores `pci-strictreset` and changes qubes in test mode

The Salt module `qvm.prefs` silently ignores the documented hyphenated `pci-strictreset` while it reports fake `changes` with `retcode=0`. It also doesn't detach removed `pcidevs`, and it changes state under `test=True`. This affects only Salt states that a dom0 administrator runs, and the shipped Qubes formulas write it as `pci_strictreset`.

The test-mode part is fixed by pull request [QubesOS/qubes-mgmt-salt-dom0-qvm#43][salt43], sent on 13 December 2026 and still open.

### A libvirt patch sets an event value twice and skips init and dispose

Qubes patch `0020`, from upstream 12.8.0 and not in the live 4.3.2 libvirt 10.5.0, places `VIR_DOMAIN_EVENT_STOPPED_REBOOT = 8` before `= 0`. That makes `VIR_DOMAIN_EVENT_STOPPED_LAST == 8`, but `virEnumToString` safely returns `NULL`/`unknown`, with no out-of-bounds read. Patch `0006` omits `libxl_dominfo_init/dispose`. These are functional and hygiene bugs only, with no memory corruption or security impact.

### The lock shortcut opens the logout dialog

The dom0 Xfce defaults bind both `<Primary><Alt>l` (`xflock4`) and `<Control><Alt>L` (`xfce4-session-logout`), and GTK3 normalizes both to `Ctrl+Alt+l`. In dom0, Ctrl+Alt+L opens the logout dialog instead of locking the screen. `xscreensaver-xfce.desktop` also targets the absent `xscreensaver` instead of `xfce4-screensaver-4.18.4`. `xfce4-screensaver` was verified to lock across suspend on its own.

This is dom0 desktop configuration, and a qube can't trigger it. The shortcut is fixed by pull request [QubesOS/qubes-desktop-linux-xfce4#39][xfce39], sent on 13 December 2026 and still open, which also closes [QubesOS/qubes-issues#10688][i10688].

<details>
<summary>Code locations of the Salt, libvirt and Xfce items</summary>

Salt: `qubes-mgmt-salt-dom0-qvm`, `_modules/ext_module_qvm.py:688, 815-821, 875, 916-995`.

libvirt: `qubes-core-libvirt`, `0020-libxl-Propagate-reboot-stopped-reason.patch:25-32` and `0006-...patch:37-65`.

Xfce: `xfce4-settings-qubes-dom0`, `xfce4-keyboard-shortcuts.xml.qubes:15, 20` and `xscreensaver-xfce.desktop:112-113`.

</details>

## Upstream

The state of each finding on 17 December 2026, from the [list of submissions](../../docs/submissions.md) and the [accounting of unsent patches of 12 December](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission):

| Finding | State |
|---|---|
| qvm-template | Not sent. RPM signatures are still checked, and those keys are trusted by default anyway. |
| U2F proxy | Not sent. The items duplicate or overlap `QubesOS/qubes-issues#10981`, `#11131` and `qubes-app-u2f#42`–`#44`, or stay in the same qube. |
| split-gpg2 | Not sent. The split-gpg2 bug that was demonstrated went out separately as [qubes-issues#11366][i11366], on advisory 58. |
| Backup restore | Not sent: no fix exists, and the race was not exploited. |
| Whonix template switch | Not sent: it needs a dom0 user action. |
| Whonix workstation firewall | [whonix-firewall#21][wf21] and [#22][wf22], open |
| qrexec long argument | [qubes-issues#11377][i11377] open. Pull request [#261][pr261] withdrawn on 16 December 2026. |
| qrexec log read and leaked slot | [qubes-issues#11331][i11331] and [#11399][i11399], fixed by [qubes-core-qrexec#256][pr256], all open |
| qrexec agent restart | No submission recorded |
| Salt test mode | [qubes-mgmt-salt-dom0-qvm#43][salt43], open |
| Xfce lock shortcut | [qubes-desktop-linux-xfce4#39][xfce39], open |
| The other items | Not sent: informational, same-qube, dom0-local or functional only |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of a program, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The check used standalone harnesses and static analysis of source and binaries. 

<details>
<summary>Coverage, proof files and rerun command</summary>

The check covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM.

`elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`).

`py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC). It found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls.

In the mechanism suite [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect. Neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs.

`22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class A2. 

The proof is [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with its JSON verdict [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Corrections to this page

12 December 2026: added [upstream status by patch](#upstream).

An earlier claim that the withdrawn patch 04 fixed the backup chunk race is RETRACTED: its diff never touched that code.

On 18 December 2026 the qrexec item was corrected. The page said a long argument makes the target qube's qrexec-daemon and qrexec-agent exit until reboot. The live run of 16 December 2026 showed that the caller's own daemon exits and the call is refused, until the caller restarts. A long command line from dom0 is what makes a target's daemon exit.

## Review records

<details>
<summary>Finding IDs, the third-pass reviews and the reproducers (links)</summary>

| Section | Finding IDs |
|---|---|
| qvm-template | `H08-01` |
| U2F proxy | `H07-CAND-01` (PIN commands), `H07-CAND-02` (denied PIN service), `H07-CAND-03` (smaller bugs) |
| split-gpg2 | `H07-CAND-04` |
| Backup restore | `H05B-04` |
| Whonix | `H12-05` (template switch, folded into `DOM0-BOM-01`), `H12-06` (workstation firewall) |
| qrexec | `h01` `L1` (long argument), `L2` (agent restart), `L3` (log read), `L4` (child crash and leaked slot) |
| File copy | `h04` `H04-OTM-01`, `H04-OTM-02` |
| USB, converter, fuzzer | `h06` `H06-NQ-01`..`04` |
| Stubdomain | `h09`, a non-QSB lead |
| Salt, libvirt, Xfce | `h11` `H11-SALT-01`, `H11-LIBVIRT-01`, `H11-XFCE-01` |

The qvm-template item was downgraded to `LOW` by the independent review [`v08-qvm-template`](../../verification/adversarial-review/third-pass/v08-qvm-template-verdict.json). The U2F and split-gpg2 items come from [`h07-gpg2-u2f`](../../verification/adversarial-review/third-pass/h07-gpg2-u2f-result.json). The backup item comes from [`h05b-backup-restore`](../../verification/adversarial-review/third-pass/h05b-backup-restore-result.json), which rated it `MEDIUM` race hardening. The Whonix items were reviewed by `v12-net-fw-whonix`, which downgraded `H12-05` to `LOW`.

The sanitizer harnesses were built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

The reproducers are [`reproducers/H07-H08-u2f-splitgpg2-qvm-template/`](../../reproducers/H07-H08-u2f-splitgpg2-qvm-template/), [`reproducers/H05B-01-to-03-paranoid-restore-and-appicons/`](../../reproducers/H05B-01-to-03-paranoid-restore-and-appicons/) and [`reproducers/H12-01-to-04-firewall-nftables/`](../../reproducers/H12-01-to-04-firewall-nftables/).

</details>

[wf21]: https://github.com/Whonix/whonix-firewall/issues/21
[wf22]: https://github.com/Whonix/whonix-firewall/pull/22
[i11377]: https://github.com/QubesOS/qubes-issues/issues/11377
[pr261]: https://github.com/QubesOS/qubes-core-qrexec/pull/261
[proof261]: ../../proofs/QubesOS__qubes-core-qrexec__261-v3/README.md
[i11331]: https://github.com/QubesOS/qubes-issues/issues/11331
[i11399]: https://github.com/QubesOS/qubes-issues/issues/11399
[pr256]: https://github.com/QubesOS/qubes-core-qrexec/pull/256
[i11326]: https://github.com/QubesOS/qubes-issues/issues/11326
[salt43]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/43
[xfce39]: https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/39
[i10688]: https://github.com/QubesOS/qubes-issues/issues/10688
[i11366]: https://github.com/QubesOS/qubes-issues/issues/11366

Models used: findings and most reviews by models the records don't name, review of the Whonix items by Kimi K3, patch repair and verification by Claude Opus 5.5, patch review by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.
