# FACTS: every claim on the EXP-U36 pages and its source

Paths are relative to the tracker root after docs.patch. "f02:46" means line 46 of that page's `logs/verification/f02.log`; first-run logs are named by file. Source lines are on qubes-core-admin `main` fb2b66d8 unless named otherwise; these files are unchanged since the installed e4f81ba1, except `qubesvm.py` line ~1952 (54618967, the reboot path only).

## Classification history of finding 1 (GitHub snapshot 2026-12-16T11:37Z)
- qubes-issues#11418 opened 2026-12-15 14:57Z as "... [sec:low]"; PR qubes-core-admin#1041 opened 15:33Z "[sec:low]"; both retitled `[bug:low]` 23:19Z.
- ben-grande review 17:02Z: "it would be able to call on the next boot also"; "this change is not deferred for the next boot is mostly usability". Inline: avoid writing on pre-set.
- ArrayBolt3 comment 23:22Z (issuecomment-7753200583): "I'm struggling to think of a situation where this bug has any meaningful security impact".
- #11418 body now: "I don't think this is a security issue. Only dom0 can change the template, and the qube gets the same policy decisions when it next starts with that template." Existing proof README says "The early tag update isn't a security issue".

## Finding 2 (proofs/QubesOS__qubes-core-admin__disposable-copies-active-template)
- pending change: f02:26-30 (template debian-13-xfce, active_template fedora-44-xfce). preload enabled: f02:17; first preload disp9938: f02:19.
- refill path: f02:33-36 (disp9938 answers), f02:46 (disp1057 active_template fedora-44-xfce), f02:84 (AttributeError get_feat_preload).
- direct path: f02:95 (rc=1), f02:187 (no attribute template_for_dispvms), f02:148 (disp1772 active_template fedora-44-xfce).
- load and restart: f02:241 (QubesPropertyValueError), f02:244-245 (restart rc=1). Repair: f02:268-271 (entries removed, qubesd active).
- first run: d3 lines 5-17 controls OK, 25-41 failed request, 66 leftover disp8872; d3b:3 second request, 73-123 five failed starts; d3c:25-27 repair by deleting active_template lines, qubesd active; p1 section 4b (lines 85-102).
- cause: dispvm.py L425-L439 (clone_properties excludes only "template"), L86-L94 (setter refuses non-disposable-template). release4.3 appvm.py L131-L139 refuses template change while running (d092db8b).

## Finding 3 (proofs/QubesOS__qubes-core-admin__shutdown-timeout-stale-running-state)
- f03b:9 (shutdown_timeout=3, poweroff -f at 2.2 s), :11 (timeout after 3.03 s), :12 (xl none, virsh shut off, qvm-ls Running), :22 Running, :25 already running, :27-28 shutdown retry/kill, :31 qvm-remove refused, :47-48 Begin shutting down 20:11:34, Halted 20:11:37, :50/:52 invalid domain identifier, :56-60 restart -> Halted.
- control f03: 7 attempts, guest poweroff at 0.2-1.4 s, all Halted, :70 NOT_WEDGED_IN_7_ATTEMPTS.
- first run: l3 section 4 (line 34 at 18:37:28; 35-37 timed out, killing; 70 Halted: Shutdown 18:38:28; 39 qubes.Log refused; 41 no qrexec socket; 59-60 already running; 40 power Running). l3b:3 power Running 18:52:43, :5 xl "invalid domain identifier", :6 restart, :8 Halted.
- cause: qubesvm.py L2044-L2104 (old_power_state restored in except), L1923-L1929 (stop handler sets Halted), L3034-L3035 (state re-read only if None/NA). bec21370 on main, main-staging, master only (git branch -r --contains). PR #941 closed, title "vm: do not cancel the shared lifecycle waiter on timeout".

## Finding 4 (proofs/QubesOS__qubes-core-admin__vm-config-large-value-failed-start)
- running: f04:10-12 (3071 OK, reads 3072 with newline), :14 (3072 rc=1), :16 (3073 chars still set).
- name message: f04:20 "must not exceed 46 bytes"; vm_config.py L54-L57 checks > 52.
- halted: f04:28 (4096 rc=0), :30 (4097), :32 (start fails), :37 Transient, :40 paused domain, :42 virsh paused, :69 qubesdb.Error, :74-78 kill -> cancel_start -> startup_task -> qubesdb.Error.
- second start: f04:88-97 Transient after masked clean-up (:80-86 `|| true`).
- control: followup:7-32 (qrexec timeout 1 s, Halted, no domain, Cancelling, Complete kill), :34-45 (3071 boots, reads 3072).
- first run: v1:41-43 (3071 OK, 3072 ERR), :55-61 (5000 B halted start), v1b:3 Transient; v1:49-54 (4c-4d FeaturesRequest and local writes changed nothing).
- cause: vm_config.py L35-L43 (writes every feature, no size check), qubesvm.py L1516-L1529 (cancel_start catches QubesVMError, CancelledError). 9bb1f6d8 on main only. release4.3 vm_config.py has the same on_domain_qdb_create.
- advisory 42 patch 1/7 subject: "ext/vm_config, ext/custom_persist: validate features on ... pre-set".

## Finding 5 (proofs/QubesOS__qubes-core-admin__system-info-cache-and-notify-updates)
- cache: f05:11 (before: ver-dvm1), :14 (template change), :15 (after, halted: still ver-dvm1), :16-17 (property ver-dvm2), :19 (after start: ver-dvm2).
- count: f05:22 (4500 ASCII digits), :24-25 (unhandled exception, ValueError 4300 digits); f05:27 (U+0662), :29-32 (ProtocolError not a digit).
- first run: d5:11-21 (cached test-dvm while actual test-dvm2), :29 (Whonix switch, cache right), :112-113 and journal :183/:194 (4500 digits ValueError). Non-ASCII never sent in the first run (grep NotifyUpdates).
- cause: internal.py L41-L66 (event list has tag add/delete, domain-start, property-set:default_dispvm; no template events), dispvm.py L319-L327 (default_dispvm defaults to active template), misc.py L140-L146 (isdigit then int, payload bytes).
- default policy: lab-probe 90-default.policy:45 `qubes.NotifyUpdates * @anyvm dom0 allow`.

## Finding 6 (proofs/QubesOS__qubes-core-agent-linux__qubes-log-service)
- mixed lines, second run: followup:60 (ver-a 6001 OK, ver-b 401 OK), :62 (total 6400, 399 clean, 1 midline, col0_forged 0, unprefixed 1), :63-64 samples.
- full disk, second run: f06:64 (tmpfs 100%), :65 back end, :67-69 three OK, :71 file 0 bytes. Source: OK at vm-log.c L253 (start) and L292 (per line).
- second run script errors: f06:40-43 SyntaxError, :49-55; :89 S2 OKs=1, :91 count 0.
- journal flood, second run: followup:68 (40001 / 201 OK), :70-71 (34800 / 200 stored, read as root).
- <0>, second run: f06:84 PRIORITY 0 session-1.scope, :88 #ForwardToWall=yes. First run: l1:28 `script` pty, :35 "Broadcast message from systemd-journald@logvm ... <0>priority 0 line".
- first run mixed: l3c:21 (16994 sent), :22 (150 sent), :23 (17144 lines, 110 clean, 40 spliced, 150 found). Full disk: l3c:27 (0 available), :28-33 (OK OK OK each), :34 (0 bytes, 0 journal lines). Journal flood: l2:8-10 (103027 flood, 150 sent, 111 stored, Suppressed 68169 from session-1.scope). Growth: l2:18 (603281032 bytes).
- relative path: l1:52-55 (/home/user/relative.log), f06:26-32 (/home/user/ver-rel.log).
- default deny: l0:43-53 six pairs deny; f06:20-23 NO_SHIPPED_POLICY, Request refused.
- sender name: l1:55 ("qubes.Log(work-test)[984]: sender2 <6> a line that imitates another qube"); l3:11 (PRIORITY, SYSLOG_IDENTIFIER qubes.Log(work-test), _UID 1000, _COMM qubes.Log).
- no allow rule: l1:37. autostart: l3b:14-17. autostart=no: l3c section 5 (Request refused, still halted). killed: l3c:40 (oks=8 rc=255 vchan closed early).
- sanitizer: harness-output.txt TOTAL line (3986 runs, 33631 lines, 0 reports, 0 bad); invalid names 9 refused; 4097-byte line ends "B..."; every-byte line 0 control bytes left. Harness source vm-log.c sha256 c6f1fd4d... equals main 573c5c05 vm-log.c.
- vm-log sha256 34af42e6...: l0:4, f06:17. Agent packages: l0:4, f06:15-16.
- policy files: first run prints them (l1:14, l3:49, l3b:12, l3c:15); second run doesn't, followup:72 removes 30-test-log2.policy.
- cause: vm-log.c L117-L136 (fopen "a", setbuf NULL), L164-L170 (fprintf unchecked), L289-L293 (OK per line). strace missing: f06:35. release4.3 and release4.2 have no vm-log.
- 204 repositories: src-grep-qubes-log.txt last line.

## Added for round 3 (source checks of 16 Dec, after the round-2 reader)
- clone bypasses the setter: qubes/__init__.py L785 at fb2b66d8, `self._property_init(prop, getattr(src, prop._attr_name))` inside clone_properties (def at L764).
- QubesDB limit: qubes-core-qubesdb main ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9, include/qubesdb.h L93 `#define QDB_MAX_DATA 3072`; daemon/db-cmds.c L127 `if (untrusted_hdr->data_len >= QDB_MAX_DATA) return 0;` -> 3072 bytes or more refused, matching 3071 OK / 3072 error.
- release4.3 d092db8b: qubes/ext/vm_config.py identical to main fb2b66d8 (git diff empty); qubes/api/misc.py L115-117 `isdigit()` then `int()`; qubes/api/internal.py vm_events list identical to main (no template events); DispVM default_dispvm default `(lambda self: self.template)` (dispvm.py L279-285).
- finding 2 restart coverage: first run d3b restart had only direct-request entries (disp5722, disp8872; d3c:15-24); the refill entry disp6451 of p1 4b was removed with qvm-remove before any restart (p1:95-108). Second run restarted with both kinds (f02:241-245).
- finding 3 timeouts: first-run logvm `shutdown_timeout` 60 (D) (l3:40 STATE); second-run control qube created without shutdown_timeout (f03:7), client used deprecated `--timeout=1` (f03 lines with FutureWarning).
- finding 4 reproduction lines as run: f04:6 (qvm-create), :27 (python set 4096), :31 (qvm-start rc=1), :35-37 (qvm-ls Transient), :39-40 (xl list paused); clean-up :81 xl destroy, :86 unset.
- finding 6: followup analysis printed `s[:40] + ' ... ' + s[-70:]` (decoded from the base64 in followup:61), so the ` ... ` in the sample is from the check. Full-disk commands as run: f06:62, :65, :66, :70. vm-log sha256 34af42e69741c614ae7cd2034fb42b96fa794e09a7822f7cecadc7a1fd6ea26b (l0:4, f06:17).
- Admin API probes: d5:84 in-scope calls all rc=127 (no answer), so only d5b:16 (19:28) shows the PermissionDenied refusals, volume.Clear QubesVMNotHaltedError and vm.Stats names ['dom0', 'sender2']. d5:84 still shows `vm.List vault (out of scope)` rc=126 and `backup.Info (not granted)` rc=126. The "(narrow policy)" refusal of +deferred is the probe's own label (d5:84, d5b:16); d5:85-86 "when wildcard * is allowed" printed nothing; d5b:17 printed plain from-fedora and +deferred from-debian. The test policy file 30-test-admin.policy is never printed, only removed (d5:87, d5b:18). d5b:6 `qvm-tags sender2 add guivm-work-test`.

## Lab record (proofs/QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14)
- first run: 00-lab-versions (17:09:16, boot dd0eb0cf, ksm_dom0=0, packages, total_memory 16383); last first-run log d5b 19:29:02. Second run: lab-probe (19:49:56, boot 08909bdd, host_ksm_run=1, dom0_ksm_run=0, packages, sha1s); followup ends 20:18.
- hashes: lab-probe:22-30 installed; source-hashes upstream; all equal except qubesvm.py (1afbd4e9 installed = e4f81ba1; 825d45a2 on main).
- d1: 12-56 states S0-S4 (root, base template, OS), 35-44 change back (S2c default, S2d pinned), 24 firewall rule after change, tags with exp-own-tag in every state 12-55, 30-34 Admin API refuses set/reset active_template.
- d2 section A (33-48), section B (49-62); O1 d2:55 (running named-disp on Debian, active feature lookup fedora); O2 d2:41 (features_own exp-dvm-feature test-dvm, tag exp-tag-test-dvm after template change).
- d4:15-36 clone halted on debian, booted ID=debian; verifier re-read only.

## Audit page extras
- scoped management: d5b:16 (prohibited properties, features, tags refused; volume.Clear refused on running; CloneTo failed on missing payload, not counted), d5b:17 (plain from-fedora, +deferred from-debian), d5:84 (vm.List dom0 shows dom0 and sender2, vm.List vault refused, Dom0HomeSize, backup.Info refused), vm.Stats names dom0 and sender2 (d5b:16 end).
- cache creation step: d5:6-7 "Qube already exists", removal :9-10 False.
- memory: d5b:35 (4305 digits write_rc=1; 2000 written), :36-39 (Stats len 8399 after 2000 digits).
- preloads: p1:34 (Paused, internal 1, completed 1, vm-config.from-dvm copied), :36-48 (ordinary feature kept disp838, handed over, from-dvm = dvm-copied, refill disp3612), section 3 (disp4712 ID=debian), 4a (disp26 ID=fedora), section 5 (disp7675 removed without --force; xvda and xvdb RO=1, xvde writable).
- vm-config: v1:4-25 (only vm-config.* exported, update and unset at once), v1:35 ("/" refused), v1b:12 (template's vm-config absent in app qube).
- related threads (API 16 Dec): #7276 open "Switching qube to Whonix template fails to add `anon-vm` qvm-tag ..."; #11182 closed "Deferred template change of a disposable template leaves its named disposables on the old template's root volume"; #941 closed; addon-whonix #31 closed. Search of qubes-issues since 13 Dec: only our #11418 and #11414.
