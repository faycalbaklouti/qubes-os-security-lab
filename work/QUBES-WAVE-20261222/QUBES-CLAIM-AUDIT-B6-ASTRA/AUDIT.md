# Batch 6: what the ten records establish

None of the ten records establishes a new cross-qube security impact. The menu test does show a local cleanup error. The memory test does not test the ceiling it prints. Several results described as new already have tracker records.

This is an independent review of the saved Gemini 4 Neon batch, not a rerun. I compared the ten complete log blocks in `../QUBES-HARNESS-BATCH6/RESULTS.md` with `work/test_NN_*.log` in that batch. All ten match. I skipped rows 6 and 7 as requested. A matching log confirms the quotation, not the interpretation or the provenance of every imported module.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0163-01 + Q43-D-0099-01 | confirmed-source | [bug:mid] | local cleanup | local cleanup | partial | pending menu work; feature write authority assumed | update exception: AUDIT-DLC-81-NEON F1 | Local directory removal only; no end-to-end dispatch or persistent startup failure. |
| Q43-D-0088-01 | needs-live-verification | [bug:mid] | event branch | event branch | partial | NetVM changed while paused; readiness false at resume | none found; netvm-change-tests is a control | No guest control of host readiness or surviving interface shown. |
| Q43-D-0088-03 | duplicate | [bug:low] | validator mismatch | validator mismatch | partial | feature writer; separate address refresh | ADV:02 (restore), XSW-02, k1-gemini:55-56 | Prior work includes the shared list, not only per-interface rules. |
| Q43-D-0088-04 | needs-live-verification | [bug:low] | address selection | address selection | partial | optional address mapping; provider refresh | list choice known under XSW-02; peer effect not found | String membership is not a packet result. |
| Q43-D-0054-01 | code-note | [bug:low] | scoped policy and XML | scoped policy and XML | partial | paranoid restore; matching management and destination tags | related XSW-01; no exact combined result found | Configuration permission is intentional. No restore or clipboard transfer ran. |
| Q43-D-0063-01 | refuted | [bug:low] | bad comparison | bad comparison | no | simulated balance timeout; no configured XenStore limit | 1006-withdraw and qmemman-balance-guards for underlying cases | The printed ceiling was not in force. Two unrelated fixtures supply the second line. |
| Q43-D-0093-03 | needs-live-verification | [bug:low] | single mount in fixture | overlap only in fixture | partial | overlapping copies to one directory on a shared mount | ADV:25, ADV:41/S6-01 in part | Only r43 overlap is distinct. Neither run left mounts behind. |
| Q44-G-0159-02 + Q44-G-0159-03 | code-note | [bug:low] | worker logic | identical worker | partial | hostname rules or rule changes; seeded state | H12 test C, ADV:07/#704, phase1/qubesdb §10 in part | DNS error is old. Remaining unit cases are not live flows. |
| Q44-G-0146-01 | needs-live-verification | [bug:low] | namespace only | identical script | partial | optional address mapping; test namespace settings | none found | The second case edits a copy. Neither measures guest defaults. |
| Q44-G-0150-03 + Q44-G-0156-01 | needs-live-verification | [bug:low] | arguments and local file | arguments only; logger absent | partial | GUI copy error or authorized concurrent file logging | historical QSB gap 03, EXP-U36/06, EXP-U63/06 in part | No rendered dialog. Four local writers share one supplied name. |

## Scope and grading

Each verdict covers one original row. For mixed rows it grades the remaining distinct claim, not a new count for each ID. `confirmed-source` applies only to the named local defect. `duplicate` means the mechanism was already recorded, even if an old summary disputed its significance. `refuted` rejects the stated inference, not every related bug. `code-note` means the remaining evidence describes implementation behavior without establishing a distinct defect. Tags grade the remaining maintenance concern, not the most serious hypothetical outcome or an existing ticket. A tag on a rejected proof is not a filing recommendation.

Paths below are relative to `../qubeswave/trees/{r44,r43}`; paired lines are r44 then r43. `admin` means `qubes-core-admin/qubes`, `agent` means `qubes-core-agent-linux`, and `desktop` means `qubes-desktop-linux-common`. These are local snapshots, not a claim about installed packages or current upstream.

| Repository | r44 | r43 |
|---|---|---|
| qubes-core-admin | f4313e562f | d092db8bd9 |
| qubes-desktop-linux-common | 992d022cd3 | 3667bff4ed |
| qubes-core-qrexec | b36b25193b | 205db68abd |
| qubes-core-agent-linux | 8966e19c77 | e1cf5585c0 |
| qubes-core-qubesdb | ec6e82998c | ec6e82998c |
| qubes-linux-utils | fc2391371f | 252cbdb345 |
| qubes-gui-daemon | cd07eadd03 | 89e98a401e |

I searched `../qubeswave/history.tsv` and the local `../qubeswave/ref/tracker/`, including advisories, proofs, docs, all seven `audit/phase1/*.md` files, verification notes, reproducers and work records. “None found” is limited to this corpus. Earlier notes establish prior coverage, not independent confirmation of their severity. No live Qubes, Xen, GUI or service run was performed. KSM state is not established by these logs.

Rows 1–5 share `_qubes_harness_util.py:44-113`. It builds a temporary application, replaces the VMM connection, disables kernel validation and uses a substitute database. Changing `offline_mode` does not restore libvirt. Cleanup calls `app.close()` and `loop.close()` but catches exceptions and removes the temporary store. `admin/vm/qubesvm.py:1318-1324 / 1199-1205` releases handles; it is not a VM shutdown or a restart test. None of these logs demonstrates persistence after reloading the store.

## Findings

### 1. Pending application menus

`desktop/qubesappmenusext/__init__.py:59-110,243-261 / 59-110,229-247` handles removal and update separately. Updates look up existing domains; removal accepts names of deleted domains by design. `desktop/qubesappmenus/__init__.py:841-855 / 813-827` and the lost scratch directories support a local cleanup error. `test_01_child.py:56-129` intercepts dispatch, replays text with local stand-ins, checks service lookup separately and calls the CLI directly with mocked identity and paths. The absolute case is supplied separately. Neither the name of the test caller nor the direct API call proves a policy grant to arbitrary targets. The update exception was already in `work/AUDIT-DLC-81-NEON/FINDINGS.md:34`. Startup handles exceptions and attempts to stop the VM (`qubesvm.py:1723-1738 / 1578-1598`); the test assigns that feature directly and calls only the handler. It proves neither repeat failure after reload nor execution in another VM. ADV:21 concerns icon creation, not this cleanup.

### 2. Deferred NetVM changes

`admin/vm/mix/net.py:397-405 / 401-409` skips work on that event if the VM isn't ready. `qubesvm.py:3095-3121 / 2549-2575` checks a host-side path for qrexec-enabled domains. `test_02_child.py:24-97` supplies readiness, power state and attachment methods, then fires an event directly. Flipping a mock back does not exercise recovery. The test never measures a real interface or traffic. Shutdown clears the marker, provider startup can revisit pending work, and preloaded disposables have a separate use path (`net.py:309-394 / 313-398`; `dispvm.py:846-858,1099-1125 / 671-683,897-923`). The tracker’s `netvm-change-tests` and `netvm-detach-failure` proofs cover successful resume, not this readiness case. The asserted permanent default isolation failure is unsupported.

### 3. Fake-address validation

`admin/features.py:59-95` emits domain feature events with `feature` and `value`. The handlers at `admin/vm/mix/net.py:686-722 / 690-726` use different names and arguments. The restore advisory 02 covers that mismatch. More importantly, `verification/adversarial-review/04-cross-software-interactions.md:78-79` and `second-pass/k1-gemini.md:55-56` already discuss halted domains, the shared list and the worker. The narrower advisory summary does not make this a new finding. `test_03_child.py:41-96` uses a named disposable without testing policy, explicitly refreshes a fake database and directly calls the worker. A feature write is not itself the refresh. Provider creation and NetVM changes have separate hooks (`net.py:630-644,743-755 / 634-648,747-759`). The namespace rule output and caught exception are not a restore, a daemon exit or a measured peer effect.

### 4. Visible and mapped addresses

`admin/vm/mix/net.py:176-178,259-265,523-561 / 180-182,263-269,527-565` distinguishes the address shown to a VM from the key used for its mapping. The list is explicitly for *possibly* connected domains. Membership follows the NetVM property, not running state. `agent/qubesagent/firewall.py:466-499` builds rules from that list. `test_04_child.py:50-69` forces provider state and calls both writers. Both protection and reachability labels come from substring tests on a ruleset dump, with no packets, routing or complete provider ruleset. XSW-02 already notes the list choice. The proposed effect of a valid mapping on other qubes remains unmeasured; this is not evidence of a QSB regression.

### 5. Restore feature permissions

`qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:18 / 15` deliberately permits configuration of newly created, tagged destinations by the tagged manager. It is not a general permission for backups or ordinary VMs. `admin/api/admin.py:1542-1561 / 1177-1193` checks input, asks permission, sets and saves. The r43 line 1176 is the decorator. `admin/ext/admin.py:30-35,81-93 / 30-35,62-74` accounts for the negative control. `test_05_child.py:17-78` assigns both tags itself, evaluates one policy file and makes separate direct calls. Rendering `templates/libvirt/xen.xml:191 / 189` under `qubes-core-admin` is not starting an HVM. Neither snapshot contains `qubes-core-admin-client` to check the archive importer or GUI configuration writer. No actual restored settings, clipboard movement or emulator behavior were observed. XSW-01 and `second-pass/k1-gemini.md:22` already discuss broad restore scope and extra emulator arguments.

### 8. Memory balancing

`test_08_child.py:49-65,76-106` initializes an empty `FakeXS`. The first refresh replaces the manually assigned maximum with `all_phys_mem` because neither XenStore limit exists (`admin/qmemman/systemstate.py:179-217 / 120-156`). The printed 1,000 MiB is a separate literal, not that refreshed maximum. The hotplug flag was also set by the fixture. The simulated timeout and recorded calls (`605-618,239-266 / 531-544,178-205`) do not measure Xen allocation or retention. Lines 108-155 print a free-memory estimate from `st2` beside a target from **another** system, `st3`, initialized with low free memory. That is not a causal trace. `proofs/QubesOS__qubes-core-admin__1006-withdraw/README.md:25-33` already records a temporary overshoot and later correction on main. The sibling `qmemman-balance-guards/README.md:9` covers shrinkage. Neither supports the new permanence claim.

### 9. File-copy mounts

The bind flags were already documented in `advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md:211`, including different live home-mount options. ADV:41/S6-01 covers the underlying directory on main. `agent/qubes-rpc/qfile-unpacker.c:229-280,298-329 / 203-242` differs in locking, mount reuse and parent cleanup. `test_09_inner.py:23-78` selects UID 0 and an explicitly shared tmpfs; `test_09_wrap.c:14-55` replaces unpacking entirely. Four held processes produced counts of 1, 3, 7, 15 on r43 and one throughout on r44. Both ended at zero. Three r43 nonzero exits lack captured diagnostics for the specific failure. Descriptor counts are not evidence of access. The fixture establishes neither an unbounded growth law nor exhaustion on a stock guest.

### 10. Firewall DNS metadata and connection tracking

The worker files are byte-identical. `agent/qubesagent/firewall.py:157-182,309-331,619-642` places metadata writes before connection cleanup. `reproducers/README.md:390-416` already describes both DNS size cases in H12 test C, and the original-address DNS issue. `audit/phase1/qubesdb.md:192-209` records why the exact boundary matters: `qubes-core-qubesdb/client/qdb-client.c:676` uses `>`, while `daemon/db-cmds.c:127` uses `>=`. The C helper prints constants, not the result of a database write. `test_10_inner.py:8-38,66-97` substitutes the exception and resolver. The tracker already covers port ranges and portless traffic (ADV:07, #11321, #704) and SCTP (`verification/verified-patches/core-python/adversarial-review-round1.md:25-26`). The translated-address case uses an inserted tuple, not actual translation. The repeated-host and SCTP cases call helpers only (`firewall.py:206-277,555-560`; fixture lines 99-151). A retained entry is not proof that a packet passed. Keep the residual distinctions as notes on the existing work.

### 11. NAT namespace replies

`agent/network/vif-qubes-nat.sh:5,66-95` is identical across snapshots. The fixture uses real namespace replies, including a negative control. But `test_11_inner.py:12-55` creates veth devices, supplies addresses, changes reverse-path filtering and reads one interface's ARP setting. “Stock” describes the script text only. The second case rewrites the empty switch in a temporary copy; it is not a shipped configuration test. `test_11_probe.py:10-32` checks three known addresses, not discovery of an unknown topology. The comment at line 67 describes an IP connection restriction, not a general anonymity guarantee. There is no measured stock guest result or demonstrated isolation break. I found no matching ARP report in the local records.

### 12. Copy dialogs and file logging

Both releases use `qubes-linux-utils/qrexec-lib/pack.c:55-105` and identical `agent/qubes-rpc/gui-fatal.c:16-52`. `test_12_gui_fatal_drv.c` supplies a synthetic reply and intercepts both launches. `test_12_gui_fatal_and_vm_log.py:36-50` forces fallback and parses only the Zenity argument with an XML parser. It never renders either dialog. Zenity is already in `audit/tcb/historical-qsb-gap-components.md:90-101`. For r44 only, `agent/qubes-rpc/vm-log.c:86-148,157-185,243-319` defaults to syslog and closes the selected file at EOF. File logging requires configuration and service authorization. The fixture stubs QubesDB and supplies one identity to four concurrent local processes. It counts text prefixes, not authenticated sender changes. EXP-U36 finding 6 covers interleaving, and `work/EXP-U63/finding-06/report.md:13` already records 128-byte writes. The particular prefix counts are one scheduling-dependent sample, not a portable write size or live attribution result. The r43 tree has no `vm-log.c`.
