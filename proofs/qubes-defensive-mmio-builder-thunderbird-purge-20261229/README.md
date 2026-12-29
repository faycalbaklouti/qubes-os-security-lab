# Defensive patches for four Qubes OS components

Four small patches, each with a separate test that fails on the base and passes with the fix. They fix a wrong MMIO write offset in a downstream Xen patch and unsigned packages accepted from the Qubes Arch Linux repositories. They also fix attachments opened in a disposable without `--view-only`, and `qvm-template purge` removing qubes that use other templates.

Nothing here was sent to the upstream projects. The patches are written for maintainers to take or leave, and they stay in this tracker until someone asks for them.

| # | Component | Base | What changes | Reach |
|---|---|---|---|---|
| 1 | `qubes-vmm-xen` | `v4.19.6-10` (`release4.3`) | Patch 0301 writes sub-page MMIO at the requested offset | Only with the Xen USB3 debug console (`dbgp=xhci`) shared with a qube, which Xen documents as not security supported |
| 2 | `qubes-builderv2` | `main` | The Qubes repositories in the Arch Linux `pacman.conf` require signed packages | Arch Linux template and package builds that use the Qubes repositories |
| 3 | `qubes-app-thunderbird` | `main` | Attachments open in the disposable with `--view-only` | Every attachment opened in a disposable |
| 4 | `qubes-core-admin-client` | `main` | `qvm-template purge` follows only qubes based on the template | Anyone who purges a template that has a network qube based on it |

## 1. Sub-page MMIO write offset (`qubes-vmm-xen`)

Patch 0301 lets Xen mark only part of an MMIO page read-only and emulates writes to the rest. `subpage_mmio_write_emulate()` mapped the whole page but wrote at its start, not at the offset the guest used. A write to the writable part of the page landed at offset 0, which can be the read-only part. An aligned 16-byte store (an SSE move) also hit `ASSERT_UNREACHABLE()` on a debug build.

The fix adds the offset to the mapped address and ignores wider stores with the existing warning. The patch changes only 0301. On `main` that patch is gone, because Xen 4.22 has the upstream version, and upstream Xen already adds the offset and ignores unsupported sizes.

Files: `01-qubes-vmm-xen-subpage-ro-mmio-offset.patch`, `test_subpage_mmio.c`

## 2. Signed packages from the Qubes Arch repositories (`qubes-builderv2`)

The `pacman.conf` template gave the two remote Qubes repositories no `SigLevel`. pacman then used its own default, `Optional TrustedOnly`, and accepted packages without a signature. The three Arch Linux repositories already require signatures.

The fix sets `SigLevel = Required DatabaseOptional` on both Qubes stanzas. The builder already adds and locally signs the Qubes repository key in the chroot (`add-qubes-repository-key`), so signed packages still install. The local builder repository keeps `Optional TrustAll`, because the builder creates it from packages it just built.

Files: `02a-qubes-builderv2-arch-siglevel-fix.patch`, `02b-qubes-builderv2-arch-siglevel-test.patch`

## 3. View-only attachments (`qubes-app-thunderbird`)

The native host started `qvm-open-in-dvm` without `--view-only`. The disposable could then send an edited copy back into the temporary directory of the app qube, where the host deleted it right after. Edits were lost without a message.

The fix adds `--view-only`. `qvm-open-in-dvm` in `qubes-core-agent-linux` accepts the option before the file name. The test starts the host with a fake command and checks the command line, and also checks that `send-to-vm` does not get the option.

Files: `03a-qubes-app-thunderbird-view-only-fix.patch`, `03b-qubes-app-thunderbird-view-only-test.patch`

## 4. `qvm-template purge` (`qubes-core-admin-client`)

`purge` followed every property that refers to a removed qube, such as `netvm` and `default_dispvm`. Purging an old template removed the network qube based on it, then every qube that used that network qube, even when those qubes were based on other templates. With `--yes` there was no list to read first.

The fix follows only the `template` property. A qube that is not purged but still uses a removed qube is left unchanged, and `qvm-remove` reports it as in use. The first commit also updates the older purge test, which followed `netvm` and `default_template` references. It now follows `template` references. The second commit adds `test_215`, which purges a template with a network qube based on it and checks that a qube on another template is not touched.

Files: `04a-qubes-core-admin-client-template-purge-fix.patch`, `04b-qubes-core-admin-client-template-purge-test.patch`

<details><summary><strong>Testing and verification</strong></summary>

Every check ran on the pinned bases in `trees.json`, with GCC 13.3, Python 3.12, pytest 7.4 and pylint 4.2. Each patch series was also replayed with `git am` on a clean checkout of its base and gave the same tree as the worktree. The full output is in `verification.log` and `verify.sh` runs it again, with `REPOS_DIR` pointing at the four checkouts and `XEN_BASE` at the patched Xen tree.

| # | Before the fix | After the fix |
|---|---|---|
| 1 | `test_subpage_mmio.c` built with `-Wall -Wextra -Werror -fsanitize=address,undefined` fails 37 checks | All checks pass |
| 2 | 2 tests fail, the Qubes stanzas have no `SigLevel` | 2 tests pass, `tests/test_functions.py` still passes (26 tests) |
| 3 | 1 test fails, `--view-only` is missing | 2 tests pass |
| 4 | `test_215` fails, the walk tries to change the unrelated qube | 127 tests pass (2 skipped), pylint 10.00/10 |

The Xen test does not copy the function. It extracts `subpage_mmio_write_emulate()` from the patch text before and after the fix, so it compiles the code the patch adds, with mock write helpers and a fake page that AddressSanitizer watches. Both versions of patch 0301 also apply to a pristine Xen 4.19.6 tree with patch 0300.

pylint needed `sphinx` and `pytest-asyncio` in a scratch virtual environment, because the environment lacks them. Without them it reports six import errors in files this change does not touch.

Not tested here:

- Nothing was built into Xen or booted, so patch 1 is checked only as extracted C.
- No Arch Linux template was built with patch 2. The tests render the template and read the result.
- Patch 3 was not run in Thunderbird on a Qubes OS system.
- Patch 4 ran against the unit test fixtures, not a live `qubesd`. A surviving qube that uses a purged qube now makes `qvm-remove` stop with its "in use" message. Qubes handled earlier in the same run may already have moved to the dummy template.
- Related and left alone: with `qvm-open-in-dvm` taking one file name, opening several attachments at once through patch 3 still fails as it did before.

<details><summary>Decisive lines</summary>

```
--- prefix function
FAIL: 8 byte write at 0x40 did not land at 0x40
FAIL: 8 byte write at 0x40 changed the read only bytes
FAIL: 16 byte store reached ASSERT_UNREACHABLE
37 check(s) failed
--- postfix function
all checks passed

2 failed, 20 deselected in 0.27s       (patch 2 test, before)
2 passed, 20 deselected in 0.28s       (patch 2 test, after)

FAILED (failures=1)                    (patch 3 test, before)
OK                                     (patch 3 test, after)

AssertionError: Unexpected call ('vm3', 'admin.vm.property.Set', 'netvm', b'dummy-1')   (patch 4 test, before)
Ran 127 tests in 0.101s
OK (skipped=2)                         (patch 4, after)
Your code has been rated at 10.00/10
```

</details>

</details>

## Apply

```
git am 01-qubes-vmm-xen-subpage-ro-mmio-offset.patch                  # in qubes-vmm-xen at v4.19.6-10
git am 02a-*.patch 02b-*.patch                                       # in qubes-builderv2
git am 03a-*.patch 03b-*.patch                                       # in qubes-app-thunderbird
git am 04a-*.patch 04b-*.patch                                       # in qubes-core-admin-client
```

The commits are unsigned and carry no `Signed-off-by`. A person has to review them, sign them and decide where they go.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Reading the findings, writing the patches and tests, running the checks | `claude-sonnet-5-5` |
| Commit messages and this page | `claude-sonnet-5-5` |
| Review of all seven patches, the tests and this page, by a model of another family | `gemini-4-carbon` |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, tests and this page and ran the checks above, Gemini 4 Carbon reviewed all of it, and no person has yet.
