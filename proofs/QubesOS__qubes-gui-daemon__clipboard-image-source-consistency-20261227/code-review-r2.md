# Independent Cross-Family Security and Code Review (Round 2)

| Item | Value |
|---|---|
| Verdict | `SHIP` |
| Repository | `QubesOS/qubes-gui-daemon` |
| Base commit | `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` |
| Commit | `12360aac38f2b145339c1041aaae11035ddaa366` |
| Commit subject | `xside: check clipboard image source against metadata` |
| Exact `HEAD^{tree}` | `1f609b04e294cbfec59df004d348f41bd30d7b0f` |
| Author | Claude Sonnet 5.6 (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` trailer) |
| Reviewer | Gemini 4 Neon (independent cross-family, read-only) |
| Date | 2026-12-27 |

## Summary

Both blocking points from round 1 are fixed and verified on exact tree `1f609b04e294cbfec59df004d348f41bd30d7b0f`. The single commit reads `.source` once under the paste lock, compares its full length and bytes against `metadata.vmname`, and passes the same source to the policy check. It is ready to ship as-is.

## Tree hash and patch replay

1. `git status --porcelain=v1` is clean on branch `fix/clipboard-image-source-consistency`.
2. `git rev-parse HEAD` returns `12360aac38f2b145339c1041aaae11035ddaa366`.
3. `git rev-parse HEAD^{tree}` returns `1f609b04e294cbfec59df004d348f41bd30d7b0f`.
4. `git diff --numstat 04fa479dd3b6aa5e76117cc73a5cbdb287743fc6..HEAD` gives `33 13 gui-daemon/xside.c`, one file changed.
5. `git am` of the single patch onto base `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` in an isolated clone exited 0 and produced one commit with the same tree, a byte-identical diff, the same author and no `Co-authored-by` trailer.

## Round-1 blockers

### Finding 1: overlong `.source` matched the metadata owner

Fixed. `clipboard_holds_image()` (`gui-daemon/xside.c:1117-1139`) no longer uses a 32-byte buffer or `fgets()`. `read_clipboard_source_vm()` (`gui-daemon/xside.c:1741-1758`) reads up to `size - 1` (254) bytes and NUL-terminates the result. `clipboard_holds_image()` rejects a mismatch with:

```c
if (source_vm_len != strlen(metadata.vmname) ||
    memcmp(source_vm, metadata.vmname, source_vm_len) != 0)
```

`metadata.vmname` holds at most 31 characters, so any longer source fails the length check before `memcmp()` runs. Verified under ASan, LSan and UBSan at `-O0` and `-O2`:

| Case | Source bytes | Result |
|---|---|---|
| `T6_exact_31char` | 31 | `holds_img=1`, 4x4 |
| `T7_overlong_31_plus_nl` | 32 | `holds_img=0` |
| `T8_overlong_31_plus_bbbb` | 35 | `holds_img=0` |
| `T14_overlong_300bytes` | 254 read from 300 | `holds_img=0` |
| `T12_embedded_nul_trail` | 6 | `holds_img=0` |
| `T13_embedded_nul_extra` | 11 | `holds_img=0` |

### Finding 2: `.source` was read twice under the same lock

Fixed. `is_special_keypress()` (`gui-daemon/xside.c:1878-1890`) calls `read_clipboard_source_vm()` once under `inter_appviewer_lock(g, 1)`. It releases the lock and returns when the length is 0 or less, and passes the same buffer to `clipboard_holds_image()` and `evaluate_clipboard_policy()`. `evaluate_clipboard_policy()` (`gui-daemon/xside.c:1760-1778`) no longer opens `.source`.

`read_clipboard_source_vm()` is the only `O_RDONLY` open of `.source` in the repository. A syscall trace of the full `is_special_keypress()` path against a local `policy.EvalSimple` socket showed one open in each of three runs:

| Run | `.source` opens | Policy query | Sent |
|---|---|---|---|
| Stale image, `dom0` text copy | 1 | `+text`, `dom0` to `untrusted` | 16 B text |
| Valid `vault` image | 1 | `+image`, `vault` to `trusted` | 4x4 image, 64 B |
| Empty `.source` | 1 | none | 0 B |

## Build and style checks

| Check | Result |
|---|---|
| `gcc -c` with Makefile flags at `-O2` | `RC 0`, 0 warnings |
| `gcc -c` with Makefile flags at `-O0` | `RC 0`, 0 warnings |
| `gcc -fsyntax-only` at `-O2` | `RC 0`, 0 warnings |
| Commit message format | 0 failures, 0 warnings (52-character subject) |
| Diff size and duplication | 0 failures, 1 warning (`size`, 46 changed non-test lines) |

The `size` warning is justified: 13 of the 46 lines are the existing `.source` open and read block moved out of `evaluate_clipboard_policy()` into `read_clipboard_source_vm()`, so the paste path reads `.source` once. The net diff is 20 added lines in `gui-daemon/xside.c`. The round-1 duplicate-statement warning is gone.

The independent harness passed 18 cases and 3 paste-path runs at `-O0` and `-O2` under ASan, LSan and UBSan with 0 failures and no sanitizer findings. It used `-Wno-stringop-truncation` at `-O2` only for the pre-existing `strncpy()` at `xside.c:4647` in the unexecuted `qubes_guid_main()`.

## Memory, locking and scope

- `read_clipboard_source_vm()` reads at most `size - 1` bytes and writes `source_vm[len] = 0`. `memcmp()` runs only when the lengths are equal (at most 31), so neither buffer is read out of bounds.
- Both `source_vm` and `metadata.vmname` are NUL-terminated for the log line, the error message and `evaluate_clipboard_policy_socket()`.
- `read_clipboard_source_vm()` closes the descriptor on both paths. `is_special_keypress()` releases the lock on the early return and holds it across the read, the image check, the policy check and the send.
- `evaluate_clipboard_policy()` passes the source unchanged to the dom0 and domU policy helpers.
- The saved harness log passes the test source directly to `clipboard_holds_image()` instead of reading it back through `read_clipboard_source_vm()`. The independent harness ran the real read path.
- Against base `04fa479dd3b6`, all 13 deletions come from moving the `.source` read and updating the two callers. The commit message is accurate.

## Removal-only review

| Question | Answer |
|---|---|
| Smallest change and scope | Yes. 33 insertions and 13 deletions in one file is the smallest clean fix that reads `.source` once under the lock, checks full-length agreement with `metadata.vmname` and passes the same owner to the policy check. |
| Owner of state and duplication | `is_special_keypress()` owns the paste lock and sequence. `read_clipboard_source_vm()` is the single `.source` reader. No duplicated read or comparison remains. |
| Existing helpers and constants | Reuses `QUBES_CLIPBOARD_FILENAME`, `load_clipboard_metadata()`, `CLIPBOARD_DATA_IMAGE`, `inter_appviewer_lock()` and the existing 255-byte source buffer. |
| Hunks, branches or tests to delete | None. |
| Changes beyond the bug | None. |

Removal-only verdict: `ship`. Final verdict: `SHIP` on tree `1f609b04e294cbfec59df004d348f41bd30d7b0f`.
