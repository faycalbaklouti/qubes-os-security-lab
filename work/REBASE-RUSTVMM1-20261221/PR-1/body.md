With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, a lazy region has no host mapping, so its slices carry a placeholder address (null plus the offset). `PtrGuard` maps the grant pages on each access. Operations that skip the guard or pass the wrong length crash the backend with SIGSEGV on first use. The affected operations are slice-to-slice copies, atomic loads and stores (used for virtio queue indexes), copying a `u64` array across a page, and overlapping copies within the region. An empty slice at a page boundary panics. `get_host_address()` returns the placeholder, which looks valid and faults when used.

Copies and atomic loads and stores now map their pages through the existing guard. Array guards are sized in bytes, and an empty access maps nothing. Overlapping copies within one lazy region use a temporary buffer because the two mappings are separate. `get_atomic_ref()`, `aligned_as_ref()` and `aligned_as_mut()` return an `Unsupported` I/O error for lazy memory, because the reference would outlive the mapping. `get_host_address()` returns `HostAddressNotAvailable`. Ordinary mappings behave as before.

The same code is in rust-vmm main.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 (Xen 4.19.6), with one probe process per case: a Fedora 44 qube exported 16 grant pages through `/dev/xen/gntalloc`, and dom0 mapped them with the lazy grant mapping. Stock `os-handle` and this branch with the fixes reverted fail every case above, but on this branch all cases complete and the guest sees the written bytes. Reading guest memory and `write_obj`/`read_obj` across pages work the same on all builds. All six new unit tests fail on the base and pass here. Each commit passes `cargo test -p vm-memory --all-features`. Qubes OS 4.3.2 has no vhost-user Xen-grant frontend, so I couldn't test a real vhost-user device backend. The PR stays a draft. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__rust-vmm__1__rework/README.md.

</details>

<details><summary>Before (stock os-handle)</summary>

```
[stock    copy_out          ] SIGSEGV
[stock    host_address      ] exit 0  | get_host_address(0x100) -> Ok(0x100)
[stock    atomic            ] SIGSEGV
[stock    array_cross_page  ] SIGSEGV
    guest memory at 0xff0, 32 bytes: 4444333322221111888877776666555500000000000000000000000000000000
[stock    empty_page_aligned] panic   | ... called `Result::unwrap()` on an `Err` value: Mmap(Os { code: 22, kind: InvalidInput, ...
[stock    overlap_copy      ] SIGSEGV
```

</details>

<details><summary>After (this branch)</summary>

```
[branch   copy_out          ] exit 0  | copy_to_volatile_slice into a local buffer: GUEST_GRANT_MAGIC_FROM_TEST_QUBE
[branch   host_address      ] exit 0  | get_host_address(0x100) -> Err(HostAddressNotAvailable)
[branch   atomic            ] exit 0  | atomic store/load at 0x200 -> 0xfeedbeef
    guest memory at 0x200, 4 bytes: efbeedfe
[branch   array_cross_page  ] exit 0  | u64 array at 0xff0 (crosses a page): [1111222233334444, 5555666677778888, 9999aaaabbbbcccc, ddddeeeeffff0001]
    guest memory at 0xff0, 32 bytes: 44443333222211118888777766665555ccccbbbbaaaa99990100ffffeeeedddd
[branch   empty_page_aligned] exit 0  | empty slice at 0x1000: ptr_guard().len() -> 0
[branch   overlap_copy      ] exit 0  | 16 KiB copy shifted by +16 bytes within the region: mismatches=0/16384
```

</details>

<details><summary>Regression (normal use, all three builds)</summary>

```
[stock    read_magic        ] exit 0  | guest magic: GUEST_GRANT_MAGIC_FROM_TEST_QUBE
[branch   write_obj         ] exit 0  | write_obj/read_obj across pages: [1000000000000000, 1000000000000001, 1000000000000002, 1000000000000003]
```

</details>

<details><summary>Unit tests (cargo test -p vm-memory --features xen,backend-bitmap)</summary>

```
base + tests commit: all 6 new tests fail (SIGSEGV, panic or assertion)
branch:              test result: ok. 130 passed; 0 failed
```

</details>

Related to rust-vmm/rust-vmm#221

Written with AI assistance: AI models found the bugs, wrote the patch, the tests and this text, and ran the unit and live tests, with no step checked by hand (models: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra).
