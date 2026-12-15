# finding-04: rutabaga_gfx cross-domain: a second `INIT` replaces a running channel, and destroying the context then blocks forever

**What breaks.** A guest can send `CROSS_DOMAIN_CMD_INIT` twice on the same context. The second one opens a new Wayland channel and starts a second worker thread over new state; the first worker keeps waiting on the old state's job queue. When the guest later destroys the context, `Drop` sends `Finish` to the new state only and joins a worker that never wakes, so `CTX_DESTROY` never returns.

| | |
|---|---|
| Component | rutabaga_gfx 0.1.85 `src/cross_domain/context.rs:129-205` (`initialize`) and `:791-806` (`Drop`); upstream main 5b1daf8 `context.rs:139-212`, `:961` unchanged |
| Who triggers it | the qube that owns the device |
| Effect | the qube's own vring worker blocks forever in `CTX_DESTROY`; each repeat leaks a thread and a compositor connection in the device server. Self-only availability |
| Affected setup | none shipped (unreleased Qubes code) |
| Kind (suggested) | `bug:low` |
| Evidence tier | harness (server's real `Renderer`, crates.io rutabaga_gfx 0.1.85, a local Unix socket standing in for the compositor) and target 1 fuzzing with a fake Wayland peer |

## Result (build host, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on)

`poc/xdomain.rs reinit`: `INIT` with a Wayland channel, a second identical `INIT`, then `destroy_context`. `../evidence/xdomain-pinned-stock-vs-fixed.log`, `third-arm-revert.log`:

| | Stock 0.1.85 | Fix | Fix reverted |
|---|---|---|---|
| second `INIT` | `Ok(())` | `Err(InvalidCrossDomainState)` | `Ok(())` |
| `destroy_context` | still blocked after 5 s | returns in 2 ms | still blocked after 5 s |

Without a channel (`channel_type` 0) the second `INIT` starts no worker and destroy returns, which is why an earlier run without the fake compositor did not show it.

Target 1 stage B1 (hardened server and rutabaga with fixes 02 and 03, fake Wayland peer) found it: 19 of 30 timeouts hang in `drop` at `context.rs:806/812` and none hang with this fix (`../fuzzing/B1-hangs-on-hard.json`, `B1-hangs-on-hard2.json`). Reproducer `poc/t1-rutabaga-reinit-hang.bin` (922 B) hangs with fixes 02+03 only and runs in 7 ms with all three (`../evidence/replay-stock-vs-fixed.log`). Repeated replays of the B1 timeouts (6 each) showed 17 inputs hanging every time and the rest intermittently, consistent with a race between the two workers.

## Fix

`patch/0003-cross_domain-initialize-a-context-only-once.patch` (+6): reject `INIT` when the context already has state. Applies to upstream main 5b1daf8.

## Duplicate check (14 Dec 2026)

Not in tracker submissions, advisories, proofs or the judge queue; magma-gpu/rutabaga_gfx search for `initialize` returns only unrelated PRs (#105, #88, #50).

## Recommendation

Low priority; send with finding-02 if that goes upstream, otherwise tracker-only.
