# Batch 2: what the local evidence establishes

Two entries show distinct source-level correctness problems: an incomplete configuration save and inconsistent filtering in a backup summary. Four repeat known mechanisms. Three need evidence from a real installation, and two are code notes. None of these logs establishes a new security boundary violation.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0134-01 | code-note | [bug:low] | yes | yes | partial | Manual attach with a configured denied list | Related: RETRACTED-19, USB proxy #66 | A hook returning normally is not a completed attach or a security decision. |
| Q44-G-0131-04 | confirmed-source | [bug:mid] | yes | no | yes | Deferred change applied during load before another VM's storage initializes | None found | Incomplete on-disk XML, not universal or proven permanent loss. |
| Q44-G-0129-02 | duplicate | [bug:low] | yes | yes | partial | Dotted GUI or audio provider name, subsequent save and reload | ADV:11; phase1/core-admin.md M2 | The test directly sets a GUI property. No restore ran. |
| Q44-G-0092-02 + Q44-G-0105-01 | confirmed-source | [bug:low] | yes | yes | partial | Profile selection differs from the supplied visibility list | None found; ADV:89 is related | Inconsistent summary, not a demonstrated remote disclosure. Policy groups differ. |
| Q44-G-0099-01 | code-note | [bug:low] | yes | yes | yes | Highly fragmented data processed by the Python tar writer | None found; core-admin #1007 differs | Only local heap growth and method calls measured. |
| Q44-G-0116-01 + Q44-G-0116-02 | needs-live-verification | [bug:low] | yes | yes | partial | Authorized online volume resize of a running qube | None found | Test decoder, local children and a Boolean stand in for the client, service and save. |
| Q44-G-0150-02 | duplicate | [bug:low] | yes | no | partial | Local privileged unpacker cleanup with an existing mount | ADV:41 S6-01 | Known unmount; no race or privilege gain shown. |
| Q44-G-0152-01 | needs-live-verification | [bug:low] | yes | yes | partial | Image conversion with the target's installed tools and an authorized request | Cleanup only: ADV:12; phase1/core-agent.md F10 | Host converter output is not arbitrary content or execution. |
| Q44-G-0151-02 | duplicate | [bug:low] | yes | yes | partial | URL or filename handled by the viewer wait helper | qubes-issues#11269 per EXP-U12 | Local wait result, not a browser, editor or disposable lifetime test. |
| Q44-G-0055-02 + Q44-G-0053-01 | duplicate | [bug:mid] | yes | yes | partial | Output backpressure or a short local watch read | phase1/qubesdb.md §§4, 6 | Both recorded before. Synthetic queue conditions and a test-child abort, not a daemon outage. |
| Q44-G-0020-04 | needs-live-verification | [bug:low] | yes | yes | partial | Prior mic grant and an administrator changing the AudioVM | Related: ADV:23 H03-04 | Stale simulated state is not recorded audio or a normal restart. |

## Reading the evidence

Each row retains the grouping in `QUBES-HARNESS-BATCH2/RESULTS.md`. The two exclusions are `Q44-G-0131-01` and `Q44-G-0012-03`. A duplicate verdict applies to the demonstrated mechanism, not to every proposed consequence. A code note records behavior without enough evidence of a user-visible defect. Tags grade only the supported observation. No tag endorses the batch's broader impact claim.

`yes` in a release column means the cited behavior exists in that source snapshot, not that an installed package or a security impact was tested. `no` excludes only the specific mechanism. The TSV uses the same convention. Harness `yes` means valid for the narrow observation, `partial` means material parts of the claimed result were substituted or skipped. All harnesses target r44. I reviewed the saved files and logs without executing them.

Sources are relative to `<lanes>/qubeswave/trees/{r44,r43}`. Paired line numbers below are r44 then r43. `CA` means `qubes-core-admin/qubes`, `RPC` means `qubes-core-agent-linux/qubes-rpc`, and `policy` means `qubes-core-admin/qubes-rpc-policy`. The checked revisions are:

| Repository | r44 | r43 |
|---|---|---|
| qubes-core-admin | f4313e5 | d092db8 |
| qubes-core-agent-linux | 8966e19 | e1cf558 |
| qubes-core-qubesdb | ec6e829 | ec6e829 |
| qubes-gui-daemon | cd07ead | 89e98a4 |
| qubes-app-linux-usb-proxy | 7c09f19 | ae8b603 |

Harness numbers refer to `QUBES-HARNESS-BATCH2/work/harness_<number>*` and the matching logs. `r44_env.py:9-58,61-140` supplies package registrations and an in-memory QubesDB with no real watches or connection teardown. Offline XML runs 03, 04, 05 and 12a warn about a missing `default_template`. They are not complete installations. Missing `Qubes.close()` skips teardown, not a guaranteed save (`CA/app.py:1576-1614` on r44).

I compared `history.tsv` with `ref/tracker/`, including `advisories/`, `proofs/`, `docs/`, all seven `audit/phase1/*.md` files and relevant `work/` notes. “None found” means no exact match in that material. References to upstream items describe the local archive, not current issue or merge status.

## Findings

### 01 · Q44-G-0134-01

The manual-attach check is an accident guard, not a guarantee against a dishonest device provider. See `advisories/retracted/RETRACTED-19…:12-19` and history #11323. The list defaults to empty. The setter, loader, matcher and manual hook are real (`CA/vm/qubesvm.py:147/138,1058/946`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245/244`, `CA/device_protocol.py:918/915`, `CA/ext/admin.py:242/209`). Harness 01:17-34,60-92 supplies a fake backend, database and destination, then labels a normal hook return “ALLOWED”. It neither observes hardware metadata nor performs attachment. Setter results are printed, not asserted. The proof for #11339/#66 covers listing and startup, not this guard. No patched comparison ran here.

### 03 · Q44-G-0131-04

An r44 save can serialize empty volumes for a VM whose storage has not initialized. `CA/app.py:775-777,1497-1499,1523-1526,1548-1574` dispatches load events one VM at a time but saves all VMs. `CA/vm/appvm.py:79-108,180-183` saves a deferred change for a halted VM. Offline mode reports halted (`vm/qubesvm.py:3026-3028`). The initially empty map (`vm/__init__.py:472`) supplies the XML (`vm/qubesvm.py:1331-1355`). Name order matters, but storage can initialize recursively (`storage/__init__.py:560-615`), so “every later VM” is too broad.

Harness 03:147-185 shows the file-pool XML and a second offline load before another save. It prints size and revision changes but does not assert them. The separate wrapper test uses a fake implementation and says nothing about this save. A normal signal shutdown saves again (`tools/qubesd.py:24-30,87-95`); backup copies the store and saves its own offline copy (`backup.py:841-865`). Neither a damaged archive nor loss of encryption on a running volume was observed. On r43 `vm/appvm.py:114-117` only checks the template. Both releases have a separate conditional preload cleanup save (`vm/mix/dvmtemplate.py:65-122`), not exercised here.

### 04 · Q44-G-0129-02

`audit/phase1/core-admin.md:22-33` and ADV:11 already describe the same failed assignment, later save and reload error. Names allow internal dots, tags do not (`CA/vm/__init__.py:79` both, `213/182`). GUI and audio extensions derive tags from names (`ext/gui.py:129-130/142-143,170-176/61-65`; `ext/audio.py:65-66,87-98` both). Harness 04:102-129 sets `guivm` directly on an existing VM, saves explicitly and catches any reload `ValueError`. The log shows the expected error, not an audio test or a daemon restart. Paranoid restore is optional. Its property rule is restricted to tagged restore targets (`policy/85-admin-backup-restore.policy:20/17`), not arbitrary existing VMs. No restore or delegated creation was tested.

### 05 · Q44-G-0092-02 + Q44-G-0105-01

The formatter uses the supplied visibility list only for the final list of unselected qubes. Rows and total come from the full profile (`CA/backup.py:481-574/488-581`). The API passes the filter result (`api/admin.py:2580-2588/2033-2050`; `ext/admin.py:129-146/96-133`). Harness 05:131-170 uses real profile parsing and file sizes but replaces the filter and running state. It proves inconsistent output for those inputs, not that a limited caller received it. The service is global read-only on r44 and local read-only on r43 (`api/admin.py:2572-2579/2031`; `policy/generate-admin-policy:46-66`). A group name alone is not an access grant. ADV:89 does not describe this summary. `docs/audits/dom0-core-and-xen-notes-2026-12-13.md:73` overstates the extent of filtering.

### 06 · Q44-G-0099-01

The map and its formatted representation grow with the number of data runs. Both snapshots have identical `CA/tarwriter.py:58-81,84-148,179-200`. `CA/backup.py:724-746/731-753` selects this writer for block devices or renamed inputs, not every backup. Harness 06:48-84,91-118 uses regular files, calls the component functions directly and discards output. The 16 and 64 MiB cases measured 3.17 and 12.64 MiB of traced Python peak allocation through header creation. Seek counts are method calls, not physical I/O. The larger numbers are projections, not RSS, a guest filesystem layout, memory exhaustion or a failed backup. History #1007 concerns zero-buffer scan time, not map storage.

### 07 · Q44-G-0116-01 + Q44-G-0116-02

`CA/storage/__init__.py:708-723/703-718` includes decoded service errors and ignores the successful return. `vm/qubesvm.py:2327-2356/1912-1941` collects both streams. Harness 07:27-94 supplies the error, replaces transport writing and invokes a home-grown decoder. `api/__init__.py:579-588/461-470` really serializes the exception, but the reported `TypeError` is from the fixture, not a tested `qubesadmin` client. No terminal or GUI was observed.

Lines 97-158 use local Python processes and a dummy volume. The log records a 16.03 MiB traced peak for 8 MiB of output and one second of waiting. The fixture samples its Boolean before killing the child and cancelling the task. The actual API saves in `finally` when the await unwinds (`api/admin.py:667-679/512-519`). No real save was called or shown to be lost. Neither a permanent hang nor an out-of-memory event was measured.

### 08 · Q44-G-0150-02

ADV:41:34-36,134 already records the unmount behavior as S6-01. The r44 cleanup checks mount state after the child exits (`RPC/qfile-unpacker.c:242-249,307-329`). r43 instead mounts and detaches the current directory (`:206,234-242`). Harness 08:12-27,35-69 invokes locally built binaries in a privileged mount namespace. A UID argument is not an unprivileged launch of the installed setuid package. `harness_08_stubs.c:22-30` replaces unpacking with success. The pass condition checks only two mount counts. The third trace uses the plain binary and shows no competing operation, changed target or privilege gain. Do not count a new escalation.

### 09 · Q44-G-0152-01

Both snapshots have the same `RPC/qubes.GetImageRGBA:3-25,49-57`. Reading a readable image path is an explicit mode. A failed conversion can skip cleanup, already covered by ADV:12:60 and `audit/phase1/core-agent.md:171`. Harness 09 runs the real script with host tools. The two failed conversions left image and pixel-description output, not arbitrary chosen text. The text read failed, the option was rejected, and the image check counts bytes rather than comparing pixels. The script does not isolate which converter stage wrote each file.

The count of four *new* files in the last case is unreliable. Lines 74-98 compare newline-separated listings as space-delimited strings, recount earlier files and risk deleting unrelated files. The log shows one 65,536-byte file, not a full filesystem. A local environment variable is not a peer identity. `policy/90-default.policy:41-42` distinguishes disposable targets from ordinary targets requiring a prompt. The host log proves neither a stock-template result nor a peer accessing another qube's data.

### 10 · Q44-G-0151-02

`work/EXP-U12/covered-clean.md:21` and `work/IF1/triage.md:16` identify qubes-issues#11269 for the same wait-pattern problem. The desktop-entry work in #715 is unrelated. Both releases pass one URL argument and return the opener's status, not the wait utility's status (`RPC/qubes.OpenURL:3-15`, `RPC/qubes-open:8-26`). Harness 10:9-24,28-66 stubs the opener to exit successfully and starts unrelated Python sleepers. The timing control shows a local wait difference. “Viewer alive” is a fixed label without a liveness assertion, and the filename test calls the helper directly. No browser handoff, remote observation or disposable shutdown ran. The policy distinguishes disposable and ordinary targets (`policy/90-default.policy:52-53`).

### 11 · Q44-G-0055-02 + Q44-G-0053-01

Both are duplicates of `audit/phase1/qubesdb.md:67-90,112-138`, including the watch-specific short read. #88 concerns stored entries. The shared `qubes-core-qubesdb` revision has the same queue and client code (`daemon/buffer.c:61-80`, `daemon/db-cmds.c:162-231`, `client/qdb-client.c:780-812`). Harness 11a replaces vchan, forces allocation failure and supplies artificial buffer metadata for the sanitizer case. Its copy counter adds the post-append length, not the bytes actually copied. The log contains a real diagnostic, but the pass test accepts any abnormal child exit. The build also emitted signedness warnings.

Harness 11b includes the client source and uses a real local socket pair. The sender, handle and delivery schedule are synthetic. An assertion fired in a forked test child, not in `qubesd`. No guest transport, installed build settings, daemon memory exhaustion, restart sequence or service limit was tested. Keep the local observations with the prior entries.

### 12a · Q44-G-0020-04

The listing consults the audio provider's flag. Shutdown schedules a notification, distinct from explicit pre-detach. Ordinary QubesDB creation clears previous entries when the configured AudioVM is running (`qubes-gui-daemon/qubesguidaemon/mic.py:103/94,163/154,206/197,286/236,337/287`). `CA/ext/audio.py:95-98` handles a property reset for audio routing. That is not a mic detach. Harness 12a:84-143 overrides power state, calls handlers directly and runs its second case on the first case's state. It checks a simulated key and listing, not a complete startup or audio samples. A prior grant and an explicit AudioVM change are not an unchanged default restart. ADV:23:80-103 concerns trust in a separate audio qube, not this lifecycle observation.
