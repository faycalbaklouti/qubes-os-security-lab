# Batch 5: independent evidence audit

Four of eleven entries support a specific defect in the pinned source. Five need live evidence, one is a code note, and one repeats a case the tracker already assessed. None of the supplied logs establishes a confidentiality, integrity or isolation break. No entry warrants a `sec` tag on this evidence.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0045-02 | needs-live-verification | [bug:low] | parser only | parser only | partial | Custom policy delegates one include | none found | Constructed command, not a daemon trace or execution |
| Q44-G-0108-03 | needs-live-verification | [bug:low] | filter only | filter only | partial | Non-admin event subscription, restrictive rules, missing cache entry | none found | Test forces invalidation and substitutes the subscriber |
| Q44-G-0044-02 | needs-live-verification | [bug:low] | decision only | decision only | partial | Non-anonymous source under the tested date rule | none found | Template eligibility only, not general qube existence |
| Q44-G-0113-03 | duplicate | [bug:low] | intended handler | intended handler | partial | TemplateVM or StandaloneVM reports Windows tools | EXP-U7 covered-clean:88; ENTRY-VMDATA:51 | Previously reviewed behavior, not a demonstrated leak |
| Q44-G-0115-04 | code-note | [bug:low] | retry logic | retry logic | partial | Balancing enabled, memory shortfall and slow donor | none found | Requested sleeps are not measured blocking or starvation |
| Q44-G-0132-03 | confirmed-source | [bug:mid] | clone/load mismatch | property absent | partial | Explicit nonzero setting on disposable template; child still saved at reload | none found | Invalid property round trip, not a live daemon crash |
| Q44-G-0112-01 + Q44-G-0110-03 | confirmed-source | [bug:low] | key mismatch | rejection refuted | partial | Feature advertisement on the reporting VM | none found | R4.3 test counts missing method, not an invalid key |
| Q44-G-0137-01 + Q44-G-0093-01 | confirmed-source | [bug:mid] | backup pipe | backup pipe | partial | VM backup destination with substantial stderr; separate stdio callers | none found | Wait-before-drain confirmed; no fixed threshold or permanent orphan proved |
| Q44-G-0030-01 + Q44-G-0031-01 | confirmed-source | [bug:low] | startup wait | startup wait | partial | Startup waits for an agent; separate reconnect with outstanding work | 0031 only: ADV 25:199; h01:109 | Deadline covers connection only; fallback PIDs are not daemon FD counts |
| Q44-G-0050-01 + Q44-G-0052-01 | needs-live-verification | [bug:low] | buffering; 65000 | buffering; 64 | partial | Separate GUI domain or explicitly authorized registration backend | none found | One pending task and temporary file growth, not daemon failure |
| Q44-G-0133-02 + Q44-G-0113-01 | needs-live-verification | [bug:low] | handout branch; device claim refuted | handout branch; device claim refuted | partial | Preload with deferred networking or failed readiness; separate conflicting device assignments | none found | Recovery omitted; fake assignments skip identity lookup |

## How to read the results

I reviewed the eleven `RESULTS.md` rows other than the already excluded #2. Each row counts once. A paired row can confirm a narrower defect without confirming its other half. `partial` means a real component ran in the recorded test, but a substitution or omitted step matters to the claim. The TSV's `yes` applies only to the narrowed source defect. `unknown` means the claimed impact is unresolved, not that the two trees differ. `no` rejects the specified defect, not every related possibility. For a repeat, code note or open question the tag is a triage ceiling, not a filing recommendation.

I read each corresponding `work/hNN*` source and `work/leadNN_*.log` for both releases. I did not run the harnesses, validate how the saved binaries were built, or test a live Qubes system. The logs record local experiments, not independent reproductions. No live KSM state or timing inference is available. `RESULTS.md` gives few upstream line numbers; the references below are from the checkouts, not estimates from log labels.

Paths are relative to `<lanes>/qubeswave/trees/{r44,r43}`. `A` is `qubes-core-admin` (`f4313e5` / `d092db8`), `Q` is `qubes-core-qrexec` (`b36b251` / `205db68`). Other repositories are named below. Line pairs are **r44 / r43**; a single range applies to both unless marked otherwise. I checked identical spans directly and compared changed implementations. The supporting trees were `qubes-core-vchan-xen` (`866285a` / `a1337c2`), `qubes-core-qubesdb` (`ec6e829` both), `qubes-app-linux-usb-proxy` (`7c09f19` / `ae8b603`) and `qubes-core-agent-linux` (`8966e19` / `e1cf558`).

I searched `history.tsv` and `ref/tracker` at `8ec8443`, including `advisories`, `proofs`, all seven `audit/phase1/*.md` files, `docs`, `work` and `verification`. I compared service and function names, behavior and earlier dispositions. “None found” is limited to these local records. It is not a claim about current upstream issues. `ADV` refers to `advisories/02-outside-threat-model-worth-fixing`. `hNN` below identifies the batch script and matching log by row number.

## Findings

### 1. Q44-G-0045-02: policy user field

The real include editor and action constructors retain the value in both trees. `h01_user_param_py.py:43` builds the supposed daemon output itself. `h01_exec_parse.c:22` supplies a separate literal to the real parser. The results support a parsing mismatch, not a completed request. The ask case reads a rule attribute; it never displays or answers a prompt. The caller would need authority over the include, not just permission to call its service. The shipped writable include has no active grants. No target-side action or escape from delegated authority was observed.

Evidence: `Q/policy.d/90-admin-policy-default.policy:23`, `include/admin-policy-rwx`; `Q/qrexec/policy/admin.py:227–251 / 195–219`, `parser.py:1177–1192,1266–1285 / 1148–1163,1236–1255`; `Q/daemon/qrexec-daemon.c:881–997,1182–1277 / 881–997,1182–1279`; `Q/libqrexec/exec.c:536–643`. Phase 1 `qrexec.md` §1 concerns interrupted writes, not field interpretation.

### 3. Q44-G-0108-03: deletion events

The collection removes the VM before firing `domain-delete`. If the rebuilt inventory lacks the name, the parser substitutes `@default`. The two custom rules then give different answers from the pre-delete checks. But `h03:77` adds its own pre-delete cache clear and tests a named callback. Real delivery uses `*`; the separate named dispatcher removes a VM handler. Ordering between different matching keys cannot be inferred from one handler set. A warm cache can retain the old target. The subscriber controls neither deletion nor invalidation. No unauthorized event payload or lost notification was captured. Application close and subscription cancellation are separate from deleting a VM.

Evidence: `A/qubes/app.py:837–847 / 560–570`; `api/internal.py:81–84,104–171`; `api/admin.py:65–102,1357–1393 / 63–100,1038–1076`; `ext/admin.py:149–175,192–225 / 136–192`; `events.py:180–243 / 139–175`; `Q/qrexec/policy/parser.py:431–462,1040 / 420–451,1013`. ADV 89 covers global GUI visibility; `docs/submissions.md:27` concerns forwarding `features-request`, not removal.

### 4. Q44-G-0044-02: disposable target classification

`h04:18` replaces the inventory RPC. It uses real UUID expansion and only the copied `90-default.policy`. The parser checks disposable eligibility before applying the redirect. The negative controls matter: a non-template and an absent name both fail. Thus the log distinguishes a matching eligible template from everything else, not existence independently of eligibility. The source supplies a candidate, not the inventory. The default file denies `anon-vm` first. No client result, effective installed policy stack or disclosure to the calling qube was recorded.

Evidence: `Q/qrexec/utils.py:151–176 / 150–175`; `Q/qrexec/policy/parser.py:674–683,1040,1207–1261 / 661–670,1013,1178–1231`; `A/qubes-rpc-policy/90-default.policy:34–35`. Phase 1 `qrexec.md` §4 is about ask expansion; ADV 20:177–195 is about matching; ADV 61:47 concerns a stalled clock service.

### 5. Q44-G-0113-03: Windows Tools provisioning

This repeats the Linux standalone case in `work/EXP-U7/covered-clean.md:88` and the broader assessment in `work/ENTRY-VMDATA-20261217/INVENTORY.md:51`. These are prior design checks, not an existing vulnerability ticket. One earlier shorthand needs correction: the OS, RPC clipboard, maxmem and timeout assignments are not all conditional on being unset. The four later defaults are. `h05` labels the same fake class twice and replaces feature lookup with a dictionary. The real handler excludes template-based callers; both advertised RPCs are allowed by the base policy. Some settings are inherited through template lookup, but the test starts no child or HVM. Normal guests already receive timezone information unless suppressed. It shows neither a new disclosure nor a bypass of that suppression.

Evidence: `A/qubes/ext/windows.py:27–84`, `api/misc.py:42–124 / 36–103`, `vm/qubesvm.py:3316–3322 / 2820–2826`, `A/templates/libvirt/xen.xml:95–106,221–230 / 95–106,219–228`; `A/qubes-rpc-policy/90-default.policy:25,28`. R4.4 `qubes/tests/ext_windows.py:50` expects these provisioning values.

### 6. Q44-G-0115-04: memory balancing

A guest supplies memory information, not Xen's actual allocation or the scheduler. The real watcher holds the global lock while balancing. The code deliberately clears outdated markers to avoid starving a VM and distinguishes no change from slow progress. `h06` changes `mem_used` directly, skips the intervening full balance, scripts Xen readings and replaces `mem_set`, release handling and sleep. Its 0.50 seconds is a sum of five requested delays, not elapsed time. It never runs the watcher or a competing request. This is a retry-policy observation, not evidence that other VMs starve.

Evidence: `A/qubes/tools/qmemmand.py:146–169 / 144–167`; `qubes/qmemman/systemstate.py:219–235,529–633 / 158–174,456–559`; `algo.py:47–60,246 / 47–60,244`. R4.4 additionally releases unclaimed memory. Phase 1 `core-admin.md` M1 concerns oversized numeric input; `proofs/QubesOS__qubes-core-admin__qmemman-balance-guards/README.md` concerns donor accounting, early exit and maximum allocation.

### 7. Q44-G-0132-03: disposable property round trip

R4.4 has a real save/load inconsistency. An administrator must have **explicitly stored** a nonzero reboot allowance on the disposable template. An inherited default alone is insufficient. The real constructor copies set backing attributes without invoking the setter. `PRELOAD_OUTDATED_IGNORED_PROPERTIES` affects comparison, not copying. Creation saves the child. On reload, stage 2 sets auto-cleanup before stage 4 invokes the rejecting setter, even with events disabled. This precedes domain-load cleanup. Normal removal can eliminate the record before reload. `h07:20–45` uses two substitute property holders, not a real AppVM, daemon or full store. The log proves a setter exception, not a boot failure. R4.3 lacks the property.

Evidence, R4.4: `A/qubes/vm/qubesvm.py:990–1001`, `vm/dispvm.py:34–83,296–317,420–439,626–638,1020–1044`; `qubes/__init__.py:165–177,230–267,651–676,708–789`; `qubes/app.py:1465–1499,1523–1526,1551–1560`. `proofs/QubesOS__qubes-core-admin__810-reboot-followup/README.md` concerns handling an actual reboot, not XML reload.

### 8. Q44-G-0112-01 + Q44-G-0110-03: feature names

Both branches accept the illustrated characters in QubesDB paths. Supported RPCs can be advertised by template-based VMs; the other tested families have template restrictions. The real `service.` hook does not validate `supported-service.`. On R4.4 the receiving extensions can store names that the Admin API argument check rejects. Listing keys is a different operation. **R4.3's 8/8 result is a false positive.** `h08:102–109` uses the abstract class and catches any `ProtocolError`. R4.3 decodes ASCII, then reports “no such method” because only the concrete admin class defines Remove. Even a valid key would fail this test. It also sends every removal to the AppVM, uses plain dictionaries and makes `save()` a no-op. Neither release ran the CLI, cloned a qube or proved persistent corruption.

Evidence: `qubes-core-qubesdb/daemon/db-cmds.c:38–72`; `A/qubes/api/misc.py:54–80 / 51–69`, `ext/supported_features.py:35–106`, `ext/services.py:114–140,225–275`, `ext/core_features.py:108–178`, `features.py:59–95`, `vm/__init__.py:376–380 / 340–344`; `api/__init__.py:188–243 / 150–208`; `api/admin.py:105–114,1403–1405,1518–1532 / 1081–1084,1164–1174`. `docs/submissions.md:28` covers the number of advertisements, not their names.

### 9. Q44-G-0137-01 + Q44-G-0093-01: subprocess output

9a is a code note. The helpers collect piped output through `communicate()` unless callers override the streams. Suspend has its own timeout. A substituted local emitter returned 16 MiB and 4 MiB; a sleeping process still had a PID shortly after cancellation. That is neither an actual orphaned qrexec client nor measured dom0 exhaustion. 9b is source-confirmed: a VM backup uses a stderr pipe, and the monitor waits for exit before draining it on error. Backpressure can prevent exit. Closing the input does not drain stderr; cancelling the monitor does terminate the process. The fixture cancels after 0.5 seconds. It establishes neither a universal 192 KiB threshold nor permanent deadlock. A local-file backup lacks this target process.

Evidence: `A/qubes/vm/qubesvm.py:2142–2170,2250–2395 / 1732–1760,1835–1980`; `qubes/backup.py:791–823,872–882,926–980 / 798–830,876–886,927–981`; `Q/libqrexec/remote.c:109–122`. `proofs/QubesOS__qubes-core-admin__1024-commits/README.md:3–13` covers input closure and a full send queue, not stderr draining.

### 10. Q44-G-0030-01 + Q44-G-0031-01: startup and restart

10a is source-confirmed only as a deadline gap. Connection setup has a timer; the subsequent greeting has no matching deadline. The normal parent polls repeatedly for readiness. The launcher waits under the starting VM's lock, not a global lock. The no-wait path differs. `h10` uses direct mode and socket stubs, checks only that a process remains at 2.51 seconds, then kills it. It does not observe qubesd. Real R4.4 vchan also watches peer death; a silent open peer is not a dead one.

10b duplicates ADV 25:199 and `verification/adversarial-review/third-pass/h01-qrexec-c-result.json:109`. Restart closes the old channel and clients and clears pending slots without terminating outstanding policy work. The reaper still calls `waitpid`. `h10_daemon_driver.py:86,142,156` counts sleeping fallback executables, not the direct children in the pending table. Eight existing PIDs prove no FD trend or unbounded growth. Leak detection was disabled, and the diagnostic assertion covers only selected strings from the second run. Phase 1 `qrexec.md` §§3 and 7 describe distinct slot and logging errors.

Evidence: `Q/daemon/qrexec-daemon.c:235–457,813–848,1052–1164` both, restart `1594–1664 / 1601–1671`; `Q/libqrexec/vchan_timeout.c:8–69`; `qubes-core-vchan-xen/vchan/io.c:301–318 / 105–111`; `A/qubes/vm/qubesvm.py:1548,1719–1720,2561–2643 / 1407,1575–1576,2129–2211`.

### 11. Q44-G-0050-01 + Q44-G-0052-01: GUI replies and registration

11a requires a separate GUI domain. `h11:26–37` substitutes executables and calls the transport directly for Ask, not its response validator. Notify awaits a reply but ignores its content. One pending coroutine at 0.4 seconds does not show a stalled daemon; the connection handler closes the writer in `finally`. R4.4 also captures stderr, unlike R4.3. Neither test measures memory pressure on the actual daemon.

11b requires a service-specific authorization; the supplied base policy denies registration. The test supplies the environment itself, substitutes temporary paths and logging, and measures 20 distinct registrations. The service locks the directory, rejects repeated arguments for that service and intentionally appends new ones. The input limits really are 65,000 and 64 bytes. Their ratio is not a measured slowdown. A standalone reparse is not a timed cache reload: the watcher marks state outdated and `get_policy()` reloads on demand. No installed rotation policy, device-specific grant or service disruption was established.

Evidence: `Q/qrexec/server.py:83–120`, `client.py:57–80 / 58–97`, `tools/qrexec_policy_exec.py:62–163,343–417`, `tools/qrexec_policy_daemon.py:84–139`, `policy/utils.py:27–105`; `Q/qubes-rpc-dom0/policy.RegisterArgument:31–38,63–70,76–147`; `A/qubes-rpc-policy/90-default.policy:13–15`. ADV 20:161–171 covers GUI trust. `history.tsv:100,340` and `docs/submissions.md:58` cover policy disclosure and malformed rules, not file growth.

### 12. Q44-G-0133-02 + Q44-G-0113-01: preload handout and device prompts

12a shows a plausible interrupted handout. A deferred network change is required for the uplink case. The packaged service can return 3. The error is not the timeout for which `get_preload()` schedules cleanup. A readiness failure can skip consumption on unpause. But `h12:27–109` seeds the flags, disables events, forces readiness and bypasses selection, real network handlers and the normal unpause sequence. Its empty event list is sampled before scheduled tasks would necessarily run. Later requests check for gaps, shutdown removes auto-cleanup VMs, and an online reload schedules cleanup for saved interrupted preloads. Neither a permanently running disposable nor a permanently empty pool follows.

12b's stale-attachment proof is refuted. Conflicting assignments to running frontends can schedule independent confirmations. `h12:117–183` uses port-only matches, a fixed fake assignment, an always-allow reply and a recording extension. It changes a frontend list, not the backend device inventory. Real conflict resolution passes a cloned assignment to the backend, which looks up the device again. With a different nonmatching ID, R4.4 can return `UnknownDevice` and R4.3 can raise `ProtocolError`. USB rejects a non-USB object; block rejects unknown devices. Ten pending calls are neither ten visible dialogs nor ten attachments. No wrong-device delivery was observed.

Evidence: `A/qubes/vm/dispvm.py:847–869,963–996,1058–1148 / 672–694,761–794,856–946`; `vm/mix/net.py:355–405 / 359–409`; `vm/mix/dvmtemplate.py:66–122` both, `602–617,757–800 / 562–577,723–766`; `qubes-core-agent-linux/qubes-rpc/qubes.WaitForNetworkUplink:12–21`. `A/qubes/ext/utils.py:81–110,154–174,213–263`; `device_protocol.py:1396–1430,1561–1573 / 1388–1420,1551–1563`; `ext/block.py:514–523,624–639 / 532–541,642–657`; `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:576–609,671–693 / 604–637,699–721`. ADV 49 and phase 1 `core-admin.md` M4 and L2 cover different preload, device-parent and numeric-validation problems.
