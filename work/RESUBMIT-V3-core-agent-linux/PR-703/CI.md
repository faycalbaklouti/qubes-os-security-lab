# CI results for the #703 revision (Fedora 44 image with CI's Rust packages: ./run-tests, then CI's shellcheck line)

```
## 2026-12-16T01:56:34Z label=pr703-c1-dd1751c0 commit=dd1751c0f63a123535129cac1cd7903cbd7a3d06 tree=75ca647ece8f720decede1dafda200a40f927772 image=localhost/rv3cal-ci-f44-rust
## image: Fedora release 44 (Forty Four); Python 3.14.10; ShellCheck version: 0.11.0; rustc 1.100.0 (0ef1bc386 2026-11-09) (Fedora 1.100.0-1.fc44)
## ./run-tests
Ran 35 tests in 0.379s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

```
## 2026-12-16T01:56:34Z label=pr703-c2-3f7b3cb4 commit=3f7b3cb4dfe96808fc3fb78e16cbf13ef99be19b tree=740a0bedbead566fae681a89fc440c6e0c175ca2 image=localhost/rv3cal-ci-f44-rust
## image: Fedora release 44 (Forty Four); Python 3.14.10; ShellCheck version: 0.11.0; rustc 1.100.0 (0ef1bc386 2026-11-09) (Fedora 1.100.0-1.fc44)
## ./run-tests
test result: ok. 18 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s
test result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
test result: ok. 7 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s
test result: ok. 4 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.25s
Ran 61 tests in 15.244s
OK
run-tests exit: 0
## shellcheck -e SC1117 $(grep -l ^#!/bin/\(ba\)\?sh $(git ls-files))
shellcheck exit: 0; files checked: 113
```

Scratch check (not committed): a failing Rust test added to batch.rs. Posted head 47c7d183: "test result: FAILED. 18 passed; 1 failed", Python suite "Ran 61 tests ... OK", run-tests exit 0. Revision (36ca735a, the same run-tests as 3f7b3cb4): the same failure, run-tests exit 2, Python suite not run.
