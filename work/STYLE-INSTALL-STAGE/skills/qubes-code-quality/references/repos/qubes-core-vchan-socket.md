# qubes-core-vchan-socket

| | |
|---|---|
| Family | `qrexec-ipc` ([family guide](../families/qrexec-ipc.md)) |
| Languages | C, Python |
| Test | `./run-tests` (no working CI) |
| Lint | none (C `-Werror`) |
| Reuse | the existing vchan API |
| Fixtures | `tests/test_vchan.py` (both server and client variants) |

## 1. What it is

`libvchan-socket` implements the same `libvchan` API as qubes-core-vchan-xen over Unix sockets, so qrexec (and other vchan users) can be tested on a normal Linux machine without Xen. Two variants exist: `vchan/` (a communication thread per connection) and `vchan-simple/` (no extra thread). Its main consumer is qubes-core-qrexec's CI, which builds it from `main` before running the socket tests (`.gitlab-ci.yml:24-26` in that repository). Version 4.1.0 at the commit read (`e1da6da`, 10 Dec 2024).

## 2. Code style

- C library in `vchan/` and `vchan-simple/` (`init.c`, `io.c`, `ring.c`, `socket.c`, `libvchan.h`, plus `node.c` and `node-select.c` test programs); Python tests in `tests/` using `cffi` (`tests/vchan.py`).
- Formatting is mixed (833 space-indented vs 354 tab-indented lines); function brace mostly on the same line (60 vs 20). Follow the file you edit. Lines p95 69, max 91.
- Behaviour must match the Xen implementation and say so: "libxenvchan does reconnect, but Qubes' libvchan does not." (`007f851`); `e1da6da` quotes the Xen `io.c` lines it mirrors and links them.
- Errors: return `-1` or `NULL` after a `perror()` naming the failed call (`vchan/init.c:57-126`). Every file descriptor is opened with `O_CLOEXEC` (`vchan/init.c:62-63`, commit `fa3ee44`).
- Configuration comes from the environment, as documented in `README.md`: `VCHAN_DOMAIN` (`vchan/init.c:36`) and `VCHAN_SOCKET_DIR` (`:51`).
- Warnings are errors: `-Wall -Wextra -Werror` in `vchan/Makefile:6` and `vchan-simple/Makefile:6`.
- Python tests are not black-formatted and use single quotes (27 vs 0); follow them.

## 3. Tests and CI

- There is no working CI here: the repository has only a Travis configuration (`.travis.yml`, Fedora 29-31 builds with the old builder) and no `.gitlab-ci.yml`.
- Local tests: `./run-tests` runs `make clean`, `make all`, then `python3 -m unittest discover -p 'test_*.py' -v` (`run-tests:6-8`). Tests in `tests/test_vchan.py` cover both variants (`VchanServerTest`, `SimpleVchanServerTest`, `VchanBufferTest`).
- Because qrexec's CI builds this repository from `main`, run qrexec's `./run-tests` (and `USE_ASAN=1 ./run-tests`) against a changed library as the end-to-end check; a socket-library bug once showed up as a hang in the qrexec unit tests (`fa3ee44`).
- A behaviour fix adds a test in `tests/test_vchan.py` for both variants.

## 4. Packaging

- Only `rpm_spec/libvchan-socket.spec.in` and the old-builder `Makefile.builder`; there is no `debian/`, `archlinux/` or `.qubesbuilder`, so builder v2 does not build it. `make install` installs the library and `pkg-config` files (`vchan-socket.pc`, `vchan-socket-simple.pc`).
- `version` has stayed 4.1.0 since 2020; the release flow of the other repositories (maintainer `version` commits) doesn't apply here, and a PR leaves it alone.

## 5. Commits

No commits since 2024-12-14 (the last one is `e1da6da`), so the numbers cover all history (2020-01..2024-12): 42 commits, 38 by Paweł Marczewski in 2020, 3 by Marek, 1 by Demi.
- Subjects: median 30, p90 51 chars; 39 of 42 are capitalized imperative sentences ("Refuse writing to closed vchan", "Handle EINTR in libvchan_wait"); 2 use a prefix.
- Bodies: 9 of 42, one to three lines on why ("Happens in qrexec-client.", `cc50a7c`; "Otherwise subsequent libvchan_is_open() (or other) will hang.", `68fa226`). No trailers.
- Most commits went in directly; one PR in the repository's history.

## 6. PR descriptions

The dataset holds all PRs of the repository: one, [#1](https://github.com/QubesOS/qubes-core-vchan-socket/pull/1) by Demi, merged in 19 days. Its 18-word body is the commit message: "All libraries should do this, and it would have prevented a hard-to-debug hang in the qrexec unit tests." The title equals the commit subject. With no other sample, follow the sibling repositories: the commit message as the body, 10-60 visible words, and a link to the qrexec test run that exercised the change (see the qubes-core-qrexec and qubes-core-vchan-xen guides).

## 7. What reviewers ask for

No review comments exist in this repository. The people who maintain it review qrexec and vchan-xen, where they ask for behaviour that matches the Xen `libvchan` ([#31](https://github.com/QubesOS/qubes-core-vchan-xen/pull/31) in qubes-core-vchan-xen: return values, `errno`, blocking state) and for tests next to each behaviour change (qubes-core-qrexec guide, section 7).

## 8. Avoid

- Diverging from vchan-xen semantics (reconnect, closed-vchan writes, blocking) without a matching change there.
- File descriptors without `O_CLOEXEC`; new environment variables without a README entry.
- Assuming CI here will catch a regression: test through qrexec's suite.
- Reformatting the mixed-indentation files.

## 9. Sources

- Commit read: `e1da6dacf190` (main, 10 Dec 2024); qrexec consumer at qubes-core-qrexec `af10573`.

