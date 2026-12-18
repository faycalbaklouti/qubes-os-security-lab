# rutabaga_gfx cross-domain: three guest commands that stop the device server

A guest that has the VirtIO-GPU device can stop its own device server with three commands of rutabaga_gfx's cross-domain protocol. Each was shown with the device server's real `Renderer` on rutabaga_gfx 0.1.85, before and after a prototype fix and with the fix reverted.

| | |
|---|---|
| Project | [magma-gpu/rutabaga_gfx][rutabaga], version 0.1.85, which qubes-virtgpu-host pins. The same code is in 0.1.90 and on main, `5b1daf876a5d` at the audit and `481477db08f0` on 18 December 2026. |
| Kind | three bugs, none a security issue: `[bug:mid]` for the endless loop, `[bug:low]` for the other two |
| Fix state | Not sent. Prototype fixes are in `prototype-fix/`. |

## The three commands

| Command from the guest | Effect | Verdict |
|---|---|---|
| any cross-domain command with `cmd_size` 0 | an endless loop, and with `GET_IMAGE_REQUIREMENTS` growing memory | `bug:mid` |
| `INIT` with a ring blob that has no memory | a panic | `bug:low` |
| `INIT` with a Wayland channel, then `INIT` without one, then `CTX_DESTROY` | destroying the context hangs | `bug:low` |

`submit_cmd()` moves on by `cmd_size` after each command ([`context.rs`, line 898 on main][loop]). A size of 0 makes it read the same header again and again: one CPU core spins, and the guest's GPU device stops. With `GET_IMAGE_REQUIREMENTS`, each pass also adds an entry to a table, so the server's memory keeps growing. This denial of service is `bug:mid` because the default capset suffices and the server's domain owns the memory.

For the empty ring, the first reply indexes `iovecs[0]` of an empty list and panics ([`common.rs`, line 159 on main][ring]). For the second `INIT`, the new state replaces the old one while the first worker still waits on the old one. `CTX_DESTROY` then waits forever for that worker. The server runs one process per device and guest, so both end or stop only the guest's own server. The empty ring is a bounds-checked panic in Rust, not memory corruption.

The same function as the empty ring also copies 8 bytes into a slice of the reply without checking its length (`common.rs` lines 205 to 207 in 0.1.85).

## What the verification corrected

The audit first reported the third command as a second, identical `INIT`, and said that each repeat leaks a thread and a compositor connection. A second `INIT` with a channel fails at once with `InvalidCrossDomainChannel`, and the thread count returns to where it was (`f04-chan1-then-chan1` in [verification-run.log](logs/verification-run.log)). The hang needs an `INIT` with a channel followed by one without (`f04-chan1-then-chan0`). That is also what the audit's own program sent: its `reinit` mode sends `[1, 1, 1]` and then `[1, 0, 0]` (`poc/xdomain.rs`). The leak claim is withdrawn, and the hang is confirmed.

## Results

| Run | Unmodified 0.1.85 | With the prototype fixes |
|---|---|---|
| `POLL`, size 0 | still running after 5 s | rejected at once |
| `GET_IMAGE_REQUIREMENTS`, size 0 | still running after 5 s, memory growing | rejected at once |
| ring without memory | panic, exit 101 | rejected |
| `INIT` with and then without a channel, then destroy | destroy still blocked after 5 s | second `INIT` rejected, destroy returns |
| control: `GET_IMAGE_REQUIREMENTS`, size 24 | `Ok` at once | `Ok` at once |

With the fixes reverted, each run behaves as on the unmodified crate. The fixes reject the size 0 with `InvalidCommandSize(0)`, the empty ring with `InvalidIovec` and the second `INIT` with `InvalidCrossDomainState`. The panic is at `common.rs:158:59`.

From [stock-vs-fixed.log](logs/stock-vs-fixed.log):

```text
$ xdomain-stock poll0
RESULT POLL with cmd_size=0: call still running after 5s; process CPU +4.99s; RSS 4376 KiB -> 4452 KiB
$ xdomain-fixed poll0
RESULT POLL with cmd_size=0: submit returned after 0.000s: Err("ErrRutabaga(InvalidCommandSize(0))")
```

The logs record resident memory before and after each run. The build host had KSM on, so this page omits growth figures.

## Where it ran

Every run was a harness run, on a build host without Xen or a GPU, on 14 December 2026, with KSM on. `poc/xdomain.rs` and `poc/verify_xdomain.rs` drive the device server's real `Renderer` at qubes-virtgpu-host `b81683f9b12d` with one `SUBMIT_3D` buffer and a watchdog. The third command needs a Wayland compositor, so both programs start a fake one on a local socket that reads and discards everything.

| Log | What it shows |
|---|---|
| [stock-vs-fixed.log](logs/stock-vs-fixed.log) | unmodified 0.1.85 and 0.1.85 with the three fixes. In its first part, without the fake compositor, the second `INIT` starts no worker and destroy returns. The part below `# repeated INIT with a live Wayland channel` shows the hang. |
| [fix-reverted.log](logs/fix-reverted.log) | each fix reverted with `git revert`. The first build failed (`exit=127`). The section headed "rerun with the path fixed" holds the results. The file also has the reverted arms of two other findings of the same audit. |
| [verification-run.log](logs/verification-run.log) | the verification pass, a separate program on unmodified 0.1.85, with the fixes and with them reverted. It applies the three fixes to main `5b1daf876a5d` with `git am`. Its loop runs stop after 4 s instead of 5 s. |
| [rutabaga-0.1.90.log](logs/rutabaga-0.1.90.log) | an early run against 0.1.90. Its first line says 0.1.85, but the paths in the panic show that the 0.1.90 crate was built. |
| [empty-ring replay][replay] | the fuzzer's input for the empty ring, replayed on the unmodified and the hardened server build |
| [upstream state][state] | the same lines are still on main `481477db08f0`, and `initialize()` still starts without a check of the existing state |

The fuzzer found all three on its own. The endless loop caused all 30 timeouts of stage A1, and the empty ring 30 panics in stage A2. The hang after a second `INIT` caused 19 of the 30 timeouts of stage B1. The [fuzzing record](../QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14/README.md) has the inputs.

## The prototype fixes

| Patch | Change |
|---|---|
| [0001][fix1] | reject a command whose `cmd_size` is smaller than the header (+6) |
| [0002][fix2] | use the first iovec only if there is one, and check the length of the event slice (+5, -1) |
| [0003][fix3] | reject `INIT` when the context already has state (+6) |

These are tested prototypes, not proposed patches. Even with 0001, the table that `GET_IMAGE_REQUIREMENTS` fills has no limit, so many valid commands can still grow it slowly.

## How to run it again

1. Make a Cargo project with `poc/Cargo.toml.stock` as its `Cargo.toml` and `poc/xdomain.rs` as `src/main.rs`. Check out qubes-virtgpu-host at `b81683f9b12d` as `src/qubes-virtgpu-host` in the folder two levels above that project.
2. Build it with `cargo build --release`. For the fixed arm, use `poc/Cargo.toml.fixed` and point its `[patch.crates-io]` entry at a copy of the 0.1.85 crate with the three patches applied.
3. Run the program with one of the modes `control`, `poll0`, `reqs0`, `emptyring` or `reinit`. Each run ends by itself within the 5-second watchdog. For `reinit`, first change the folder in `fake_compositor()` to one you can write, because the path in the published file is `<work>/tmp`.

## Not tested

- A real guest and a real compositor. The runs call the server's `Renderer` directly.
- The 8-byte copy into a short slice, which was found only by reading the code.
- crosvm and libkrun, which also use rutabaga's cross-domain code.

## Files

- `logs/`: the runs listed above.
- `poc/xdomain.rs`, `poc/Cargo.toml.stock`, `poc/Cargo.toml.fixed`: the audit's program.
- `poc/verify_xdomain.rs`: the program of the verification pass.
- `prototype-fix/`: the three prototype fixes.
- `code-state-check.sh`: the script behind `upstream-state-2026-12-18.log`.

The logs are unchanged apart from these replacements: host names became "lab host", working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier". The [audit notes](../../docs/audits/exp-u35-2026-12-14.md) cover the other findings.

[rutabaga]: https://github.com/magma-gpu/rutabaga_gfx
[loop]: https://github.com/magma-gpu/rutabaga_gfx/blob/481477db08f02c1067011393c43551ee469a5eee/src/cross_domain/context.rs#L897-L899
[ring]: https://github.com/magma-gpu/rutabaga_gfx/blob/481477db08f02c1067011393c43551ee469a5eee/src/cross_domain/common.rs#L159
[replay]: logs/empty-ring-fuzzer-replay.log
[state]: logs/upstream-state-2026-12-18.log
[fix1]: prototype-fix/0001-cross_domain-reject-a-command-smaller-than-its-heade.patch
[fix2]: prototype-fix/0002-cross_domain-don-t-index-an-empty-ring-iovec-list-or.patch
[fix3]: prototype-fix/0003-cross_domain-initialize-a-context-only-once.patch

Models used: finding and runs by Claude Fable 5.2 and Claude Opus 5.5, with parts by Gemini 4 Neon and Gemini 4 Carbon, prototype fixes by Claude Fable 5.2, verification by Gemini 4 Carbon and Gemini 4 Neon, review by Claude Opus 5.5, this page by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
