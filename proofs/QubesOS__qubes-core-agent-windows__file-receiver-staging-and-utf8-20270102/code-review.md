VERDICT: PASS

Approved tree SHA: `40f6c0ff941938d0bf87f12dc03c6f989491984d`

Both Round 1 blockers are resolved. The receiver stages each regular file beside its destination. The host tests and their `.gitignore` rule are off the upstream branch. This approval covers code and shape only, not a live Windows run.

## Revision and shape

`f3b199bd5cee379e5e327a72642978f8cf2ca570` is the only commit above its sole parent, `02d51a15f681ffc9207e2c02d823126c672c105d`. Author and committer are both `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The index and worktree were clean before and after review. `git diff --check` passed.

The single `out/patches/0001-*.patch` matches `git format-patch --no-signature --stdout -1 HEAD` byte for byte. I ran the installed checker directly on HEAD with the stated base, without a test exception.

| Check | Exit | Failures | Warnings |
|---|---:|---:|---:|
| `style-check --kind commit-msg` | 0 | 0 | 0 |
| `style-check --kind shape` | 0 | 0 | 4 |

The 148 changed lines cover staging, decoding and framing in `src/qubes-rpc-services/file-receiver/unpack.c`. The only other change removes the unused `LEGAL_EOF` definition from `common/filecopy.h`. Round 2 changes only `ProcessRegularFile` relative to the first fix. It reuses the existing path and copy helpers. I found no unrelated hunk to remove.

The three repeated-statement warnings are distinct failures, not duplicated logic. Line 333 reports GUID creation or formatting failure; lines 427 and 453 report link errors. Line 337 checks allocation of the temporary path. Line 355 checks the rename buffer, separate from the link target at 424.

## Receiver

`unpack.c:313-347,361-364` rejects the incoming directory itself before stripping the filename. It copies `trustedPath`, removes the last component and appends a GUID. `CREATE_NEW` uses default security in that parent, so the file gets the same opportunity to inherit its subfolder's ACL as a direct create. This follows Microsoft's *File Security and Access Rights* documentation, not an observed NTFS ACL comparison.

`unpack.c:350-388` requests write and delete access with zero sharing. After `FcCopyFile` succeeds, `FileRenameInfo` renames the same open handle. The zeroed buffer leaves `RootDirectory` null and `ReplaceIfExists` false. The name length is in bytes. A conflict is detected after receipt, without replacing the destination. Both existence errors map to `EEXIST`. Copy or rename failure requests `FileDispositionInfo` on that handle before close and the error reply. The commit accurately promises a request, not guaranteed cleanup after a failed disposition or abrupt termination.

The decoder and framing are unchanged from Round 1. `unpack.c:54-160,221-225` rejects malformed UTF-8, encoded surrogates and the 12 Bidi controls, but preserves valid supplementary pairs. Lines 469-475 and 494-524 reject short names and partial headers with `EIO`. EOF at a header boundary remains valid. Each complete header, including the end marker, enters the CRC once.

## Verification

I ran Clang/LLVM 18 checks entirely in memory. With 16-bit `wchar_t`, the supplied differential cases gave **0 mismatches in 55,447,295 inputs**. I compared UTF-16 units including the terminator instead of calling the host's `wcscmp`. Capacity checks passed. All **1,998 stream cases** matched the expected status, file count, payload and independent CRC. These used the real framing, copy, exact-read and CRC functions with simulated I/O and file dispatch.

My MinGW GCC 13 `-Wall -Wextra -fsyntax-only` checks passed: nine warnings on base and seven on each fix. All seven predate the change, including two ignored MSVC pragmas.

`proof/t2-07-host-tests` adds only `32c5fc3494c1d212a8639a130b50abaed800b894` to HEAD. Its `src` tree matches HEAD (`eae70644cbdcb688c7d9283fcd5d505987d8ca20`). `out/patches/proof-only-host-tests.patch` matches its one-commit export byte for byte.

I inspected the harnesses and `out/verification` logs, not a fresh run of the file-writing suites. GCC, Clang and optimized host runs passed with ASan/UBSan, leak detection off. The base failed checks and all 22 mutations tripped assertions, including root staging. The host uses Win32 stand-ins. In `wine-harness/wine-results.txt:99-132`, Wine returned `EIO` for truncated input, preserved the old destination, staged in `sub/`, denied all three probe opens and left `sub/` empty on abort. Three 301-file stress transfers matched contents and CRCs per version.

Still unverified: MSVC/EWDK and a real `qvm-copy` into a Windows qube. Compare the received file's inherited ACL with a direct create in a pre-existing NTFS subfolder whose permissions differ from the incoming root. Wine proves placement, not inheritance.

Independent reviewer: `openai/gpt-6.3-astra`.
