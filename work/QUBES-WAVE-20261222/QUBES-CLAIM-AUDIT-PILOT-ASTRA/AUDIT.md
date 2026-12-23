# Batch 1: what the ten local tests establish

The ten rows are not ten new defects. Two repeat known behavior, and one mistakes a property update for a direct tag write. None of the supplied tests demonstrates a new loss of confidentiality, integrity, or isolation.

This is a local evidence review, not an exploitability assessment. I compared the supplied scripts and logs with the pinned source and checked the local history and tracker. I did not run the harnesses, test live systems, or validate new cross-qube attack paths. I excluded rows 4 and 7. Grouped IDs count once.

## Decision table

`r44_verified` and `r43_verified` describe source checks, not installed systems. The supplied runs exercise r44, not r43. `partial` means the test supports only the narrower observation below. `model` means the decisive behavior occurred in a test double. Tags grade only the evidence retained, not the hypothetical outcome. The tag on a refuted row is for bookkeeping, not a bug to file.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0094-01 | code-note | [bug:low] | matcher and hook | same logic | partial | noncanonical USB metadata and manual check | partial: qubes-app-linux-usb-proxy#66 | Case affects literal comparisons, not the tested wildcard. No device was attached. |
| Q44-G-0094-02 | duplicate | [bug:low] | serializer | same logic | partial | ambiguous serialized value | audit/phase1/core-admin.md L5 | The test merges dictionaries itself. It never builds either resulting object. |
| Q44-G-0103-01 | refuted | [bug:low] | property and tag handlers | handlers differ | partial | property change granted in a synthetic VM model | none | Updating a derived tag is not a forbidden direct tag write. No caller-visible disclosure measured. |
| Q44-G-0114-02 | needs-live-verification | [bug:mid] | allocator | same arithmetic | partial | low memory with donor and acceptor | none | The target list is wrong for the fixture. The test does not model dom0 or Xen feedback. |
| Q44-G-0097-01 | code-note | [bug:low] | cached matcher | cache absent | partial | distinct events between cache clears | none | Retained Python entries, not permanent growth or a daemon OOM. |
| Q44-G-0013-01 | code-note | [bug:low] | copied functions match | copied functions match | model | simulated cleanup failures | partial: audit/phase1/gui-daemon.md:134 | Both sanitizer reports identify the test double. Neither observes the installed daemon. |
| Q44-G-0010-05 | duplicate | [bug:low] | UTF-8 functions | identical functions | partial | UTF-8 enabled in the sanitizer | audit/phase1/gui-daemon.md:130; EXP-U50; EXP-U65 | Known conversion error. Byte preservation is not a display or logging effect. |
| Q44-G-0039-01+Q44-G-0040-01 | needs-live-verification | [bug:mid] | two library files | byte-identical | partial | synthetic transport and failing child | none | Exit status discrepancy only. No file was moved or deleted. |
| Q44-G-0076-01+Q44-G-0076-02+Q44-G-0076-03 | code-note | [bug:low] | helpers and loader | different helper; same loader | partial | fake USB state and temporary policy directory | partial: qubes-issues#11339; qubes-app-linux-usb-proxy#66 | Neither permanent access nor a system-wide outage was measured. Separate the known input bug. |
| Q44-G-0101-01+Q44-G-0027-01 | needs-live-verification | [bug:low] | import and client files | same files; feature check differs | partial | local argument parsing and a fake VM | none | A test listener and separate client and feature tests do not establish a deployed service outcome. |

## Evidence by original row

Paths below are relative to each named repository. `test_NN` refers to the matching sources, build logs where present, and recorded output in `QUBES-HARNESS-BATCH1/work/`. Source line pairs are r44 / r43. `none` means no exact match found in the local records, not proof that nobody has reported it.

### 1. Device matching

In `qubes-core-admin/qubes/device_protocol.py:748-786` on both pins, the constructor pads the string but preserves hex case and warns about excess length. `matches()` at 918-937 / 915-934 compares equal-length strings character by character. `test_01_device_interface_denied.py:30-55` supplies a mock interface list to `qubes/ext/admin.py:242-265 / 209-232`. The test labels a normal return as an attachment. Its log at 18-19 shows the uppercase example still matched the USB wildcard. The retraction of `qubes-issues#11323` describes an accidental manual-attachment safeguard, not a general security boundary. The representation mismatch is worth recording, but the USB input cases overlap #66.

### 2. Device serialization

The tracker already records the failed round trip and the serial-field example in `audit/phase1/core-admin.md:118-125` (L5, not line 5). In both pins `device_protocol.py:79` is the decorator. The unpacker starts at 80, takes bytes and returns two dictionaries. `test_02_unpack_properties.py:17-21,33-36` merges them itself. `DeviceInfo` does merge them at 1216 / 1197, then parses and constructs the object. `DeviceAssignment` instead stores a separate options dictionary at 1545 / 1535. Neither full deserializer ran. The extra field examples extend an existing parser note, not the evidence for a physical device changing an assignment.

### 3. Properties and derived tags

The inference from direct tag rejection to a bypass is false. `qubes/ext/admin.py:109-123 / 76-90` handles explicit tag edits. `qubes/api/admin.py:370-380,443-450 / 309-319,364-371` invokes property permission events. The GUI handler deliberately synchronizes the tag with the property. At `qubes/ext/gui.py:115-130 / 133-143`, r44 preserves an already correct tag; r43 removes and re-adds it. Audio and relay setters match at `ext/audio.py:121-141` and `ext/relay.py:50-65`. The r43 admin extension lacks the property callback registered by `test_03_vmproperty_protected_tags.py:85-86`, so the fixture is not portable as written. It declares its own properties, picks handlers, calls private methods and prints local exceptions. It demonstrates neither unauthorized control nor information delivered to a restricted caller. `qubes-core-admin#1010` concerns tag creation and #1014 concerns cloning, not this operation.

### 5. Memory balance

`qubes/qmemman/algo.py:181-216 / 179-214` subtracts a positive donor amount at 204 / 202 despite the stated goal of distributing memory left over. The cutoff includes exactly 10 MiB. In the first fixture, 150 minus 480 is negative, so only a donor target is returned. The second produces a reduced acceptor target. These are real target calculations, not allocations. `test_05_qmemman_algo_sign.py:34-49` gives both objects the ID `"test"` and sets the supposed dom0's used memory above its actual allocation. The dictionary key `"0"` does not activate the dom0 boost in `algo.py:54-60`. Lines 63-85 freeze memory readings, replace the significance test and record requests instead of applying them. Five iterations cannot establish indefinite starvation. Advisory 06 concerns other memory failures; `qubes-core-admin#1006` concerns surplus balancing.

### 6. Event cache

`qubes/events.py:178-187,226-235` caches matches by handlers and event string in r44. In r43, lines 139-175 build the list directly. `test_06_events_cache_oom.py` fires events on a mock emitter, not feature transactions. The log records 80,000 entries and 49.54 MiB summed over positive allocation differences, not net memory, process RSS or the size of the cache alone. Deleting the Python variable and collecting garbage does not call `Emitter.close()` at 111-115, which explicitly clears the cache. The lifetime claim is unsupported. `qubes-core-admin#1023` concerns a feature count, not this cache.

### 8. GUI cleanup

The copied `xside.c` functions in `test_08_vchan_uaf.c:71-100,103-106,109-121` match `qubes-gui-daemon/gui-daemon/xside.c:250,5175,5202 / 250,4886,4913`. The reported r43 range misses two functions. `gui-common/txrx-vchan.c` is byte-identical. The test supplies its own channel implementation, error callback environment, display close and `main`. Its `#line` directives also label test code as `xside.c`. Both ASan summaries name the test's line 18, with the free at line 20. The second run returns from test `main` after a missing executable; it does not run the daemon's next loop. The logs show a read in the model, not a second completed free or a crash in the shipped library. `audit/phase1/gui-daemon.md:134` already notes the failed-exec return.

### 9. UTF-8 conversion

`test_09_validate_utf8.c:5-86,90-107` matches `xside.c:3365-3446,3450-3467 / 3111-3192,3196-3213`. The r43 validator starts at 3111, not 3109. The four-byte branch for `0xF4` leaves the returned size at zero. Both endpoint examples become four underscores, as anticipated in `audit/phase1/gui-daemon.md:130`. The test forces UTF-8 on and only prints bytes. It shows no window, log consumer or terminal interpreting the retained characters. `docs/audits/exp-u50-2026-12-14.md:38` covers Xfce, i3 and AwesomeWM; `exp-u65-2026-12-15.md:34` covers Plasma. Both report that the genuine prefix stayed first in the views tested. The C1 observations are additional examples, not a second demonstrated defect.

### 10. Exit status

`qubes-core-qrexec/libqrexec/process_io.c` and `remote.c` match byte for byte across pins. `test_10_qrexec_exit_code.c:16-47,63-100` uses a substitute transport and a child that exits immediately. It calls the library function at `process_io.c:93`, not either client program. Most displayed process statuses are arithmetic projections. Only one case goes through a separate child and `waitpid()` at test lines 116-123. The negative cases also change connection state, and both produce early-close diagnostics in `test_10_run.log:13-14`. The log does not isolate a sentinel-specific effect. It records a status discrepancy, not a file transfer, a failed file agent or source deletion.

### 11. USB proxy

The three observations have different scopes. For `-01`, `test_11_usb_proxy_core3ext.py:33-54,76-110` simulates both services, edits the connection state itself and inspects a temporary directory while the task is still pending. It never checks persistence after completion or uses a second device. For `-02`, lines 113-139 load an isolated policy directory directly, not a running policy daemon. The r44 helper at `qubesusbproxy/core3ext.py:497` differs from the r43 policy writer at 490. There is no r43 policy run. For `-03`, the interface loader at 245-262 / 244-261 matches. `qubes-issues#11339` and `qubes-app-linux-usb-proxy#66` already cover malformed input. The tracker’s `proofs/QubesOS__qubes-app-linux-usb-proxy__66-commit-split/README.md` includes uppercase and wrong-length cases. The empty list is a narrower mismatch with the documented nonempty result at 224-234 / 223-233. The test itself reparses the joined string. Advisory 50 concerns helper return codes, not policy lifetime.

### 12. Import and client argument handling

For `12a`, the import script, `qubes/tools/qubesd_query.py` and `qubes-core-qrexec/daemon/qrexec-client.c` are byte-identical across pins. `test_12a_volume_import_opt.py:24-78` runs the real script through a shim with a temporary working directory, synthetic environment and test listener. The listener returns a denial. The script exits 1; the outer test exits 0. The assertion checks receipt, not a successful import or a production service effect. The size-bearing variant was not exercised. For `12b`, the client build uses `test_12b_stubs.c`. The control fails for a missing socket. `test_12b_core_features.py:5-19` separately stores strings in a fake VM dictionary. The feature handlers differ at `qubes/ext/core_features.py:35` on how they test for a template attribute. No real VM launched the client from the saved feature, and the log shows no successful service invocation.

## Local references

The source root is `<lanes>/qubeswave/trees/`. `history.tsv` and `ref/tracker/` are under `<lanes>/qubeswave/`. Tracker HEAD was `8ec8443`. History rows 252, 275, 287, 309, 398, 433, 591, 599 and 620 identify the retraction, desktop checks and related issues or PRs. A historical entry does not establish current upstream status.

| Repository | r44 | r43 |
|---|---|---|
| qubes-core-admin | f4313e5 | d092db8 |
| qubes-core-qrexec | b36b251 | 205db68 |
| qubes-gui-daemon | cd07ead | 89e98a4 |
| qubes-app-linux-usb-proxy | 7c09f19 | ae8b603 |
