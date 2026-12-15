# qubes-linux-firmware

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c linux-firmware -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

RPM packaging repository for upstream `linux-firmware` snapshots in Qubes OS dom0 (R4.2 and R4.3). It tracks Fedora's `linux-firmware.spec` closely with a Qubes-specific `%post` initramfs rebuild block and `Epoch: 1`, and ships no standalone source code or patches. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Fedora-derived spec (`linux-firmware.spec.in`):** Keep structure aligned with Fedora's `linux-firmware.spec` (tabs between tag and value, `linux-firmware.spec.in:6-27`). Wrap Qubes-only additions inside `# BEGIN QUBES SPECIFIC PART` / `# END QUBES SPECIFIC PART` (`linux-firmware.spec.in:851-865`) so upstream spec syncs preserve them.
- **Epoch consistency:** `linux-firmware.spec.in:14` defines `Epoch: 1`. Any versioned `Requires:`/`Obsoletes:`/`Provides:` added during Fedora spec syncs must preserve epoch consistency (fixed twice in recent history: `863cf7c`, `0620...`).
- **Untrusted source verification:** `.qubesbuilder:7-11` fetches `.tar.xz` and `.tar.sign` with `uncompress: true` verified against `firmware-1-key.asc`; legacy `Makefile:31-39` decompresses `.tar.xz.UNTRUSTED` in a disposable VM (`qvm-run-vm --no-gui --dispvm`) before `gpgv`.

## 3. Tests and CI

No repository-local unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.2/` and `r4.3/` `gitlab-base.yml` and `gitlab-host.yml` (build, install, `allow_failure: true` repro).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c linux-firmware -d host-fc41 package fetch prep build
  ```
- Watch CI artifact limits: large re-compressed `.src.rpm` archives (~600 MB) have triggered GitLab artifact-size failures ([#15](https://github.com/QubesOS/qubes-linux-firmware/pull/15)).

## 4. Packaging

- `.qubesbuilder:1-4` builds `linux-firmware.spec` (from `linux-firmware.spec.in`) for `host/rpm` (`BuildArch: noarch`, `linux-firmware.spec.in:13`). `version` (`20261124`) and `rel` (`1`) expand `@VERSION@` and `@REL@`; `%changelog` uses `@CHANGELOG@` (`linux-firmware.spec.in:868`).
- The Qubes `%post` scriptlet (`linux-firmware.spec.in:852-864`) rebuilds existing `/boot/initramfs-*.img` files via `dracut -f` and updates matching copies under `/boot/efi/EFI/qubes/` (avoiding stale initramfs accumulation, [#13](https://github.com/QubesOS/qubes-linux-firmware/pull/13)).
- **Version bumps:** Maintainers (`marmarek`, 9/10 recent bumps) handle routine `version YYYYMMDD-R` releases; upstream-sync PRs updating `version` and spec subpackages from Fedora have been accepted from trusted contributors ([#14](https://github.com/QubesOS/qubes-linux-firmware/pull/14), `554f171`).

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (35 human commits: 33 `Marek Marczykowski-Górecki`, 2 `Peter Robinson`; 0 excluded):
- **Subject length:** median 18 chars (36 excluding 28 version bumps), p90 42 (47 non-bump), max 49, 0 over 60, 0 trailing periods.
- **Prefixes:** 1/35 (2.9%) prefixed (`spec:`). Routine updates use `version YYYYMMDD-R`; non-bump commits use sentence case (`Fix filelist`, `Split out Intel Bluetooth, fix Xe location`).
- **Bodies & trailers:** 6/35 (17.1%) have a body (median 3 lines); 1 `Fixes QubesOS/qubes-issues#N`. Median 1 file changed (p90 2); 0 fixups, 0 reverts.

## 6. PR descriptions

From all 15 PRs (14 merged human, 1 closed-unmerged human; 0 excluded):
- **Length:** Median 2 visible words, p75 6, max 27; 5/14 empty. 0 headings, 0 folds. Most descriptions are empty or 1–2 sentences linking an issue or upstream change.
- **Real merged examples:**
  - [#13](https://github.com/QubesOS/qubes-linux-firmware/pull/13) (`marmarek`): "Fixes QubesOS/qubes-issues#8526"
  - [#14](https://github.com/QubesOS/qubes-linux-firmware/pull/14) (`rustybird`): links the tracking issue comment for an upstream `20231211` firmware update.
  - [#6](https://github.com/QubesOS/qubes-linux-firmware/pull/6) (`DemiMarie`): short two-sentence rationale for switching `wget` to `curl`.
- **Closed-unmerged patterns:** Only 1 closed PR ([#1](https://github.com/QubesOS/qubes-linux-firmware/pull/1)), an obsolete Travis Xenial CI change.

## 7. What reviewers ask for

- **Check accidental deletions during Fedora spec syncs:** "Is removing this intentional?" ([#7](https://github.com/QubesOS/qubes-linux-firmware/pull/7))
- **Avoid redundant flags in `Makefile`:** "`FETCH_CMD` already includes `-L`" ([#6](https://github.com/QubesOS/qubes-linux-firmware/pull/6))
- **Accurate technical claims about firmware scope:** `marmarek` verified upstream `amd-ucode/README` when an update PR claimed Ryzen microcode coverage ([#14](https://github.com/QubesOS/qubes-linux-firmware/pull/14)).

## 8. Avoid

- Dropping `# BEGIN QUBES SPECIFIC PART` (`%post` initramfs rebuild) or `Epoch: 1` when syncing `linux-firmware.spec.in` from Fedora.
- Introducing un-epoched versioned subpackage dependencies during Fedora spec syncs (`863cf7c`).
- Assuming `linux-firmware` ships client AMD Ryzen microcode updates ([#14](https://github.com/QubesOS/qubes-linux-firmware/pull/14)).

## 9. Sources

- Commit read: `a3fb4efe4df0` (`main`, 2026-11-25)
- PR dataset:  (15 PRs; 14 merged human, 1 closed-unmerged)
- Upstream repo: https://github.com/QubesOS/qubes-linux-firmware
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.2/` and `r4.3/` `gitlab-{base,host}.yml`)
