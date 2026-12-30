# Defensive patches for five Qubes OS components

Eleven small patches fix a stack leak, a stale cache mapping, a clamping gap in the Wayland proxy, a worker thread leak and two input checks in five Qubes OS components. Every new test fails on the base and passes with the fix.

Nothing here was sent to the upstream projects. The patches are written for maintainers to take or leave, and they stay in this tracker until someone asks for them.

| # | Component | Base | What changes | Reach |
|---|---|---|---|---|
| 1 | `qubes-gui-agent-xen-hvm-stubdom` | `main` (4.4.0) | The window hints message is zeroed before it is sent | Every Linux stubdomain with the Qubes GUI agent. The reader is the qube's own GUI daemon |
| 2 | `qubes-vmm-xen-stubdom-linux` | `main` (4.4.0, QEMU 11.1.3) | A map cache invalidate also unmaps the cached entries that sit behind the first one of a bucket | The QEMU of `main` only. `release4.3` does not carry the patch |
| 3 | `qubes-virtgpu-host` and `qubes-vhost-frontend` | `main` and `xenbus` | A tiny viewport source keeps a size of one pixel, and the status register resets the device | Technical preview of R4.4. Neither is used by default |
| 4 | `qubes-core-admin` | `main` | Features are checked before they are stored, and the preload delay has to be finite | Every dom0. Needs a caller that may set features |

## 1. Window hints message (`qubes-gui-agent-xen-hvm-stubdom`)

`send_wmhints()` fills the flags and the minimum and maximum sizes of `struct msg_window_hints`. The other four fields, the size increments and the base size, were sent as they were on the stack. Each resize therefore put 16 bytes of stubdomain stack memory on the vchan to the GUI daemon. The fix initializes the struct at its declaration.

The leak runs from the stubdomain to a more trusted daemon, and the stubdomain is the device model of the guest. No security impact is shown here. The patch removes a read of uninitialized memory.

Files: `01-qubes-gui-agent-xen-hvm-stubdom-zero-wmhints.patch`, `test_stubdom_wmhints.c`

## 2. Map cache of the DMA mappings (`qubes-vmm-xen-stubdom-linux`)

The repository carries a QEMU patch, `0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch`, that keeps a released DMA mapping in the map cache. QEMU drops its cached mappings when it gets an invalidate request. `xen_invalidate_map_cache_single()` only looked at the first entry of each bucket. Buckets that share a slot are chained, and the entries behind the first one stayed mapped. A later DMA request for such an address was answered from the old mapping.

The fix changes the quilt patch itself. The invalidate now walks the whole chain, unmaps every entry that is not locked and frees the chained ones. The patch keeps its author and sign-off line and gets one paragraph that starts with `Qubes:`. The changed quilt patch applies to QEMU 11.1.3 with `patch -p1 -F0`, and the hunk counts of both patch files match.

The draft pull request about the IGD check (`qubes-vmm-xen-stubdom-linux#79`) adds a new patch for `xen_igd.h`. It does not touch `0003`, so the two changes do not overlap.

The stale read is shown with the real map cache code and a mock of the Xen mapping calls. It is not shown on Xen. The stubdomain reads memory of its own guest, so this is a correctness fix with no security impact shown.

Files: `02-qubes-vmm-xen-stubdom-linux-dma-cache-chained-buckets.patch`, `test_qemu_dma_cache.c`, `check_hunk_counts.py`, `extract_c.py`

## 3. Wayland proxy and vhost frontend (`qubes-virtgpu-host`, `qubes-vhost-frontend`)

### Viewport source

A client can set a `wp_viewport` source below half a pixel, for example 0.25 by 0.25. The proxy rounded it to the nearest integer and tracked the surface as 0 by 0. `reclamp_tree()` and `clamp_position()` skip the clamping of subsurfaces when the main surface has no size. A subsurface could then sit anywhere and push the frame borders of the window off the screen. Those borders tell the user which qube a window belongs to. The fix rounds the source size up, so a source that is not empty keeps at least one pixel.

The tests run the real `handle_set_source()` and `clamp_position()` of `wl-secproxy`. Before the fix a subsurface at x = 100000 stays at 100000. After it the position is held within the margin of the main surface.

Files: `03a-qubes-virtgpu-host-viewport-clamp.patch`, `03c-qubes-virtgpu-host-viewport-clamp-test.patch`

### Status register

The status register of the MMIO device only stored the value. A guest that wrote 0 did not reset the device. Each activation of the queues also replaced the kill eventfd of the earlier one without signalling it. The worker thread of every earlier activation kept waiting, together with its two descriptors, in the one dom0 daemon. A guest could repeat that by turning its queues off and on.

The fix has two parts. A write of 0 now resets the vhost-user device and the MMIO state, as the virtio specification asks. `activate()` resets the device first, so an earlier worker is always stopped. The activation test runs the real `VhostUserDevice` against a stand-in vhost-user backend. The write of 0 itself needs a Xen guest, and only the state reset behind it is tested.

Files: `03b-qubes-vhost-frontend-status-reset.patch`, `03d-qubes-vhost-frontend-activation-test.patch`, `03e-qubes-vhost-frontend-mmio-reset-test.patch`

## 4. Features and preload delay (`qubes-core-admin`)

### Check before storing

`CustomPersist` and `VMConfig` checked the key and value of a feature in the `domain-feature-set` handler. That event fires after the feature is stored. A rejected value therefore stayed in `vm.features`. The next save wrote it out. The next start then failed in `domain-qdb-create`, or exported a name that the set had refused. `ServicesExtension` already checks in `domain-feature-pre-set`. The fix does the same for the two extensions and leaves only the QubesDB write in the `domain-feature-set` handlers.

The six existing tests that expect a rejection now call the pre-set handler. The new tests set the features on a real `Features` object with the extension hooked up, so the order of the events decides.

Files: `04a-1-qubes-core-admin-feature-validation-before-store.patch`, `04b-1-qubes-core-admin-feature-validation-tests.patch`

### Finite preload delay

`float()` accepts `inf` and `nan`, so both validators of `preload-dispvm-delay` stored them. The preload handler passes the delay to `asyncio.sleep()`, which never returns for either value. One feature value on a disposable template or on dom0 stopped the preload of disposables. The fix refuses values that are not finite in the `AdminVM` and in the disposable template validators. Negative values stay valid, as the existing tests require.

Files: `04a-2-qubes-core-admin-preload-delay-finite.patch`, `04b-2-qubes-core-admin-preload-delay-tests.patch`

<details><summary><strong>Testing and verification</strong></summary>

`verify.sh` applies the patches of this directory to scratch worktrees at the pinned bases of `trees.json` and runs every check before and after. The trees it builds match the ones in `trees.json`. The full output is in `verification.log`. Every run prints whether it ended as expected, and the script exits 0 only when all of them did.

| # | Before the fix | After the fix |
|---|---|---|
| 1 | `test_stubdom_wmhints.c` fails in 4 of 4 runs. The last four fields carry the stack pattern | All 4 runs pass. The four fields are 0 |
| 2 | `test_qemu_dma_cache.c` fails 7 of 13 checks. An unmapped chained address still reads the old guest byte, and 1 or 2 mappings stay live | All 13 checks pass. The ASan and UBSan build is clean |
| 3 | 2 of 4 viewport tests fail, and the activation test fails with `WouldBlock` on the old kill eventfd | 4 of 4 and 2 of 2 tests pass. `cargo fmt` is clean and `cargo clippy` shows the same findings as the base |
| 4 | 4 of 6 new tests fail. The two that check accepted values pass | 6 of 6 pass, and 79 tests of the touched modules pass. `black -l80` is clean and `pylint` rates 10.00/10 |

Normal use still works. The tests of the accepted values pass before and after, and the touched `qubes-core-admin` test modules pass in full.

The style check of this page warns about seven sentences with several code names. They list the files, handlers and features that the patches change, and plain words would hide which ones. `style-check.log` has the output for this page, every commit message and every tree.

Not tested here:

- Nothing ran on Xen or on a Qubes OS system. No stubdomain was built or booted. Items 1 and 2 run the real function texts of the source files in a small program, with the Xen calls replaced by mocks.
- No Wayland compositor and no guest were used for item 3. The write of 0 to the status register was not run, and the number of leaked descriptors was not counted. The test checks that the old worker is told to stop.
- `mypy` of `qubes-core-admin` did not run. `rustfmt` ran on the stable channel, which ignores the unstable options of `rustfmt.toml`.
- `qubes-vhost-frontend` and `qubes-virtgpu-host` have no CI. `cargo clippy` reports findings on their base, and the patches add none.
- The shape check warns about the size of the Rust changes, because it counts the inline test modules as code. It also warns that the test of `XenMmio` repeats the struct literal of `XenMmio::new()`, which cannot run without Xen.
- For `qubes-core-admin` the shape check warns that the tests are longer than the fixes and that 9 test lines were removed. The fixes are a few lines each. The removed lines are the six calls of the rejection tests, which now call the pre-set handler.

<details><summary>Decisive lines</summary>

```
FAIL: stack pattern 0xca, width_inc=0xcacacaca height_inc=0xcacacaca base_width=0xcacacaca base_height=0xcacacaca   (item 1 base)
PASS: stack pattern 0xca, width_inc=0x00000000 height_inc=0x00000000 base_width=0x00000000 base_height=0x00000000   (item 1 after)

FAIL: chained address reads fresh guest memory (got 0x11, want 0x22)   (item 2 base)
PASS: chained address reads fresh guest memory (got 0x22, want 0x22)   (item 2 after)

  left: Some((0, 0))   (item 3 viewport, base)
x = 100000   (item 3 subsurface position, base)
test xdg::tests::viewport_source_below_half_a_pixel_keeps_a_nonzero_size ... ok   (item 3 after)

called `Result::unwrap()` on an `Err` value: Os { code: 11, kind: WouldBlock, message: "Resource temporarily unavailable" }   (item 3 status, base)
test vhost_user_frontend::tests::activating_again_stops_the_worker_of_the_earlier_activation ... ok   (item 3 status, after)

FAILED qubes/tests/ext_custom_persist.py::TC_40_CustomPersist::test_016_rejected_feature_is_not_stored   (item 4 base)
FAILED qubes/tests/ext_vm_config.py::TC_20_VmConfig::test_003_rejected_feature_is_not_stored   (item 4 base)
FAILED qubes/tests/vm/adminvm.py::TC_00_AdminVM::test_803_preload_set_delay   (item 4 base)
6 passed   (item 4 after)
```

</details>

</details>

## Behavior changes to know about

- A rejected `custom-persist.*` or `vm-config.*` feature now leaves nothing in `vm.features`. Code that calls `on_domain_feature_set()` of either extension and expects an exception has to call `on_domain_feature_pre_set()`.
- `preload-dispvm-delay` refuses `inf`, `-inf` and `nan`.
- The vhost frontend resets the device when the guest writes 0 to the status register, as the virtio specification asks. The guest negotiates the features and the queues again.
- A viewport source of a few pixels can be up to one pixel larger in the size the proxy tracks.

## Left out

The same reviews found other defects that these patches do not fix:

- `send_wmname()` in `qubes-gui.c` copies at most 127 bytes into a 128-byte field, and the last byte looks unset. It was not tested.
- `get_dom_size()` in the vhost frontend subtracts 4 from the page count of the guest, which wraps for a guest with fewer than four pages.
- The viewport destination can also be 0, which gives a zero size too. The host compositor refuses a destination of 0, and that was not tested here.
- The cross-domain channel and the other parts of the Wayland proxy from the same reviews have their own findings.
- `preload-dispvm-delay` still accepts negative values.

## Apply

```
git am 01-*.patch                                  # in qubes-gui-agent-xen-hvm-stubdom at 9c7c0302c40b
git am 02-*.patch                                  # in qubes-vmm-xen-stubdom-linux at 33cfacfd50a1
git am 03a-*.patch 03c-*.patch                     # in qubes-virtgpu-host at 4a3912078bbf
git am 03b-*.patch 03d-*.patch 03e-*.patch         # in qubes-vhost-frontend at 66b7e6dffc3a
git am 04a-1-*.patch 04a-2-*.patch 04b-1-*.patch 04b-2-*.patch   # in qubes-core-admin at 8e45f31d198d
```

The commits are unsigned and carry no `Signed-off-by`. A person has to review them, sign them and decide where they go. The edit of the quilt patch in item 2 keeps the sign-off of its original author.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the problems and the first test programs | Gemini 4 Neon and Gemini 4 Carbon, in an earlier audit |
| Reading the code, writing the patches, tests and check scripts, running the checks | `claude-sonnet-5-5` |
| Commit messages and this page | `claude-sonnet-5-5` |
| Review of the patches, tests and this page by another model family | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |
| Fixes of what that review found in the two test patches and this page | `claude-sonnet-5-5` |

No person has reviewed these patches yet.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote, checked and fixed it, Gemini 4 Carbon reviewed it, and no person has.
