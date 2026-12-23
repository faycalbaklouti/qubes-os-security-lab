# VAR-09 to VAR-18: evidence review, 23 December 2026

Three maintenance defects hold up in the supplied snapshots: a disposable property round trip, preload settings that disagree with their readers, and two pipe descriptors left open after a failed fork. The tracker already covers VAR-14. None of the recorded tests is a live Qubes reproduction.

This is a partial audit. For VAR-09, VAR-10, VAR-11, VAR-16 and VAR-18 I assessed the evidence, build records or intended behavior, not whether a new cross-qube vulnerability exists or which releases are vulnerable. `code-note` keeps these observations out of the confirmed count. It does not refute the underlying hypothesis. Tags on those rows are provisional maintenance priorities only.

`r44_verified` and `r43_verified` describe the evidence checked, not installed packages. In the TSV, `yes` applies only to the narrowed source defect or duplicate, `no` means absent, and `unknown` means the claimed effect was not established. `partial` means a fixture measured only part of the claim; `none` means no corresponding run was recorded. A dash in `duplicate_of` means no exact match identified, not proof of novelty.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| VAR-09 | code-note | [bug:low] | fixture only | fixture only | partial | Simulated transport | - | Child signal, not a measured client or daemon deadline |
| VAR-10 | code-note | [bug:low] | fixture only | fixture only | partial | Synthetic device prompt | - | Mock saw keys, not remote delivery or memory pressure |
| VAR-11 | code-note | [bug:low] | direct import | direct import | partial | Direct USB helper call | - | Same fixture as VAR-10, no integration or concurrency test |
| VAR-12 | confirmed-source | [bug:low] | yes | absent | partial | Explicit nonzero reboot count; disposable retained | - | Property reload error, not an observed daemon restart |
| VAR-13 | confirmed-source | [bug:low] | yes | yes | partial | Nonstandard dom0 preload settings | partial: phase1 L2 / Q44-G-0087-01 | ASCII only through API; threshold and maximum differ |
| VAR-14 | duplicate | [bug:low] | yes | yes | partial | Network feature changes | ADV:02 / XSW-02 | Existing report and patch cover the same handlers |
| VAR-15 | confirmed-source | [bug:low] | yes | yes | none | Session wait pipe succeeds, fork fails | - | Two leaked descriptors; delayed peer EOF does not follow |
| VAR-16 | code-note | [bug:low] | project only | project only | none | Windows build | - | Matching wrapper files do not establish library behavior |
| VAR-17 | needs-live-verification | [bug:low] | template only | template only | partial | HVM with nonstandard clock setting | - | Well-formed XML; libvirt result unknown |
| VAR-18 | code-note | [bug:low] | tests only | tests only | none | Existing named backup profile | - | Running a profile differs from reading a summary |

## Evidence and scope

The sweep's `work/` directory contains search data and `run_semantic.py`, not the reported verification scripts. References below are physical lines in `<lanes>/QUBES-VARIANT-SWEEP-2/out.jsonl` (tool inputs and outputs). I inspected the saved records, not a fresh run. The Python driver printed subprocess output and a shortened stderr without checking each exit status. The first run failed on two fixture errors (4127/4228). The revised run (4246/4347) supplied the results below, with stand-ins for libvirt, Xen, QubesDB and other dependencies.

Source paths are relative to `qubes-core-admin` unless noted. Paired line numbers are r44 then r43. I searched the local `history.tsv`, `ALL-LEADS.tsv`, the previous sweep and tracker text, including advisories, proofs, docs and all seven phase-one notes. I also checked relevant archived patch and review references. This was not a search of live upstream submissions or a review of binary evidence.

### VAR-09

The final C driver (4635/4703) called a handshake helper with pipe-backed substitutes. The program names are strings printed for two modes. It did not run either named program. The parent returned zero after observing a child killed by its own one-second alarm. An earlier run (4454/4522) printed the same alarm flag even with `wait_rc=-1`; the final run printed `wait_rc=0`. Neither measures the stated five-second deadline, indefinite blocking, or resource retention. The coverage entry in `work/EXP-U21/covered-clean.md:48,90-94` is not a timing result.

### VAR-10

`CHECK2_CORE_ADMIN` patched `call_socket_service` and supplied a dictionary of invented domains. The mock captured the keys and constructed its own 4 MiB reply in memory. The two `leaked_*` booleans are membership checks, not observations by a recipient. No visibility policy, real service, stalled reply, or memory measurement was involved. The result supports a statement about the arguments assembled by the helper, not a disclosure or an out-of-memory event.

### VAR-11

`CHECK2_USB_PROXY` imported the USB utility explicitly and called it with the same fixture as VAR-10. That bypassed selection by the extension, so identical output does not establish which implementation a given installation uses. The fixture ran the two calls sequentially. It did not run device discovery, concurrent prompts, or attachment. The similar output is not independent reproduction of the VAR-10 claims, nor proof that the two source files are one tracker issue.

### VAR-12

In r44, `qubes/vm/dispvm.py:66-83,296-317` checks the combination in only one setter. The default reboot count becomes zero with automatic cleanup. Only an explicitly stored nonzero count matters here. `qubes/__init__.py:708-761` serializes explicit properties and reloads them via setters. `qubes/app.py:1465-1487` loads stage 2 before stage 4. An automatic disposable removed on shutdown (`dispvm.py:860-869`) is no longer a retained record. Application close and domain shutdown are different operations.

`CHECK3` used a two-property `MiniDisp`, not a `DispVM`. Its `saved_props: []` was printed after moving the XML children to the new parent. The stage-4 exception is real for that in-memory round trip. The test did not invoke the API, save a file, or restart `qubesd`. The existing test at `qubes/tests/vm/dispvm.py:541-566` checks the other assignment order. This is distinct from cloning at `dispvm.py:437` (Q44-G-0132-03) and the reboot stop-handler problem in the #810 follow-up. r43 has `auto_cleanup` at 265 but no `allowed_reboots` property.

### VAR-13

`qubes/vm/adminvm.py:425-442,486-533` (r43:383-400,444-491) checks digit characters for the threshold and delegates maximum validation to the default disposable template. Without a default, both maximum hooks return. `CHECK4` registered only the pre-set callbacks on a dummy. It called `dispvm.get_preload_max` for the maximum, but used bare `int()` for the threshold and a fake supported template for the local check. The digit limit is interpreter-dependent. Both `admin.vm.feature.Set` implementations reject non-ASCII input (`qubes/api/admin.py:1542-1561` / `1177-1193`), so the superscript example does not show API acceptance.

`qubes/vm/mix/dvmtemplate.py:574,639` / `534,599` reads the threshold during a memory check, not in `can_preload()` or directly in `fill_preload_gap()`. A missing memory file skips that calculation. The auxiliary tool reads the global maximum before selecting templates (`linux/aux-tools/preload-dispvm:15-30`); configuring a default later is not necessary for that conversion. `audit/phase1/core-admin.md:88-97` and Q44-G-0087-01 already cover the long maximum. The threshold and missing-default validation are the narrower additions. No system-wide failure was observed.

### VAR-14

`history.tsv:144` points to `advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md:166`. It names both post-set handlers and both argument mismatches. `patches/qubes-core-admin.patch:854-885` covers deletion too. This is a duplicate, not merely a nearby pre-set validator.

`qubes/features.py:54-95` emits `domain-feature-*` with `feature` and, for sets, `value`. `qubes/vm/mix/net.py:713-733` / `717-737` listens under shorter names with `name` and `newvalue`. `CHECK1` inspected an instance dictionary; later class checks (4436 and 4522) found the registrations. Dispatch walks the class hierarchy. The dummy had no connected VMs, recorded only local IP resets, never deleted either feature and had no `admin.Events` subscriber. Other property changes can still emit resets (`net.py:660-684` / `664-688`).

### VAR-15

In `qubes-core-qrexec/agent/qrexec-agent.c:552-592` on both trees, the function is `wait_for_session_maybe`. After a successful pipe allocation, the failed-fork branch returns without closing either end. The caller continues at 631 / 629. This is distinct from Q44-G-0024-01's connection slot and Q44-G-0023-02's data worker. There was no failed-fork run.

The agent's tracking socket at 491 and the server's accepted socket are opposite endpoints. Duplicating the agent end does not keep the peer end open or prevent the agent from seeing peer EOF (`handle_terminated_fork_client` at 981 / 979). A worker inheriting a listener is also not proof of restart failure: `libqrexec/unix-server.c:32-60` unlinks the pathname before binding. The worker fork is at `agent/qrexec-agent-data.c:331` / `326`, not 331 in both versions. No delayed notification or failed restart was observed.

### VAR-16

The two Windows `src/io.c` files are byte-identical. The matching `windows/vs2022/libvchan/libvchan.vcxproj:20,83,105` compiles the wrapper and links external libraries, including `libxenvchan.lib`. The dependency tree described in `windows/README.md` is not part of either supplied Windows build environment. The sweep supplied no Windows build, linked-library version, client observation or disconnect trace. A similarity score and Linux results are not Windows behavior.

### VAR-17

Both `templates/libvirt/xen.xml:95-110` blocks inspect a stripped value but render the original lowercased string. `CHECK5` rendered only that block with a fake HVM and a lookup that always returned the test value. I parsed all six recorded fragments with `xml.etree.ElementTree.fromstring`; all six are well-formed XML. This says nothing about libvirt's interpretation of the numeric attribute. No domain definition, startup result or restore was recorded. The Unicode case also bypassed the ASCII API check described under VAR-13. Keep the startup claim unverified.

### VAR-18

The sweep did not run a backup. The existing `qubes/tests/api_admin.py` tests distinguish a returned summary (`4098-4129` / `3669-3700`) from executing a named profile (`4370-4401` / `3908-3939`). The latter mocks `Backup`, expects the profile's selection and destination, and expects no result. Tracker `work/ENTRY-ADMINAPI-20261217/INVENTORY.md:137-139` also treats the operations separately. The report supplies no contract that list visibility must rewrite an existing profile, and no evidence that the caller obtained archive contents. The related summary report Q43-D-0041-02 is not evidence for execution.
