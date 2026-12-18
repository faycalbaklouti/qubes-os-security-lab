# vm-memory lazy-grant tests behind rust-vmm/rust-vmm#221

[rust-vmm/rust-vmm#221](https://github.com/rust-vmm/rust-vmm/issues/221) links these runs. vm-memory ran natively and under Miri with mocked Xen ioctls. Nothing ran on Xen. Without the fix, the new `test_lazy_grant_*` tests crash with `SIGSEGV`, fail their assertions, or hit undefined behaviour under Miri. With the v2 fix they pass, and so do the vm-memory and virtio-queue test suites.

The live run on real Xen grant pages, on bare-metal Qubes OS 4.3.2, is on [QubesOS__rust-vmm__1](../QubesOS__rust-vmm__1/README.md). The issue identifies main `e2a837d` as the tested base, and the logs don't name a commit.

## Without the fix

- [`pre-miri-slice-copy.log`](pre-miri-slice-copy.log) (6182 bytes): Miri stops `test_lazy_grant_slice_copy` with `Undefined Behavior`, pointer arithmetic on a null pointer.
- [`pre-native-slice-copy-segv.log`](pre-native-slice-copy-segv.log) (2956 bytes): `test_lazy_grant_slice_copy` is killed by `SIGSEGV`.
- [`pre-native-atomic-segv.log`](pre-native-atomic-segv.log) (2959 bytes): `test_lazy_grant_atomic_access` is killed by `SIGSEGV`.
- [`pre-native-array-guard.log`](pre-native-array-guard.log) (3512 bytes): `test_lazy_grant_array_guard_uses_byte_length` fails (`left: 1024`, `right: 8192`).
- [`pre-native-unguarded-refs.log`](pre-native-unguarded-refs.log) (3319 bytes): `test_lazy_grant_rejects_unguarded_references` fails, because `get_atomic_ref` doesn't return an error.

## With the v2 fix

- [`post-v2-miri.log`](post-v2-miri.log) (5554 bytes): under Miri, all 7 `test_lazy_grant_*` tests pass.
- [`post-v2-vm-memory-all-features.log`](post-v2-vm-memory-all-features.log) (14029 bytes): vm-memory with all features, 143 tests and 36 doc-tests pass.
- [`post-v2-vm-memory-no-default.log`](post-v2-vm-memory-no-default.log) (8288 bytes): vm-memory without default features, 82 tests and 34 doc-tests pass.
- [`post-v2-virtio-queue.log`](post-v2-virtio-queue.log) (16868 bytes): virtio-queue with vm-memory, 54 and 125 tests and 4 and 36 doc-tests pass.
- [`post-v2-clippy-clean.log`](post-v2-clippy-clean.log) (4177 bytes): `cargo clippy` prints warnings only, no errors.

The logs are copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced. Paths under `/srv/` in them are the lab's scratch directories.

<!-- models: rust-vmm/rust-vmm#221 -->
## Models used for each step of rust-vmm/rust-vmm#221

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | Claude Opus 5.5 (mocked and live runs) |
| review | earlier: unknown; council (this lane): plan, cut and reader critiques by GPT 6.3 Astra (openai/gpt-6.3-astra), rounds recorded in council_record |
| text | Claude Fable 5.1 (prose_writer.py, clean context, writer gate: Fable 5.2 constrained) wrote the draft; Claude Opus 5.5 (this lane) wrote the fact sheet and made the edits after the writer and after the cut, recorded in RESPONSES.md |
| kind judgement | [bug:mid] kept from the original filing; confirmed as a bug by the round-1 critic GPT 6.3 Astra (no security boundary claim) |
<!-- /models: rust-vmm/rust-vmm#221 -->

Models used: test runs by a model that no record names, publication of the logs by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
