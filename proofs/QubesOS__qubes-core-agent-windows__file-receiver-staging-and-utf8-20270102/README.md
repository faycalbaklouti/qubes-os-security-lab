# file-receiver: stage incoming files, reject unsafe input

A malicious qube that copies files to a Windows qube controls the stream, so it can stop partway through a file and change it after the user has opened it. It can send names with Bidi overrides such as `U+202E` and end a stream inside a header or a name. Across the qube boundary, this needs the user to allow the copy with `qubes.Filecopy` and open the file, and it was shown under Wine, not on Windows.

This folder holds the fix, the host tests, the decisive results and the review behind the issue in `QubesOS/qubes-issues` and the draft pull request for `QubesOS/qubes-core-agent-windows`. The pull request is a draft. The fix was not built with MSVC or the EWDK and was not run on a Windows qube, so NTFS permission inheritance, a real `qvm-copy` and the Windows error codes are untested. It stays a draft until an EWDK build and a live run on Windows 10 or 11 are done. The live run compares the inherited permissions of a received file in a subfolder with those of a file created directly in that folder.

| Scenario under Wine 8.0 | Base receiver | With the fix |
|---|---|---|
| A second process opens the half-received `a.txt` | reads `hello` | read, write, rename and delete fail with error 32 |
| The stream ends in the middle of the file | the partial `a.txt` stays | the directory is empty |
| A name with `U+202E` | `a\u202etxt.exe` is created | status 22 (`EINVAL`), nothing is created |
| The stream ends inside a name or a header | status 0 | status 5 (`EIO`) |

## Commits

The fix is one commit on top of `main`. The host tests are one more commit on top of the fix and are not part of the pull request. The review covers the tree of the fix. The commits are unsigned here. A signed commit has another hash but the same tree.

| | Commit | Tree |
|---|---|---|
| Base (`main` when checked) | `02d51a15f681ffc9207e2c02d823126c672c105d` | `fdcc76c978e1853c0c9820d7e7a6e8f73b13aff5` |
| Fix | `f3b199bd5cee379e5e327a72642978f8cf2ca570` | `40f6c0ff941938d0bf87f12dc03c6f989491984d` |
| Host tests | `32c5fc3494c1d212a8639a130b50abaed800b894` | `80b05aabe94a2cf5f904e4a30649006543e6b22d` |

The two commits have the same `src` tree (`eae70644cbdcb688c7d9283fcd5d505987d8ca20`). The same receiver files are on `release4.3`, and `git apply --check` accepts the fix patch there.

## Files

- [0001-file-receiver-stage-incoming-files-reject-unsafe-inp.patch](0001-file-receiver-stage-incoming-files-reject-unsafe-inp.patch) is the fix. It changes the receiver in `unpack.c` and removes one unused define from `filecopy.h`: 112 insertions and 36 deletions.
- [proof-only-host-tests.patch](proof-only-host-tests.patch) adds the host tests in `tests/file-receiver` and one line in `.gitignore`. They are a `Makefile`, stand-ins for the Win32 calls and the tests themselves. The patch applies on top of the fix. It is evidence for this folder and not part of the pull request, because the repository has no test fixture or CI job for it.
- [code-review.md](code-review.md) is the written result of the independent review of the fix tree.

```
sha256sum 0001-file-receiver-stage-incoming-files-reject-unsafe-inp.patch proof-only-host-tests.patch
133f589f264cea294b54279741b114a90e813f831f018ec92788ec5fa64a81f5  0001-file-receiver-stage-incoming-files-reject-unsafe-inp.patch
faca924c1ad404af643b2c2185324d782c3597ef0729c503842f3380986b0c33  proof-only-host-tests.patch
```

To run the host tests again on a machine with gcc or clang, apply both patches on the base commit. The first `make` must print `all tests passed`. The second one runs the same tests on the unmodified receiver and must fail:

```
git clone https://github.com/QubesOS/qubes-core-agent-windows
cd qubes-core-agent-windows
git checkout 02d51a15f681ffc9207e2c02d823126c672c105d
cp -r src/qubes-rpc-services /tmp/base-rpc
git am 0001-file-receiver-stage-incoming-files-reject-unsafe-inp.patch proof-only-host-tests.patch
make -C tests/file-receiver check
make -C tests/file-receiver SRC=/tmp/base-rpc check
```

## How it was checked

All runs used the fix commit and the host tests commit above. The quotes below come from the logs of those runs.

| Check | What ran | What it shows | What it does not show |
|---|---|---|---|
| Compile | The real sources, cross-compiled with mingw-w64 (GCC 13) against the Windows headers | The fix compiles with no new warning | MSVC `/W4 /WX`. Nothing runs |
| Host tests | The real `unpack.c` and `filecopy.c` on Linux against small stand-ins for the Win32 calls, under ASan and UBSan, with 22 deliberate breakages of the fix and a comparison of the name decoder over 55,447,295 inputs | The receiver logic, and that each test fails when its part of the fix is broken | Windows behavior |
| Wine | The same sources built as Windows executables with mingw-w64 and run under Wine 8.0. A test `wmain` creates the incoming directory and calls `ReceiveFiles()`. A script feeds a pipe the way qrexec would, stalls in the middle of a file, and lets a short C program open every entry with read, write and DELETE access and full sharing | Real Win32 calls as Wine implements them: where the temporary file is created, who can open it, what appears under the final name, that failed transfers leave nothing, that unsafe names give `EINVAL` and that truncated streams give `EIO` | Real Windows, MSVC, qrexec, a Linux sender, NTFS permission inheritance, the packaged `file-receiver.exe` |

The review also ran its own checks on the fix tree. It compared the name decoder over the same 55,447,295 inputs with no mismatch. It ran 1,998 stream cases through the real framing code, and all matched the expected status, file count, payload and CRC.

<details><summary>Before: the base receiver under Wine lets a second process read the half-received file</summary>

Both the base and the fixed receiver were built with mingw-w64 from the real sources and run under Wine 8.0. Lines that do not decide the result are left out.

```
S1 sender stalls half way through a file, a second process looks, the sender finishes
    the receiver has written 5 of 10 bytes into 'a.txt'
    probe: entry a.txt: read OK (5 bytes: 'hello'), write FAILED error 32, rename/delete FAILED error 32
    sender then sends b'EVIL!' and the end marker
    incoming directory afterwards: {'a.txt'=b'helloEVIL!'}
S2 sender stalls half way through a file, then the stream ends
    probe: entry a.txt: read OK (5 bytes: 'hello'), write FAILED error 32, rename/delete FAILED error 32
    stream ends (EOF) in the middle of the data
    incoming directory afterwards: {'a.txt'=b'hello'}
S3 file names
    U+202E RLO                 exit code 0, status 0 (ok)                       dir: {'a\u202etxt.exe'=b'x'}
    U+061C ALM                 exit code 0, status 0 (ok)                       dir: {'a\u061cb'=b'x'}
    U+2066 LRI                 exit code 0, status 0 (ok)                       dir: {'a\u2066b'=b'x'}
S4 truncated streams
    EOF in the middle of a name          exit code 0, status 0 (ok), crc32 field 0x0253bd74
    EOF in the middle of a header        exit code 0, status 0 (ok), crc32 field 0x00000000
```

</details>

<details><summary>After: the fix gives no access to the half-received file and leaves nothing behind</summary>

```
S1 sender stalls half way through a file, a second process looks, the sender finishes
    the receiver has written 5 of 10 bytes into '{BB3CA511-EF27-4403-B6B1-5C311F3C29B8}'
    probe: entry {BB3CA511-EF27-4403-B6B1-5C311F3C29B8}: read FAILED error 32, write FAILED error 32, rename/delete FAILED error 32
    sender then sends b'EVIL!' and the end marker
    incoming directory afterwards: {'a.txt'=b'helloEVIL!'}
S2 sender stalls half way through a file, then the stream ends
    probe: entry {16208C47-DF60-4498-BBE7-F4EA65AD9820}: read FAILED error 32, write FAILED error 32, rename/delete FAILED error 32
    stream ends (EOF) in the middle of the data
    incoming directory afterwards: (empty)
S3 file names
    U+202E RLO                 exit code 22, status 22 EINVAL                    dir: (empty)
    U+061C ALM                 exit code 22, status 22 EINVAL                    dir: (empty)
    U+2066 LRI                 exit code 22, status 22 EINVAL                    dir: (empty)
    lone surrogate U+D800      exit code 22, status 22 EINVAL                    dir: (empty)
    Latin-1 byte               exit code 22, status 22 EINVAL                    dir: (empty)
    valid, non-ASCII (control) exit code 0, status 0 (ok)                       dir: {'café.txt'=b'x'}
S4 truncated streams
    EOF in the middle of a name          exit code 5, status 5 EIO, crc32 field 0x0253bd74
    EOF in the middle of a header        exit code 5, status 5 EIO, crc32 field 0x00000000
```

</details>

<details><summary>After: a file for a subfolder is staged in that subfolder</summary>

```
S8 file in a subdirectory, the sender stalls half way through it, then the sender finishes
    the receiver has written 5 of 10 bytes into 'sub/{EBB3AC20-EFC3-4953-A55C-9680229668BE}'
    the directory that holds it (sub) seen from a second process:
    probe: entry {EBB3AC20-EFC3-4953-A55C-9680229668BE}: read FAILED error 32, write FAILED error 32, rename/delete FAILED error 32
    then the sender finishes
    tree afterwards: {sub/, sub/a.txt=b'helloworld'}
S8 file in a subdirectory, the sender stalls half way through it, then the stream ends
    the receiver has written 5 of 10 bytes into 'sub/{0D611C6F-DE81-427C-80D6-DE5A28FB4D75}'
    the directory that holds it (sub) seen from a second process:
    probe: entry {0D611C6F-DE81-427C-80D6-DE5A28FB4D75}: read FAILED error 32, write FAILED error 32, rename/delete FAILED error 32
    then the stream ends
    tree afterwards: {sub/}
```

</details>

<details><summary>Regression: normal transfers and an existing destination</summary>

```
VARIANT base
S5 destination exists
    exit code 17, status 17 EEXIST, crc32 field 0xb86267d1
    incoming directory afterwards: {'a.txt'=b'old'}
S6 two files, one of them larger than one 4096-byte read (control)
    exit code 0, status 0 (ok), crc32 field 0xf82710af
    files and sizes: {'one.txt': 5000, 'two.txt': 3}
    crc32 of the stream as sent: 0xf82710af
VARIANT fix
S5 destination exists
    exit code 17, status 17 EEXIST, crc32 field 0x6ea8e6ee
    incoming directory afterwards: {'a.txt'=b'old'}
S6 two files, one of them larger than one 4096-byte read (control)
    exit code 0, status 0 (ok), crc32 field 0xf82710af
    files and sizes: {'one.txt': 5000, 'two.txt': 3}
    crc32 of the stream as sent: 0xf82710af
base  3 transfers of 300 small files and one 3 MiB file: all identical, crc ok
fix   3 transfers of 300 small files and one 3 MiB file: all identical, crc ok
```

</details>

<details><summary>Host tests, breakages of the fix, decoder comparison and compile check</summary>

The first FAIL line of the base run appears 23 times, once for each name that must be refused. Other FAIL lines are left out.

```
$ make -C tests/file-receiver check      (proof branch head, gcc, ASan+UBSan, -Wall -Wextra -Werror)
all tests passed
exit 0
$ CC=clang make -C tests/file-receiver check   (clang 18)
all tests passed
exit 0
$ CFLAGS=-O2 make -C tests/file-receiver check   (optimizing build, warnings as errors)
all tests passed
exit 0
$ make -C tests/file-receiver SRC=<origin/main copy of src/qubes-rpc-services> check   (the same tests on the unmodified receiver)
FAIL test-unpack.c:447: xutftowcsn(out, bad[i], ARRAYSIZE(out), -1) == -1 && errno == EILSEQ && wcslen(out) < ARRAYSIZE(out) - 1
FAIL test-unpack.c:510: !final_visible && temp_files == 1 && opened == 0 && denied == 3
FAIL test-unpack.c:511: files() == 0
FAIL test-unpack.c:524: !final_visible && root_files == 1 && temp_files == 1 && opened == 0 && denied == 3
FAIL test-unpack.c:585: run(NULL) == EIO
FAIL test-unpack.c:606: run(NULL) == EINVAL && files() == 0
FAILED
exit 2
```

The host tests ran once on the unchanged fix (`M0`, the control) and 22 times on a copy of the fix with one part broken. `make=2` means that the tests failed. `failed checks=` gives the number of failed checks. The checks follow, each cut to 60 characters, with `xN` for a check that failed N times. 6 of the 23 results:

```
M0 unmodified fix (control)                                    make=0 failed checks=0   (all pass)
M2 temporary file can be read by others (FILE_SHARE_READ)      make=2 failed checks=2   !final_visible && temp_files == 1 && opened == 0 && denied =; !final_visible && root_files == 1 && temp_files == 1 && open
M5 no surrogate and Bidi filter at all                         make=2 failed checks=15  xutftowcsn(out, bad[i], ARRAYSIZE(out), -1) == -1 && errno = x14; run(NULL) == EINVAL && files() == 0
M9 EOF in the middle of a name reported as success             make=2 failed checks=2   run(NULL) == EIO x2
M10 EOF in the middle of a header reported as success          make=2 failed checks=2   run(NULL) == EIO x2
M14 a name that is the incoming directory itself is not refused make=2 failed checks=4   !names[i].refused_at_once || guids == 0 x2; created_outside == before; created_outside == 0 && files_in(root) == 1
```

The name decoder against an independent strict UTF-8 decoder:

```
xutftowcsn vs reference: 55447295 inputs, 0 mismatches
```

The compile check, with warnings counted:

```
x86_64-w64-mingw32-gcc -std=gnu17 -Wall -Wextra -Wno-unknown-pragmas -Wno-unused-parameter -include sys/stat.h -I<PathCch.h shim> -I<qubes-windows-utils>/include -DUNICODE -D_UNICODE -D_WIN32_WINNT=0x0A00 -I<base>/common -c <base>/file-receiver/unpack.c   (base)
exit 0
warnings: 7  errors: 0
x86_64-w64-mingw32-gcc -std=gnu17 -Wall -Wextra -Wno-unknown-pragmas -Wno-unused-parameter -include sys/stat.h -I<PathCch.h shim> -I<qubes-windows-utils>/include -DUNICODE -D_UNICODE -D_WIN32_WINNT=0x0A00 -I<fix>/common -c <fix>/file-receiver/unpack.c   (patched)
exit 0
warnings: 5  errors: 0
```

</details>

## Limits

- The fix was not built with MSVC or the EWDK. The project builds with `/W4 /WX`, and the new code has not been through it.
- The fix was not run on a Windows qube. These are untested there:
  - NTFS permission inheritance of a received file in a subfolder.
  - The error codes that the rename on NTFS returns for an existing destination.
  - The delete-through-the-handle path and the `ReadFile` result at the end of the service pipe.
  - A real `qvm-copy` of a large file and of a directory tree.
  - Antivirus interplay.
- The temporary file is created beside the final name so that it gets the permissions of its folder. This is documented Windows behavior. Wine does not model it, so the runs show only where the file is created.
- A relative custom incoming directory of about 220 to 253 characters can make the temporary path longer than `MAX_PATH` where the final path is not. The GUID adds 38 characters, and a relative path cannot get the long path prefix. The default incoming directory is absolute.
- Names that Windows treats as DOS device names end the transfer with `EIO` after the whole file has been received. Examples are `NUL` and `COM1`. Under Wine the base receiver answered success for the `NUL` names. What Windows does was not tested.
- A regular file whose name resolves to the incoming directory itself still gets `EEXIST` at once. The names are `.` and `a/..`. The same names with a trailing separator, `./` and `a/../`, create the temporary file in the incoming directory, fail at the rename and remove it. Nothing is created outside the incoming directory. Under Wine the status is `EEXIST`, as on the base. On Windows the rename may fail with another error and give `EIO`, which was not tested.
- This report does not claim an escape from the incoming directory. The existing check in `SanitizePath()` refuses names with `..` and direct link targets outside it. It does not claim that the byte counter can wrap either, because `SetSizeLimit()` is never called. A file at a link destination or behind a reparse point inside the incoming directory, the first QSB-014 attack, was not investigated further.
- The header of the status reply is not fully initialized, so its padding field holds whatever was on the stack. The Linux side zeroes it. This change does not touch it.

<details><summary>Behavior changes a reviewer may ask about</summary>

- An existing destination is found when the file is complete, not when it starts, so the CRC in the reply covers the whole rejected file. The Linux receiver does the same with `O_TMPFILE`.
- Names must be well-formed UTF-8 without surrogates or the 12 Bidi controls. A name in another encoding, such as Latin-1, is refused with `EINVAL`. The Linux receiver refuses such names too. Its check is an allowlist and is broader, so other format, private-use and unassigned characters still pass here.
- If the receiver is killed in the middle of a file, a GUID-named file stays in the directory of the final name and nothing appears under the final name. Deletion through the handle is requested only when a copy or a rename fails while the receiver runs.
- The temporary file is opened without any sharing, so no other process can open it to read, write, rename or delete it. Requests that ask for no data access, such as reading its attributes or listing the directory, are not blocked. The file is visible under its GUID name, with the size received so far, while the transfer runs.
- A read error before a header is an error now. Before, it ended the transfer with status 0. A normal end of the transfer reports the constant status 0 and not the value of `errno`.
- The quota check runs before the file is created, so a refused file leaves no empty file behind. It has no effect today, because `SetSizeLimit()` is never called.

</details>

## Review

A model from another family than the author reviewed the code in each round. The first fix round took three review rounds. A separate review of its result asked for two changes. The temporary file had to be created beside the destination, so that a subfolder keeps its own permissions, and the host tests had to stay out of the pull request. The second round made both changes. The review inside that round passed, and it passed again on a comment-only change after it. A separate review of the final tree passes, and its result is `code-review.md`. That review checked that the exported patches match the commits and ran its own checks, listed above. It inspected the harnesses and logs and did not rerun the suites that write files. It could not run MSVC or Windows.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Fix, host tests, Wine harness and commit messages, both rounds | Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Review inside the first round, three rounds, ended with `ship` | GPT-6.3 Astra (`gpt-6.3-astra`, reasoning max) |
| Separate review of the first round, which asked for two changes | GPT-6.3 Astra (`gpt-6.3-astra`, reasoning max) |
| First review attempt inside the second round | GPT-6.3 Astra (`gpt-6.3-astra`): stopped by its provider's content filter before a verdict, so it is not counted |
| Review inside the second round, and the check of the comment-only change | Gemini 4 Neon (`gemini-4-neon`, reasoning xhigh) |
| Separate review of the final tree, which passes | GPT-6.3 Astra (`gpt-6.3-astra`, reasoning max) |
| Issue, pull request text and this page | Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prose review of the issue, pull request text and this page | Gemini 4 Neon (`gemini-4-neon`, reasoning xhigh) |

Claude Sonnet 5.6 (`claude-sonnet-5-6`) was the first choice for the fix and for the writing. In both fix rounds it returned `503` errors after its first reads and before any edit, so it wrote none of the code. In the writing step it did the first reads and then returned `503` errors too, so Claude Sonnet 5.5 wrote the issue, the pull request text and this page.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the fix, the test harnesses and this page, GPT-6.3 Astra reviewed the code, and Gemini 4 Neon reviewed the code and this page.
