# Facts: QubesOS/qubes-issues#11418 (our own open issue, rewritten in place; kind bug, priority low)

Title: unchanged: Whonix and Kicksecure tags change before a new template takes effect [bug:low]
Release line: R4.4 (development), qubes-core-dom0 4.4.1-1.96, qubes-core-admin-addon-whonix 4.4.0-1.4, qubes-core-admin-addon-kicksecure 4.3.2-1.6.
What the user sees (opening): changing the template of a running qube changes its Whonix or Kicksecure tags at once, but the qube keeps running its old template until the next boot. Policy rules that match those tags apply at once.
Both directions, observed (state only these results, no generalisation to all policy): a running Whonix-Workstation switched to a Fedora template loses `anon-vm` and can read the dom0 clock with qubes.GetDate, which policy refuses for Whonix-Workstations. A running Fedora qube switched to the Whonix-Workstation template gets `anon-vm` and `sdwdate-gui-client`: its qubes.GetDate calls are refused and its sdwdate-gui.ConnectCheck call to sys-whonix is allowed, while it still runs Fedora. A Debian template with the kicksecure feature does the same with `sdwdate-gui-client`.
Who hits it and when: an administrator who changes the template of a running qube between a Whonix or Kicksecure template and another one, on Qubes OS 4.4.
Steps (as run on 15 Dec 2026, dom0):
1. Start anon-whonix, which is based on whonix-workstation-18.
2. qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'   -> Request refused
3. qvm-prefs anon-whonix template fedora-44-xfce
4. qvm-tags anon-whonix | xargs
5. qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
6. Run the command from step 2 again.
Expected: step 6 prints "Request refused", as step 2 does; the qube keeps `anon-vm` while it runs; its tags follow the new template when it shuts down and it boots the new template next time. Design sources: a deferred template change "only applies on the next boot" (QubesOS/qubes-core-admin#870), and QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the template in use.
Actual (observed, decisive lines, in a code block, not repeated in the fold): `qvm-tags anon-whonix | xargs` -> "audiovm-dom0 created-by-dom0 guivm-dom0" (anon-vm and sdwdate-gui-client gone); `qubesdb-read /qubes-base-template` -> "whonix-workstation-18"; step 6 -> "2026-12-15T09:58:18+00:00".
Why it isn't a security issue (exactly one sentence, the reason ben-grande gave in the #1041 review): only dom0 can change the template, and the qube gets the same policy decisions when it next starts with that template.
Cause pointer: the extensions update the tags in their property-set:template handlers, which run before the qube class records the old template as active_template: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/appvm.py#L61-L76
Workaround: shut the qube down before changing its template.
Affected releases: R4.4 only. Qubes OS 4.3 refuses to change the template of a running qube (code, not a test run): https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/appvm.py#L131-L139
Related: QubesOS/qubes-issues#11372 covers another code path (preloaded disposables).
Fix: our open PR QubesOS/qubes-core-admin#1041 (records the old template earlier in core-admin). In its review ben-grande asked not to write in pre-set; deferring the tag update in the Whonix and Kicksecure extensions is proposed there. Point to it as "Fix discussion", no detail in the issue.
Mention: the body already has "cc @ben-grande, since this is about deferred template changes." Keep it (no new mention).
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md ; full log of the stock run: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/arm-1-stock.sh.log
Fold (one, under Additional information, decisive lines of the stock run only, quoted exactly from the log, with [...] for left-out lines; the reverse case, plus the A2 tag events that Actual doesn't show):
--- A2. the change
$ qvm-prefs anon-whonix template fedora-44-xfce
events seen by an Admin API client:
  anon-whonix domain-tag-delete:sdwdate-gui-client tag=sdwdate-gui-client
  anon-whonix domain-tag-delete:anon-vm tag=anon-vm
  anon-whonix property-set:active_template newvalue=whonix-workstation-18 oldvalue=fedora-44-xfce
  anon-whonix property-set:template newvalue=fedora-44-xfce oldvalue=whonix-workstation-18
[...]
--- B2. the change
$ qvm-prefs work template whonix-workstation-18
$ qvm-tags work | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui work 'grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template'
ID=fedora
fedora-44-xfce
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
y
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm @default qubes.GetDate'
Request refused
Kind: bug (ben-grande on #1041: "mostly usability"; the kind council chose bug:low). No security-grounds paragraph; only the one sentence above.
Do not write: the full trace, test sections D-G, gui-events-max-delay, package hashes, boot ID, the `Models used:` line.
Disclosure facts: AI models found the bug, ran the steps on a Qubes OS 4.4 development install and wrote the text; nothing was checked by hand.
