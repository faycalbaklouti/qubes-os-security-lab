# EXP-U63 lane notes

- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T04:33:42Z
- lane model: Claude Opus 5.5 (anthropic/claude-opus-5-5), per PI_MODEL in this session

## Lab (private overlay u63 on aws4)

- L0: aws4, boot_id f5499e3c-8777-430a-b19c-e05bdad32330, KSM run=1, QEMU mem-merge=on (KSM on at L0). dom0 KSM off (run=0).
- dom0 boot_id 9415e87f-9a52-4518-b844-4b8bfd292d53, Qubes release 4.4.1 (Rdevel), Xen 4.22.0 (xen-hypervisor-4.22.0-1.18.fc41), kernel 6.18.66-2.qubes.33.fc41.
- Updated from rdevel current-testing at 04:42Z: qubes-core-dom0 4.4.1-1.96 -> 4.4.1-1.99 (changelog: fb2b66d8), python3-qubesadmin and qubes-core-admin-client 4.4.3-1.64 -> 1.66, qubes-usb-proxy-dom0 4.3.8-1.13 -> 1.14.
- Installed files byte-identical to upstream: qubes-core-admin main fb2b66d8a11b (appvm, dispvm, qubesvm, __init__, events, features, ext/vm_config, api/internal, api/misc, app), addon-whonix cc2b3689 (4.4.0-1.4), addon-kicksecure a889f199 (4.3.2-1.6).
- Baseline rpm -V qubes-core-dom0: only ".M....... /var/run/qubes" (runtime dir mode).
- dom0 user session logged in over QMP key input at 04:46Z (greeter password from LAB.md) so qrexec-policy-agent can show ask prompts.

## Duplicate check (04:34Z)

- submissions.md (03:24Z), tracker advisories/proofs/docs, JUDGE-QUEUE items/claimed/done/held, GITHUB-SNAPSHOT (taken_at 03:38Z, 238 items): nothing covers 01-06.
- Anonymous GitHub search: org:QubesOS "active_template" (65 hits; related only: qubes-issues#11182 closed, core-admin#919 closed, qubes-manager#458 open, core-admin-client#555/#517), org:QubesOS deferred template anon-vm (2 unrelated). org:QubesOS "qubes.Log" hit the anonymous rate limit (not checked).
- EXP-U62 (perf2bm, R4.3.2) already confirmed the NotifyUpdates 4,500-digit ValueError of 05 live.

## Finding 01 (live, this lane's own scripts: run/10..13)

- Case A (anon-whonix, whonix-workstation-18 -> fedora-44-xfce while running): tags anon-vm and sdwdate-gui-client dropped at once while active_template stayed whonix-workstation-18, xid 8 unchanged, guest still Whonix (/etc/whonix_version 18, anon-ws-base-files 3:7.4-1, root vm-whonix-workstation-18-root). Guest qubes.GetDate: Request refused (rc 126) -> answered 2026-12-15T04:51:43+00:00 (rc 0); policy daemon logged "denied by policy 90-default.policy:34" -> "allowed to dom0". OpenURL/OpenInVM/StartApp -> personal: deny (80-whonix.policy:43/38/48) -> ask (90-default.policy:53/49/60); live OpenURL -> personal showed the dom0 "Operation execution" prompt (screenshot logs/f01-A3-ask-prompt.png) and blocked until the guest's 150 s timeout (rc 124), then Escape. The qube's own sdwdate-gui.ConnectCheck was denied about every second (notification flood) until shutdown. After shutdown: active_template reset, root vm-fedora-44-xfce-root, boots Fedora 44; tags absent (correct now). Restored.
- Case B (work, fedora-44-xfce -> whonix-workstation-18 while running): anon-vm and sdwdate-gui-client added at once, gui-events-max-delay=100 written; guest still Fedora (xid 10, root vm-fedora-44-xfce-root). sdwdate-gui.ConnectCheck -> sys-whonix: refused -> gateway script answered "y"; sdwdate-gui.Connect: refused -> connected (rc 0); whonix.NewStatus: refused -> allowed but rc 127 (no such service on whonix-gateway-18). Changing back while running removed the tags; gui-events-max-delay=100 stayed after shutdown (removed by hand).
- Case K (Kicksecure add-on; debian-13-ks = clone of debian-13-xfce with feature kicksecure=1, no real Kicksecure template): running Fedora qube -> debian-13-ks: sdwdate-gui-client added at once, ConnectCheck refused -> "y"; running debian-13-ks qube -> Fedora: tag removed at once, ConnectCheck "y" -> refused while still running the marked system.
- Code reading (fb2b66d): extension handlers attach to LocalVM.__handlers__ (qubes/ext/__init__.py:48-49); post-events run in reversed MRO (qubes/events.py:172-176), so the add-on handlers run before AppVM.on_property_set_template pins active_template (qubes/vm/appvm.py:61-76, 204-209); qubes.property.__set__ writes the new template first (qubes/__init__.py:267) and active_template's default lambda returns it.

## Later notes

- guide read: qubes-core-admin, qubes-core-admin-addon-whonix, qubes-core-admin-addon-kicksecure 2026-12-15T06:24:07Z (no code was written in these repositories; the only code changes were test-only edits of installed files in the private lab, each restored with rpm -V clean or back to the baseline)
- skills still loaded in this context (no compaction happened): qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council
- 02 path 1 and path 2 tested separately (logs 30, 31); clone=False arms (32-35); follow-up 36: with clone=False a disposable made during the pending change boots the deferred template's root
- 03: forced timing, 2 of 2 trials at 19.4-20.4 s wedged qubesd's state for that qube (log 60)
- 04: confirmed; qvm-kill clears the paused domain (log 40)
- 05: confirmed; 4,300 digits handled, 4,301 fails (log 50)
- 06: file splitting 1/300, false OK on a full disk, 0/150 second-sender lines in the journal under a 200,000-line flood, relative path accepted, no wall in a GUI terminal (logs 70-72)
- qubes.GetDate is passed on to clockvm (sys-net, running) by dom0 (qubes-rpc/qubes.GetDate at fb2b66d8; log 91); the issue text says "system time", not "dom0 clock"
- dom0 prompt dialog does not close on Escape; real QMP mouse clicks on Cancel were used (logs 88 and the 05:39Z, 05:46Z clicks)
- Councils: EXP-U63-VERIFY-F01F02 round 1 (third-family read, done); EXP-U63-F01-ISSUE rounds 1-3 (plan, prose, prose). Claude Fable 5.2 returned an empty answer in every round.
