# CI results for the #703 revision, round 4 (Fedora 44 image with CI's Rust packages: ./run-tests, then CI's shellcheck line)

Commits on main `573c5c05`: `e1822e24` (programs, tree `82ea2f5b`) and `b2c60a4f` (tests, tree `87e1e5f6`). Each passes on its own.

```
## 2026-12-16T04:52:46Z label=pr703-c1-e1822e24 commit=e1822e242a4d7d09c27a6de983ebf6cd5fc5fcd9 tree=82ea2f5b98316beeb1a6187189b63da743e117ab image=localhost/rv3cal-ci-f44-rust
## image: Fedora release 44 (Forty Four); Python 3.14.10; ShellCheck version: 0.11.0; rustc 1.100.0 (0ef1bc386 2026-11-09) (Fedora 1.100.0-1.fc44)
## ./run-tests
Ran 35 tests in 0.850s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

```
## 2026-12-16T04:52:46Z label=pr703-c2-b2c60a4f commit=b2c60a4f018da6c264f4a8e01d8b7a09e4c42e7b tree=87e1e5f6246d5fd434b92aa44591006971e8a1dc image=localhost/rv3cal-ci-f44-rust
## image: Fedora release 44 (Forty Four); Python 3.14.10; ShellCheck version: 0.11.0; rustc 1.100.0 (0ef1bc386 2026-11-09) (Fedora 1.100.0-1.fc44)
## ./run-tests
test result: ok. 18 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s
test result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
test result: ok. 7 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
test result: ok. 4 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.29s
Ran 61 tests in 15.482s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

Scratch check (not committed): with `self.pace = 0.0;` deleted from `Room::answer()` on top of `b2c60a4f`, the rewritten
test `a_pace_learned_long_ago_is_not_used_again` fails (`left: 3.2768ms`, `right: 100µs`), as does
`once_its_pace_is_known_the_pauses_start_over_whenever_it_read`; run-tests exits 2 (`ci/logs/scratch-703-no-pace-reset.txt`).

Earlier (round 3, still valid for run-tests): with a failing Rust test added, the posted head 47c7d183's run-tests printed
"test result: FAILED. 18 passed; 1 failed" and exited 0; the revision's run-tests exits 2 and doesn't run the Python suite.
