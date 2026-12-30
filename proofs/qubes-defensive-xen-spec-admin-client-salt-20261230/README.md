# Defensive patches for four more Qubes OS components

Fifteen small patches fix packaging and client bugs in the Xen spec, the Admin API client, the Salt top file module and the Thunderbird package. Every new test or check fails on the base and passes with the fix.

Nothing here was sent to the upstream projects. The patches are written for maintainers to take or leave, and they stay in this tracker until someone asks for them.

| # | Component | Base | What changes | Reach |
|---|---|---|---|---|
| 1 | `qubes-vmm-xen` | `v4.19.6-10` (`release4.3`) | The Qubes configure flags apply, and the release hypervisor builds without `CONFIG_SCRUB_DEBUG` | Every dom0 Xen build. The scrub check only fires with `bootscrub=on` |
| 2 | `qubes-core-admin-client` | `main` | Device ids keep `_` padding, port 65536 is refused, a pool flag of `False` reads as false, the object cache refreshes without a `RuntimeError` | Anyone with a USB serial padded with `_`, a firewall rule typo, or a removed pool or label |
| 3 | `qubes-mgmt-salt-base-topd` | `main` | Top files render with an explicit environment, states and pillars get separate renderers, merging keeps the order and refuses mixed match types | dom0 Salt runs that use `top.*` |
| 4 | `qubes-app-thunderbird` | `main` | The package installs under `/usr/lib64/mozilla` | Fedora templates with `thunderbird-qubes` |

## 1. Xen spec and hypervisor config (`qubes-vmm-xen`)

`xen.spec.in` ran `./configure` first. It then added the Qubes flags to `CONFIG_EXTRA` and ran `autoreconf -i`, but nothing ran `configure` again. So `--disable-pvshim`, `--disable-rombios` and the `qemu-system-x86_64` path never applied, and the `configure.ac` changes from the patches were not used. The fix moves the Qubes block above `./configure`. The last `--with-system-qemu` on the command line wins, so the x86_64 path replaces `qemu-system-i386`. `--with-system-ipxe` still takes precedence over `--disable-ipxe`, so the iPXE path does not change. The build now skips `xen-shim`, so the file list drops it.

The release `config` also set `CONFIG_SCRUB_DEBUG=y` with `CONFIG_DEBUG` off. With `bootscrub=on` Xen turns the check on at boot, and a page dirtied after scrubbing stops the hypervisor in `BUG_ON()`. The second patch turns it off. The debug hypervisor keeps it, because the spec now appends `CONFIG_SCRUB_DEBUG=y` next to `CONFIG_DEBUG=y`.

Files: `01a-qubes-vmm-xen-spec-configure-order.patch`, `01b-qubes-vmm-xen-disable-scrub-debug.patch`, `check_xen.sh`

## 2. Admin client (`qubes-core-admin-client`)

Four independent bugs, each with its own fix and test commit.

- **Device ids.** `VirtualDevice` parsing turned every run of seven `_` back into `?******`, and it did so in the whole device id. USB serial numbers are padded with `_`. Such a device therefore got a wrong id and showed as an unknown device. The fix undoes the substitution only in the interfaces, the last part of the id.
- **Port 65536.** `DstPorts` accepted 65536, one above the highest port.
- **Pool flag.** `Pool.ephemeral_volatile` ran `bool()` on the string `False`, which is true. It now compares with `'True'`.
- **Cache refresh.** `refresh_cache()` deleted objects from the dictionary it was looping over. It raised `RuntimeError` after a pool or label went away. It now loops over a copy.

Files: the fixes are `02a-1` to `02a-4`. The tests are `02b-1` to `02b-4`.

## 3. Salt top files (`qubes-mgmt-salt-base-topd`)

- **Explicit environment.** With `environment` or `pillarenv` set, `render_top()` stored the rendered top file where a list belongs. `merge_tops()` then looped over its keys and failed with `AttributeError`. It now appends.
- **Renderer cache.** `get_renderers()` kept the first renderers it built, whatever `pillar` was. It now caches one set for states and one for pillars.
- **Merging.** `merge_tops()` collected states in a set, so their order changed between runs. It also merged a nodegroup target into a glob target with the same name, so the states ran on the wrong minions. It now keeps the order of the top files and raises `SaltRenderError` that names the target when the match types differ. A target without a `match` entry counts as `glob`.

The tests are new in `tests/test_topd.py` and run against a real Salt.

Files: the fixes are `03a-1` to `03a-3`. The tests are in `03b-qubes-mgmt-salt-base-topd-tests.patch`.

## 4. Thunderbird package (`qubes-app-thunderbird`)

The spec put the extension and the native messaging manifest under `%{_libdir}` but marked the package `noarch`. On Fedora 41 RPM expands `%{_libdir}` to `/usr/lib` for `noarch`, while the 64-bit Thunderbird reads `/usr/lib64/mozilla`. Thunderbird found neither file, so the menu entries were missing. The fix drops `BuildArch: noarch` and turns off the empty debuginfo package. The RPM is now built for `x86_64`.

The result depends on the RPM version. RPM 4.18 expands the same spec to `/usr/lib64`, and RPM 4.20 on Fedora 41 expands it to `/usr/lib`. The check therefore builds in a Fedora 41 container.

Files: `04-qubes-app-thunderbird-spec-libdir.patch`, `check_thunderbird.sh`

<details><summary><strong>Testing and verification</strong></summary>

`verify.sh` applies the patches from this directory to scratch worktrees at the pinned bases in `trees.json` and runs every check. The trees it builds match the ones in `trees.json`. The full output is in `verification.log`. The inputs of `verify.sh` are described at the top of the script.

| # | Before the fix | After the fix |
|---|---|---|
| 1 | `check_xen.sh`: 8 checks fail, for example `autoreconf` runs after `./configure`, `CONFIG_PV_SHIM := y` and `QEMU_XEN_PATH` is `qemu-system-i386` | All checks pass. The real `./configure` from Xen 4.19.6 gets `CONFIG_PV_SHIM := n`, and the debug config still resolves with `CONFIG_SCRUB_DEBUG=y` |
| 2 | 7 new tests fail: 6 assertion failures and the `RuntimeError` | 7 pass. 221 tests of the touched modules pass, pylint rates 10.00/10 |
| 3 | 6 new tests fail with `PYTHONHASHSEED` 1, 2 and 3 | 6 pass with the same three seeds |
| 4 | The Fedora 41 build gives a `noarch` RPM under `/usr/lib/mozilla` | The build gives an `x86_64` RPM under `/usr/lib64/mozilla`. The `thunderbird` package owns `/usr/lib64/mozilla/extensions/{3550f703-...}` |

The state order test uses 20 states, so a set gives the right order only by a 1 in 20 factorial chance. The tests need no sleeps and no timing.

Style warnings from `style-check.log` that need a sentence:

- The `qubes-mgmt-salt-base-topd` fixes change 35 lines of code, over the 30 line mark. They are three separate commits, one per bug.
- In `qubes-core-admin-client` the tests are longer than the fixes because each fix is one line. The two removed test lines widen the import in `tests/devices.py`.

Not tested here:

- No Xen hypervisor or tools were built, and nothing was booted. Item 1 is checked as the rendered `%build` commands, the real `./configure` and the real Kconfig run.
- Nothing ran on a live Qubes OS system. Item 3 ran against Salt 3008.7 from PyPI, not the Salt of a dom0.
- Thunderbird was not started. The menu entries are inferred from the install paths.
- 10 tests in `qubesadmin/tests/app.py` (the `clone` tests) fail on the base and with the patches. They are not related to this change.
- The container ran under `podman`, which the `docker` command here points to.

<details><summary>Decisive lines</summary>

```
FAIL: autoreconf runs before ./configure                (xen base)
FAIL: Tools.mk has CONFIG_PV_SHIM := n                  (xen base)
PASS: autoreconf runs before ./configure                (xen after 01a)
PASS: release hypervisor config resolves with CONFIG_SCRUB_DEBUG off   (xen after 01b)

AssertionError: '1234:5678:SN?******:u030101' != '1234:5678:SN_______:u030101'   (admin client base)
RuntimeError: dictionary changed size during iteration                           (admin client base)
FAILED (failures=6, errors=1)    Ran 7 tests                                      (admin client base)
OK    Ran 7 tests                                                                 (admin client after)
Your code has been rated at 10.00/10

AssertionError: Lists differ: [{'match': 'nodegroup'}, 'state_b', 'state_a'] ...  (topd base)
FAILED (failures=6)                                                               (topd base)
OK    Ran 6 tests                                                                 (topd after)

package: thunderbird-qubes-3.0.0-1.fc41.noarch.rpm
/usr/lib/mozilla/native-messaging-hosts/qubes.attachments.json                    (thunderbird base)
package: thunderbird-qubes-3.0.0-1.fc41.x86_64.rpm
/usr/lib64/mozilla/native-messaging-hosts/qubes.attachments.json                  (thunderbird after)
```

</details>

</details>

## Behavior changes to know about

- Xen: `xen-shim` is no longer built or packaged. Qubes OS 4.3 starts stubdomains through libvirt and does not use it.
- Salt: two top files that define the same target with different match types now fail with an error. Before, their states were merged into one target.
- Thunderbird: the package arch changes from `noarch` to `x86_64`. The package name stays the same.

## Left out

Other defects from the same review are not fixed here. In Xen they are the XSA backports and the stale ABI number on `main`. In the admin client they are the device `*` and `+` round trip, `subdevices`, `Rule` equality, the UTF-8 firewall comment save, and the `qvm-start-daemon` and `qvm-console` crashes. The smaller `topd` and `qubes-mgmt-salt-base` issues are also left alone.

## Apply

```
git am 01a-*.patch 01b-*.patch                          # in qubes-vmm-xen at v4.19.6-10
git am 02a-*.patch 02b-*.patch                          # in qubes-core-admin-client
git am 03a-*.patch 03b-*.patch                          # in qubes-mgmt-salt-base-topd
git am 04-*.patch                                       # in qubes-app-thunderbird
```

The commits are unsigned and carry no `Signed-off-by`. A person has to review them, sign them and decide where they go.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Reading the findings, writing the patches, tests and check scripts, running the checks | `claude-sonnet-5-5` |
| Commit messages and this page | `claude-sonnet-5-5` |
| Cross-family review of all 15 patches, the tests, the check scripts and this page | `gemini-4-carbon` |

Gemini 4 Carbon found no problem in the code and asked only that this page credit the review. A person has not reviewed these patches yet.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote and checked everything here, Gemini 4 Carbon reviewed all of it, and no person has yet.
