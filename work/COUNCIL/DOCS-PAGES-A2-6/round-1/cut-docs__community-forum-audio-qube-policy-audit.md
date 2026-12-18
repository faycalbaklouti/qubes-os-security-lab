# Community audit: Qubes OS Forum "Audio qube" guide (`t/audio-qube/20685`) and `sys-audio` `qrexec` policy

The policy from the Qubes OS Forum "Audio qube" guide gives a compromised audio qube no write, start, kill, shell, tag or microphone-attach privileges anywhere on Qubes OS 4.3. This is Post #1's `50-sys-audio.policy` (`https://forum.qubes-os.org/t/audio-qube/20685`, `#p-92806-configuring-policy-10`, revision 54). `sys-audio` can list and inspect only qubes tagged `audiovm-sys-audio`, so qubes whose `audiovm` is not `sys-audio` stay hidden. An upstream bug also tags new disposables whose template has no audio qube ([section 3](#3-interaction-with-upstream-qubes-bugs-and-setup-pitfalls), item 2). Its per-qube rules are tighter than the official Salt formula `qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-audio.sls`.

Three issues remain on Qubes OS 4.3:

1. `admin.Events * sys-audio @adminvm` delivers every event fired on `dom0` and on the global Qubes object (such as `default_netvm` and `updatevm` changes, `dom0` features, and `dom0` tags); replacing `*` with `+` and `+connection-established` stops that metadata leak.
2. Allowing `admin.Events +domain-spawn` triggers a service-filter bug in `qvm_start_daemon.py:888` that makes an audio-only `sys-audio` probe `CheckWithTemplate+gui` on every qube start, which led forum replies (`#133`, `#302`, `#404`, `#416`, `#458`, `#479`, `#480`) to suggest wider rules (`admin.Events *`, `admin.vm.property.GetAll *`, `+gui`, `device.block.Available`). Omitting `+domain-spawn` avoids the bug.
3. Moving audio out of `dom0` into `sys-audio` does not mitigate the `pacat-simple-vchan` port-`4714` microphone-detach bypass ([`05-HIGH`](../advisories/01-in-qubes-threat-model-qsb/05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping.md), [#11368](https://github.com/QubesOS/qubes-issues/issues/11368), PR [`qubes-gui-daemon#198`](https://github.com/QubesOS/qubes-gui-daemon/pull/198)), and places `/audio-input-config/<vm>` inside `sys-audio`'s own untrusted local QubesDB.

Nothing in the guide's policy is a Qubes security bulletin candidate. All policy results below were verified against the real `qrexec.policy.parser.FilePolicy`, `AdminExtension`, `QubesMgmtEventsDispatcher`, `qubes/ext/audio.py`, and `DAEMONLauncher(enabled_services=["audiovm"])` from `qubes-core-qrexec` and `qubes-core-admin` (`release4.3` and `main`).

## 1. How `sys-audio` communicates in Qubes OS 4.3

A dedicated `sys-audio` needs no VM-to-VM `qrexec` services:

| Mechanism / RPC | Needed in R4.3? | Role and security boundary |
|---|---|---|
| Xen `libvchan` ports `4713` (playback) & `4714` (capture) | Yes (not `qrexec`) | Client qubes (or Linux HVM stubdomains via `-qubes-audio:audiovm_xid=<xid>` / `qubes.SetAudioVM`) act as `libvchan` servers targeting `/qubes-audio-domain-xid` (verified on bare metal in [`Trace 59`](../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt)); `pacat-simple-vchan` in `sys-audio` connects as the client. |
| QubesDB `/audio-input-config/<vm>` | Yes (not `qrexec`) | `qubes.AudioInputEnable` and `qubes.AudioInputDisable` were removed in R4.3 (`qubes-gui-daemon` `c6acd17926`). `dom0` writes `/audio-input-config/<vm>` (`1` or `0`) directly into `sys-audio`'s QubesDB on `qvm-device mic attach/detach <vm> dom0:mic`. |
| `admin.Events`, `admin.vm.List`, `admin.vm.CurrentState`, `admin.vm.property.Get`, `admin.vm.feature.CheckWithTemplate` | Yes (`sys-audio -> dom0` read-only) | Used by `qvm-start-daemon --all --watch` inside `sys-audio` to discover qubes carrying the protected tag `audiovm-sys-audio`, read five properties (`audiovm`, `xid`, `stubdom_xid`, `virt_mode`, `is_preload`) and two features (`audio`, `audio-model`), and start or stop `pacat-simple-vchan`. |
| `qubes.Filecopy`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.VMShell`, `qubes.ConnectTCP`, `qubes.WaitForSession` | No (explicitly deny) | Stock `90-default.policy` leaves several cross-qube `@anyvm @dispvm allow` and `@anyvm @anyvm ask` paths open. Denying them in `30-sys-audio.policy` prevents a `sys-audio` compromised via USB or Bluetooth audio from spawning disposables or prompting AppVMs. |

## 2. Line-by-line review of Post #1 (`50-sys-audio.policy`), official Salt, `qusal`, and thread replies

### Post #1 (`#p-92806-configuring-policy-10`, lines 309-343)

| Post #1 rule | Verdict and R4.3 behavior |
|---|---|
| `admin.Events * sys-audio @adminvm allow target=dom0` | Needed to open the event stream, but `*` forwards global and `dom0` events (`property-set:default_netvm`, `updatevm`, `domain-feature-set:*`, `domain-tag-add:*`). Official `qvm/sys-audio.sls` has the same wildcard. Use `+` and `+connection-established` instead. |
| `admin.vm.List * sys-audio @adminvm allow target=dom0` | Needed. `qubesd` filters the list by `@tag:audiovm-sys-audio`, hiding `vault`, `sys-net`, and other non-audio qubes. (`+` suffices because `List` takes no argument.) |
| `admin.vm.CurrentState * sys-audio @adminvm` & `admin.Events +connection-established ... @tag:audiovm-sys-audio` | Harmless no-ops: `qvm-start-daemon` skips `AdminVM` power checks, and `connection-established` fires on `@adminvm`, not `@tag:audiovm-sys-audio`. |
| `admin.Events +property-pre-set_audiovm`, `+property-set_audiovm`, `+property-pre-reset_audiovm`, `+property-reset_audiovm`, `+property-reset_is_preload`, `+property-reset_xid`, `+property-reset_stubdom_xid`, `+domain-stopped`, `+domain-shutdown`, `+domain-start` | Correct R4.3 syntax (`:` written as `_`) and required so `sys-audio` handles live `audiovm` revocations, VM XID rotations across restarts, and R4.3 preloaded DispVM consumption. |
| `admin.Events +domain-spawn sys-audio @tag:audiovm-sys-audio allow target=dom0` | Triggers `qvm_start_daemon.py:888` bug. `on_domain_spawn()` is only for starting `qubes-guid` on HVM stubdomains, but line 888 checks `if "guivm" in self.enabled_services and ...: return`. When `"guivm"` is not enabled in `sys-audio`, that guard is `False` and falls through to `vm.features.check_with_template("gui", True)`, causing `CheckWithTemplate+gui` denials on every qube boot. Post #1 silenced the symptom with `CheckWithTemplate +gui ... deny notify=no`; omitting `+domain-spawn` (and denying remaining `admin.Events *` with `notify=no`) prevents `on_domain_spawn()` from firing. |
| `admin.vm.property.Get` (`+virt_mode`, `+klass`, `+audiovm`, `+is_preload`, `+xid`, `+stubdom_xid`) & `CheckWithTemplate` (`+audio`, `+audio-model`, `+supported-service.pipewire`, `+audio-low-latency`) | Read-only and scoped to `@tag:audiovm-sys-audio` (`netvm`, `ip`, `mac`, etc. stay denied). `+klass` (already in `admin.vm.List`), `+supported-service.pipewire`, and `+audio-low-latency` are unused by R4.3 `qvm-start-daemon`. |
| `admin.vm.property.GetAll * sys-audio @tag:audiovm-sys-audio deny notify=no` | Important defense. `EventsDispatcher` enables `cache_enabled=True`, making `qubesadmin` try `GetAll` once and fall back silently to per-property `Get`. Widen the target from `@tag:audiovm-sys-audio` to `@anyvm` and `@adminvm`. |

### Official Salt, community `qusal`, and forum replies

| Source | Issue found | Effect |
|---|---|---|
| Official `qvm/sys-audio.sls` | Grants `admin.Events *` on `@adminvm` and `@tag:audiovm-sys-audio`, and its `else` branch (`sys-audio.sls:76-80`) appends the AudioVM to `include/admin-local-ro` | Leaks all property/tag/firewall/device events on client qubes (and triggers `domain-spawn` `+gui` probes); `else` branch exposes `GetAll`, `firewall.Get`, and `notes.Get`. |
| Community `qusal` (`salt/sys-audio`) | Omits `+property-pre-set_audiovm`, `+property-pre-reset_audiovm`, `+property-reset_xid`, `+is_preload`, `+property-reset_is_preload`, and `+virt_mode` | When `qvm-prefs <vm> audiovm ''` runs on a live qube, `AUDIO.on_property_set` removes the `audiovm-sys-audio` tag before `property-set:audiovm` is evaluated, so without `property-pre-set_audiovm` `sys-audio` never learns audio was revoked and leaves `pacat-simple-vchan` connected. Also breaks R4.3 preloaded DispVMs, VM restarts, and Windows/HVM audio. |
| Forum replies `#302`, `#404` | `admin.Events * sys-audio @tag:audiovm-sys-audio allow` | Exposes every event on every audio client (`netvm` VPN switches, tag/feature edits, new qubes). Unnecessary on R4.3. |
| Forum replies `#133`, `#479` | `admin.vm.property.GetAll * ... allow` | No effect if appended below Post #1's deny (first match wins), but if placed above it `sys-audio` reads all ~49 properties of every audio client (`ip`, `mac`, `netvm`, `template`, `kernelopts`, `uuid`). |
| Forum replies `#416`, `#458`, `#480` | Allow `CheckWithTemplate +gui`, `+gui-emulated`, `admin.vm.device.block.Available * sys-audio dom0`, `admin.label.*`, `feature.Get +gui-*` | Exposes `dom0` block-device inventory and GUI metadata, and allowing `+gui` while `+domain-spawn` is active makes `sys-audio` run `start_gui_for_stubdomain()`. |

## 3. Interaction with upstream Qubes bugs and setup pitfalls

1. Microphone detach (`#11368` / PR `#198`) and untrusted `sys-audio` QubesDB: `qvm-start-daemon` inside `sys-audio` launches `pacat-simple-vchan` without `-n`, so a slow or stalled guest reader on port `4714` keeps capturing live room audio after `qvm-device mic detach` until `qubes-audio-daemon` in `sys-audio`'s template is patched with [`01-qubes-gui-daemon-pacat-mic-detach.diff`](../patches/verified/baremetal-and-community-20261211/01-qubes-gui-daemon-pacat-mic-detach.diff). `/audio-input-config/<vm>` lives in `sys-audio`'s local QubesDB while `dom0`'s tray (`mic.py:116-123`) tracks only `dom0`'s in-memory `self.attached_vms`, so a compromised `sys-audio` owns the physical microphone and can ignore detach or enable forwarding locally without `dom0`'s tray showing it.
2. Stale `audiovm-sys-audio` tag on disposables ([`49-MEDIUM`](../advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)): When system `default_audiovm` is `sys-audio`, an upstream `qubes/ext/audio.py` ordering bug tags new disposables (`dispXXXX`) with `audiovm-sys-audio` even when their DVM template has `audiovm=''`. `sys-audio` can read the disposable's name, power state, and `xid`, though it gets no audio vchan or mic access because `/qubes-audio-domain-xid` checks the `audiovm` property rather than the tag.
3. Setup steps outside policy: Post #1 does not explicitly tell users to run `qvm-prefs sys-audio netvm ''` (it appears only inside a collapsed `qvm-prefs` dump), uses `qvm-prefs sys-net audiovm 'sys-audio'` as its Case 2 example right after warning that `sys-net` should never have audio, and mentions combining `sys-usb` and `sys-audio` for USB headsets without noting that this puts untrusted USB buses in the same domain as all client audio and the microphone.

## 4. Am I affected?

Run these read-only checks in `dom0`:

```sh
# 1. Check for wildcard dom0 event leaks, +domain-spawn, or GetAll allow rules:
grep -nE 'sys-audio.*(@adminvm|domain-spawn|GetAll.*allow|admin\.Events +\*)' /etc/qubes/policy.d/*.policy /etc/qubes/policy.d/include/* 2>/dev/null

# 2. Verify sys-audio itself is offline and high-trust / network qubes do not route audio to it:
qvm-prefs sys-audio netvm audiovm default_dispvm 2>/dev/null
for vm in sys-net sys-firewall sys-whonix sys-usb vault; do
  qvm-check -q "$vm" 2>/dev/null && printf "%s: audiovm=%s\n" "$vm" "$(qvm-prefs "$vm" audiovm)"
done
```

## 5. Minimal hardened Qubes OS 4.3 `dom0` setup and `/etc/qubes/policy.d/30-sys-audio.policy`

Isolate `sys-audio` and clear `audiovm` on non-audio service and vault qubes in `dom0`:

```sh
qvm-prefs sys-audio netvm ''
qvm-prefs sys-audio audiovm ''
qvm-prefs sys-audio default_dispvm ''
qvm-service sys-audio audiovm on
for vm in sys-net sys-firewall sys-whonix sys-usb vault; do
  qvm-check -q "$vm" 2>/dev/null && qvm-prefs "$vm" audiovm ''
done
```

Place the policy at `/etc/qubes/policy.d/30-sys-audio.policy` (priority `30-` overrides `50-sys-audio.policy` and `90-default*.policy`):

```text
# /etc/qubes/policy.d/30-sys-audio.policy
# Minimal hardened Qubes OS 4.3 policy for a dedicated sys-audio AudioVM.

# 1. Bootstrap event stream and per-qube filtered VM list from dom0 ('+' only)
admin.Events                        +                            sys-audio  @adminvm                allow target=dom0
admin.Events                        +connection-established      sys-audio  @adminvm                allow target=dom0
admin.vm.List                       +                            sys-audio  @adminvm                allow target=dom0

# 2. Lifecycle & cache-invalidation events for assigned audio clients only
#    (+domain-spawn omitted so qvm_start_daemon does not probe CheckWithTemplate+gui)
admin.Events                        +domain-add                  sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +domain-delete               sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +domain-start                sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +domain-shutdown             sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +domain-stopped              sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-pre-set_audiovm    sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-set_audiovm        sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-pre-reset_audiovm  sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-reset_audiovm      sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-set_is_preload     sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-reset_is_preload   sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-set_xid            sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-reset_xid          sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-set_stubdom_xid    sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.Events                        +property-reset_stubdom_xid  sys-audio  @tag:audiovm-sys-audio  allow target=dom0

# 3. Read-only power state, 5 required properties, and 2 audio features
admin.vm.List                       +                            sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.vm.CurrentState               +                            sys-audio  @tag:audiovm-sys-audio  allow target=dom0

admin.vm.property.Get               +audiovm                     sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.vm.property.Get               +xid                         sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.vm.property.Get               +stubdom_xid                 sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.vm.property.Get               +virt_mode                   sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.vm.property.Get               +is_preload                  sys-audio  @tag:audiovm-sys-audio  allow target=dom0

admin.vm.feature.CheckWithTemplate  +audio                       sys-audio  @tag:audiovm-sys-audio  allow target=dom0
admin.vm.feature.CheckWithTemplate  +audio-model                 sys-audio  @tag:audiovm-sys-audio  allow target=dom0

# 4. Silently reject bulk property dumps and all other admin.Events (including +domain-spawn)
admin.vm.property.GetAll            *                            sys-audio  @anyvm                  deny  notify=no
admin.vm.property.GetAll            *                            sys-audio  @adminvm                deny  notify=no
admin.Events                        *                            sys-audio  @adminvm                deny  notify=no
admin.Events                        *                            sys-audio  @anyvm                  deny  notify=no

# 5. Block cross-qube and DispVM-spawning RPCs to and from sys-audio
qubes.Filecopy                      *                            sys-audio  @anyvm                  deny
qubes.Filecopy                      *                            @anyvm     sys-audio               deny
qubes.OpenInVM                      *                            sys-audio  @anyvm                  deny
qubes.OpenInVM                      *                            @anyvm     sys-audio               deny
qubes.OpenURL                       *                            sys-audio  @anyvm                  deny
qubes.OpenURL                       *                            @anyvm     sys-audio               deny
qubes.StartApp                      *                            sys-audio  @anyvm                  deny
qubes.StartApp                      *                            @anyvm     sys-audio               deny
qubes.GetImageRGBA                  *                            sys-audio  @anyvm                  deny
qubes.GetImageRGBA                  *                            @anyvm     sys-audio               deny
qubes.ClipboardPaste                *                            sys-audio  @anyvm                  deny
qubes.ClipboardPaste                *                            @anyvm     sys-audio               deny
qubes.VMShell                       *                            sys-audio  @anyvm                  deny
qubes.VMShell                       *                            @anyvm     sys-audio               deny
qubes.VMExec                        *                            sys-audio  @anyvm                  deny
qubes.VMExec                        *                            @anyvm     sys-audio               deny
qubes.VMExecGUI                     *                            sys-audio  @anyvm                  deny
qubes.VMExecGUI                     *                            @anyvm     sys-audio               deny
qubes.VMRootShell                   *                            sys-audio  @anyvm                  deny
qubes.VMRootShell                   *                            @anyvm     sys-audio               deny
qubes.ConnectTCP                    *                            sys-audio  @anyvm                  deny
qubes.ConnectTCP                    *                            @anyvm     sys-audio               deny
qubes.WaitForSession                *                            sys-audio  @anyvm                  deny
qubes.WaitForSession                *                            @anyvm     sys-audio               deny
```

## 6. Verification and test limits

Validate the policy file in `dom0` with `qubes-policy-lint /etc/qubes/policy.d/30-sys-audio.policy`, then confirm `sys-audio` no longer receives `dom0` events by running an event listener inside `sys-audio` while toggling a dummy `dom0` feature (`qvm-features dom0 audio-policy-test 1 && qvm-features --unset dom0 audio-policy-test`; expect zero `dom0` lines printed in `sys-audio`) and playing sound from an attached client qube.

Offline `pytest` tests used the actual `qubes-core-qrexec` (`FilePolicy` / `StringPolicy`, 27 request evaluations) and `qubes-core-admin` (`AdminExtension`, `QubesMgmtEventsDispatcher`, `qubes/ext/audio.py`, and `DAEMONLauncher(enabled_services=["audiovm"])` across Linux PVH, Windows HVM `stubdom_xid`, R4.3 preloaded DispVM activation, XID rotation, and live `audiovm` revocation on both `release4.3` and `main`). Bare-metal Qubes OS 4.3.2 verified `/qubes-audio-domain-xid` QubesDB wiring ([`Trace 59`](../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt)), while live PipeWire playback/capture inside a separate `sys-audio` domain with `30-sys-audio.policy` installed was not run on hardware.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
