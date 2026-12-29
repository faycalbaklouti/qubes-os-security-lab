# Qubes Windows Tools: one logging bug and three xenvbd bugs, with defensive patches

Qubes Windows Tools 4.2.2 and 4.3.0 ship four bugs that a malicious qube can use against a Windows qube. One is a format string in the log code of `windows-utils.dll`. Three are in `xenvbd.sys`, the Xen block frontend. It frees pages that a hostile backend still has mapped. It shares whole pages with the backend. It hands the backend the address of a kernel pool object. I wrote one patch for the log bug and three for `xenvbd.sys`, plus test harnesses that run the real source functions under AddressSanitizer and UBSan. Nothing is sent upstream yet, because upstream submissions are paused. The drafts are in this folder.

No Windows qube was built or run for this work. The harnesses show what the changed code does against a model of Windows and XenBus. They do not show that the Windows drivers build or boot.

| Item | Component | Tag | What breaks | Patch |
|---|---|---|---|---|
| Log format string | `windows-utils.dll` | `sec:low` | A `%` in a file name that `file-receiver.exe` rejects prints stack memory back to the sending qube | [log: pass format string to fwprintf](0001-log-pass-format-string-to-fwprintf.patch) |
| Ignored revoke | `xenvbd.sys` | `sec:mid` | A failed revoke of a grant is ignored, so the driver frees or reuses pages that the backend still maps | [Don't release granted pages if a revoke fails](xenvbd-0001-granter-check-revoke-status.patch) |
| Shared pages | `xenvbd.sys` | `sec:mid` | A short segment shares its page with the backend, and bounce pages are never cleared | [Don't share pages with the backend that hold other data](xenvbd-0002-bounce-zero-and-subpage.patch) |
| Request id | `xenvbd.sys` | `sec:mid` | The `id` of every ring request holds the address of a kernel pool object | [Put a slot number in the request id, not a pointer](xenvbd-0003-ring-slot-request-id.patch) |

The three `xenvbd` patches carry one tag, because they go out as one series. The verifier rated the shared pages item `sec:high`, because a 512 byte read grants a writable page that can hold neighbouring kernel memory. The held tag stays `sec:mid` until the priority judge rules on it.

## Who is the attacker

For the log format string the attacker is a malicious qube that sends files to a Windows qube, or a malicious qube that a Windows qube sends files to. It controls the file names. The log text leaves the Windows qube over the qrexec stderr channel. The Windows C runtime that the tools link has `%n` turned off, so the result is a read of stack memory and possibly a crash. It is not a write.

For the two block frontend bugs the attacker is a compromised qube that provides a block device to a Windows qube, such as `sys-usb`. The user attaches the device with `qvm-block`. The attacker controls the Xen block backend, so it controls what it maps and when it releases a grant. Upstream does not list the Windows PV frontends as security supported against a hostile backend. Qubes OS attaches block devices from other qubes to Windows qubes, so the backend is not trusted there.

## Shipped binaries

I checked both packages with `objdump` and not by running them.

| What | 4.2.2 | 4.3.0 |
|---|---|---|
| `windows-utils.dll` | SHA-256 `e43b7e4d40949c5303503284f07cb2039fc22bf7d7a2d5a06dd1f104e9f5217c` | the same file |
| `fwprintf` without `L"%s"` | calls at `0x180003fca` and `0x180003fe4` | the same addresses |
| `xenvbd.sys` size | 105,992 bytes | 105,592 bytes |
| `GranterPut()` copies that discard the status | 5 | 5 |
| `ASSERT` strings in `xenvbd.sys` | 0 | 0 |
| Request `id` store from a pool pointer | yes | yes |

Both `xenvbd.sys` files are version 9.1.0.0 Release builds. The compiler inlines `GranterPut()` at all five places, and each one ignores the result of the revoke call. The disassembly is kept in the audit tracker and is not copied here.

## Harness results

The harnesses cut the real functions out of the source, once at the base commit and once with the patch, and compile them with `gcc -Wall -Wextra -Werror` and `-fsanitize=address,undefined`. A small shim replaces Windows, XenBus and the rest of the driver. A failing `ASSERT()` counts as a failure, as in a Checked build. The grant table model can "pin" an entry, as a backend that keeps a page mapped does, and then the revoke fails. Guest memory is one memfd, so the pages that an MDL maps are the real guest pages, mapped back to back at the MDL's byte offset. A page that the driver frees becomes inaccessible.

Log format string, `src/log.c` at `4bc6bebc827e` against the patch ([log](test_log_fwprintf.log)):

| Case | Before | After |
|---|---|---|
| `%x` in a message, echoed to stderr | reads arguments that were never passed, `FAIL` | text printed unchanged, `PASS` |
| the same message with the raw log call | `FAIL` | `PASS` |
| empty message | UBSan: `index 18446744073709551615 out of bounds for type 'char [65536]'` | newline added, `PASS` |
| plain message | `PASS` | `PASS` |

The patched `src/log.c` also compiles with MinGW-w64 for x86_64 with the same 14 warnings as the base file. `-Werror` does not work for either, because the base file already fails it on MSVC-only constructs.

Ignored revoke, shared pages and request id, `xenvbd` at `db1af4dede92` against the three patches ([log](test_xenvbd_fixes.log)):

| Case | Before | After |
|---|---|---|
| bounce segment with a pinned grant is released | page goes back into the bounce cache, `FAIL` | the bounce object gets a new page and goes back, the pinned page is never reused, `PASS` |
| the same with no memory for a new page | page goes back into the bounce cache, `FAIL` | the bounce object is leaked with the page, `PASS` |
| indirect page with a pinned grant is released | page goes back into its cache, `FAIL` | the indirect gets a new page and goes back, `PASS` |
| ring teardown with a pinned grant | the backend writes to a freed page and the process faults | page is not freed, `PASS` |
| granter disconnect and destroy after a pinned grant | `ASSERT(NT_SUCCESS(status))` fires, `FAIL` | no assertion fires and no grant counts as in use, `PASS` |
| bounce page returned to the cache | old data stays in the page, `FAIL` | page is all zero, `PASS` |
| 512 byte read from a shared page, backend overwrites the granted page | the shared page is granted and its neighbours change, `FAIL` | a bounce page is granted and the neighbours stay, `PASS` |
| request `id` | equals the request address, `FAIL` | slot number below the table size, freed when the response is taken, `PASS` |
| full page segment, normal ring teardown, normal granter teardown, id reuse after an out of order completion | `PASS` | `PASS` |

Reads and writes through `BlkifRingPrepareSegment()` and `__BlkifRingCompleteResponse()` check every byte of the guest pages. Each page starts filled with a canary byte. A read must put the data at the right offsets and leave the canary everywhere else. A write must hand the backend exactly the data of the request, with nothing else in the bounce page.

| Scatter/gather list | Before | After |
|---|---|---|
| two 512 byte entries at page offsets 512 and 1024 | the shared pages are granted, `FAIL` | one bounce segment per entry, `PASS` |
| 512 bytes ending a page, then 512 bytes at the start of the next page | the shared pages are granted, `FAIL` | one segment, two pages in one MDL, `PASS` |
| 512 bytes ending a page, then 512 bytes at offset 512 of the next page | the shared pages are granted, `FAIL` | two segments, `PASS` |
| four 1024 byte entries at offsets 0, 1024, 2048 and 3072 | the shared pages are granted, `FAIL` | four segments, `PASS` |
| 3584 bytes from offset 512 to the end of a page, then 7168 bytes from offset 1024 of the next page, over two pages | the shared pages are granted, `FAIL` | three segments, no assertion, `PASS` |
| two full pages | direct grants, `PASS` | direct grants, `PASS` |

Each row is run as a read and as a write. The log also runs an earlier draft of patch 2 that joined two scatter/gather entries whatever their offsets. The cases for the first, third, fourth and fifth row fail on it. A read wrote the data of both entries into the first page, a write sent the wrong bytes to the backend, and the four entry list and the fifth row stopped on an assertion. That shows the cases check what they claim.

The last row of each table is the regression check. A segment that fills its page is still granted directly. A ring page without a pinned grant is revoked and freed once. Ids of requests in flight stay unique.

## What is not done

- No driver was built with the WDK and none ran on a Windows qube. The patches are compiled only inside the harness, with gcc.
- The grant table model treats a failed `RevokeForeignAccess` as "the backend still maps the page". I did not check this against XenBus on a live system.
- A page that Windows owns, such as the data buffer of a request, cannot be kept from Windows when the revoke fails. The patch leaks the driver's own pages and logs the failure.
- When a revoke fails, the `xenbus` grant cache still holds the entry of the leaked page when the granter destroys it. A Checked `xenbus.sys` asserts on that and a Release one leaks the slab. The `xenvbd` side stays consistent: no grant counts as in use and its own caches get all their objects back. The exception is an allocation failure while replacing the page, where the bounce or indirect object is leaked too.
- A segment shorter than a page now costs a copy. I did not measure how often that happens.
- A second model reviewed the first version of the patches and the harnesses, and then the revised three patch series. Its second review found one defect in patch 2: an assertion failure in `AdapterGetNextSGEntry()` when the next entry starts at a larger page offset and runs over two pages. This version fixes it and adds that case to the harness. The reviewer has not seen this last change.
- Upstream filings are held while submissions are paused. The drafts are the [issue](held-qubes-windows-utils-issue.md), the [pull request](held-qubes-windows-utils-pr.md) and the [mail](held-xen-winpv-mail.txt). The issue number and the proof links get added when they go out.

## Files

| File | What |
|---|---|
| [`trees.json`](trees.json) | Base commit, patch commit and tree of each patch |
| [`test_log_fwprintf.c`](test_log_fwprintf.c), [`run_log_test.sh`](run_log_test.sh) | Harness and runner for the log format string |
| [`test_xenvbd_fixes.c`](test_xenvbd_fixes.c), [`run_xenvbd_test.sh`](run_xenvbd_test.sh) | Harness and runner for the three `xenvbd.sys` bugs |
| [`test_xenvbd_fixes.log`](test_xenvbd_fixes.log), [`test_log_fwprintf.log`](test_log_fwprintf.log) | Output of the runners, before and after |
| [`extract_c.py`](extract_c.py) | Cuts functions and structs out of the source for both harnesses |
| [`style-check-r3.log`](style-check-r3.log) | Result of the style check on the drafts and the commit messages |

To rerun them, clone the repositories at the base commits, apply the patches, and run `run_log_test.sh <worktree> 4bc6bebc827e` and `run_xenvbd_test.sh <worktree> db1af4dede92`. Each runner prints the before and after result and exits 0 when the before run fails and the after run passes where it should.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery and verification of the four items | `ai-gateway/gemini/gemini-4-neon` |
| Patches, harnesses, drafts and this page | `ai-gateway-anthropic/claude-sonnet-5-5` |
| Review of the code, harnesses and drafts, first version and revised series | `ai-gateway/gemini/gemini-4-carbon` |

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote the patches and the text, and Gemini 4 Carbon reviewed them, but nobody checked them by hand.
