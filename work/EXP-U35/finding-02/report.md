# finding-02: rutabaga_gfx cross-domain: a command with `cmd_size` 0 never ends; as `GET_IMAGE_REQUIREMENTS` it also allocates without limit

**What breaks.** A guest can put a cross-domain command with `cmd_size = 0` in a `SUBMIT_3D` buffer. `CrossDomainContext::submit_cmd` then processes the same header forever: one CPU core spins at 100 % in the device server, and with `GET_IMAGE_REQUIREMENTS` each pass also adds an item, so the server's memory grows by hundreds of MB per second until it is killed.

| | |
|---|---|
| Component | rutabaga_gfx 0.1.85 (pinned by qubes-virtgpu-host's Cargo.lock), `src/cross_domain/context.rs:640-735`; unchanged in crates.io 0.1.90 and upstream magma-gpu/rutabaga_gfx main 5b1daf8 (`context.rs:898-899`) |
| Who triggers it | any qube given the VirtIO-GPU device; the cross-domain capset is the server's default |
| Effect | availability: the device server for that qube spins one core and, in the allocation variant, grows until the OOM killer or a watchdog ends it. The server runs in dom0 or a GUI domain, so the memory growth is pressure on that domain. Not demonstrated in a dom0; harness only |
| Affected setup | none shipped (unreleased Qubes code). Upstream users of rutabaga cross-domain (crosvm, libkrun) have the same loop |
| Kind (suggested) | `bug` (availability) |
| Evidence tier | harness: the server's real `Renderer` with crates.io rutabaga_gfx 0.1.85, no GPU; plus target 1 fuzzing |

## Mechanism

```rust
// context.rs (0.1.85)
while !commands.is_empty() {
    let (hdr, _) = CrossDomainHeader::read_from_prefix(commands)...;   // :643
    match hdr.cmd { ... }                                                // handles the command
    commands = commands
        .get_mut(hdr.cmd_size as usize..)                                // :734
        .ok_or(RutabagaError::InvalidCommandSize(hdr.cmd_size as usize))?;
}
```

`cmd_size` is only compared against exact sizes for `INIT`; for every other command a size of 0 leaves `commands` unchanged. `GET_IMAGE_REQUIREMENTS` adds a requirements item to the context's table on every pass, `SEND` sends the same message to the compositor again and again, `WRITE` writes to the same pipe. The vring worker never returns, so the guest's GPU device also stops.

## Result (build host, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on)

`poc/xdomain.rs` drives the server's `Renderer` with one `SUBMIT_3D` buffer and a 5 s watchdog. `../evidence/xdomain-pinned-stock-vs-fixed.log`, `../evidence/third-arm-revert.log`:

| Command | Stock 0.1.85 | Fix | Fix reverted |
|---|---|---|---|
| `POLL`, `cmd_size=0` | still running after 5 s, +4.99 s CPU | `Err(InvalidCommandSize(0))` at once | still running after 5 s, +5.00 s CPU |
| `GET_IMAGE_REQUIREMENTS`, `cmd_size=0` | still running after 5 s, RSS 4.5 MB -> 3.7 GB | `Err(InvalidCommandSize(0))` | still running, RSS 4.5 MB -> 3.4 GB |
| control: `GET_IMAGE_REQUIREMENTS`, `cmd_size=24` | returns `Ok` at once | returns `Ok` | |

Target 1 found it independently: 23+4+3 of the 30 stock timeouts in stage A1 and 23+9+3+2 of 54 in A2 hang at `context.rs:643/646/734` (`../fuzzing/A1-hangs.txt`, `A2-hangs.txt`); reproducer `poc/t1-rutabaga-cmdsize0-hang.bin` (528 B) hangs stock and runs in 6 ms with the fix (`../evidence/replay-stock-vs-fixed.log`).

## Fix

`patch/0001-cross_domain-reject-a-command-smaller-than-its-heade.patch` (+6 lines): reject a command whose `cmd_size` is smaller than the header. Applies to 0.1.85 and, with `git apply --check`, to upstream main 5b1daf8. Must keep working: all well-formed commands (the control run; 2 h+ of stage B fuzzing on the fixed build reached `INIT`, `GET_IMAGE_REQUIREMENTS`, `SEND`, `POLL`, `READ`/`WRITE` paths without new artifacts).

Remaining hardening, not fixed here: even with valid sizes, the requirements table has no limit, so a guest can still grow it slowly with many valid `GET_IMAGE_REQUIREMENTS` commands.

## Duplicate check (14 Dec 2026)

Not in tracker submissions, advisories, proofs or the judge queue. magma-gpu/rutabaga_gfx: no issue or PR mentions it (searches for `cmd_size`, `initialize`; hits are unrelated PRs #81, #105, #88, #50). google/crosvm: no hits.

## Recommendation

An upstream issue with this patch at magma-gpu/rutabaga_gfx, framed as a guest-triggerable hang and memory growth in the host process (`[bug:...]`, priority for the judge). Qubes is not affected until the device ships.
