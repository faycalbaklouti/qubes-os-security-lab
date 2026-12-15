# finding-01: copying a file from a Debian 13 qube to a Fedora qube fails for names a Fedora qube copies without trouble

Status: confirmed live. Kind and priority proposed for the judge: `[bug:low]`, tracker-only (found by comparing templates, no user report, no security impact). Evidence tiers: live bare-metal Qubes OS 4.3.2 (`perf2bm`, KSM off) for the copies; live nested lab (KSM on at L0) for the installed libraries; Debian trixie container builds for the fix.

## What breaks

`qvm-copy` and `qvm-move` check file names twice, with the same Unicode allow-list in `libqubes-pure` (`qubes-linux-utils`, `qrexec-lib/unicode.c`):

1. The sender runs `qubes-fs-tree-check`. If a name contains a character outside the allow-list, it exits 2 and `qvm-copy` asks for `qubes.Filecopy+allow-all-names` instead of `qubes.Filecopy` (`qubes-rpc/qvm-copy` lines 100-108 in core-agent-linux).
2. The receiver's `qfile-unpacker` applies the allow-list again, unless it was started for `+allow-all-names`.

The allow-list is meant to be one fixed table, `qrexec-lib/unicode-allowlist-table.c`, checked into the repository. The RPM build compiles it (`NO_REBUILD_TABLE=1`). The Debian build doesn't pass `NO_REBUILD_TABLE=1`, so `make` regenerates the table from the build host's ICU. Debian 13 builds against ICU 76 (Unicode 16.0), so its `libqubes-pure0` accepts 640 code points that the checked-in table rejects.

The result depends on which side is Debian 13. A Debian 13 sender thinks these names are fine, uses the strict service, and a Fedora (or Debian 12) receiver rejects them:

```text
qfile-agent: Fatal error: Forbidden character in file or link target. Name might look somewhat like "u40-___-tje.txt" (error type: Invalid or incomplete multibyte or wide character)
```

The same file sent from a Fedora qube goes through, because the Fedora sender flags the name and switches to `+allow-all-names`.

| Sender | Receiver | Sender check (`qubes-fs-tree-check`) | Service used | U+1C89, U+2EBF0, U+1CCF0 names |
|---|---|---|---|---|
| debian-13 | fedora-44-xfce | 0 (safe) | `qubes.Filecopy` | refused, exit 84 |
| debian-13 | debian-13 | 0 (safe) | `qubes.Filecopy` | copied |
| fedora-44-xfce | fedora-44-xfce | 2 (unsafe) | `qubes.Filecopy+allow-all-names` | copied |
| fedora-44-xfce | debian-13 | 2 (unsafe) | `qubes.Filecopy+allow-all-names` | copied |

The fix, live on the same host: the Debian 13 sender was given `libqubes-pure0` built from `main` (`3272160c`) without and with the patch (runtime install in the sending qube, everything else unchanged), then copied the same three names to the Fedora qube.

| Sender library | Sender check | Copy to fedora-44-xfce |
|---|---|---|
| `libqubes-pure0 4.4.0` from `main`, table regenerated (`.so` sha256 `6b5729dd…`) | 0 for all three names | refused, exit 84, "Forbidden character" |
| `libqubes-pure0 4.4.0` from `main` + patch, checked-in table (`.so` sha256 `6a1ef913…`) | 2 for all three names | copied, through `qubes.Filecopy+allow-all-names` |

The plain ASCII control file copied in every run.

## The 640 code points

| Library | Code points accepted | Set sha256 (first 16) |
|---|---|---|
| `qubes-utils-libs-4.3.19-1.fc44` (live fedora-44-xfce) | 115,608 | `28cd05d6e766bfc1` |
| `libqubes-pure0 4.3.19+deb13u1` (live debian-13-xfce) | 116,248 | `eeec44077f392cf5` |
| `libqubes-pure0 4.3.19+deb12u1` (from the R4.3 repository, not a live qube) | 115,608 | `28cd05d6e766bfc1` |

Debian 12 regenerates the table too, but its ICU 72 is the Unicode 15.0 version the checked-in table came from, so the result happens to match. The divergence starts with Debian 13 and will grow with each newer ICU.

The 640 extra code points are all Unicode 16.0 additions: 622 CJK Extension I ideographs (U+2EBF0..U+2EE5D), 10 outlined digits (U+1CCF0..U+1CCF9), 6 Latin letters (U+A7CB..U+A7DC) and 2 Cyrillic letters (U+1C89, U+1C8A). None is a format, BiDi, combining, space or right-to-left character, so the difference adds no new kind of misleading name.

## Who is affected

Users who copy or move files from a Debian 13 based qube to a Fedora or Debian 12 based qube, when a file name contains one of these characters. In practice mostly CJK users with Extension I ideographs. The transfer stops with the error above; nothing is written under a wrong name, and nothing crosses a boundary it shouldn't. Copies from Fedora qubes and between Debian 13 qubes work.

There is no security impact: the receiver's check is the protection, and it holds. The only effect is that the same file can or can't be transferred depending on the sending template.

## Code path

- `qubes-linux-utils` `qrexec-lib/Makefile`: `unicode-allowlist-table.c: unicode-generator` regenerates the table unless `NO_REBUILD_TABLE=1`.
- `rpm_spec/qubes-utils.spec.in`: `%build` and `%install` pass `NO_REBUILD_TABLE=1`; `check-table-up-to-date` runs only `%if 0%{?fedora} == 38`, so the checked-in table matches Fedora 38's ICU 72 (Unicode 15.0). It was last regenerated on 2023-12-29 (`4e9e357`).
- `debian/rules`: `make all LIBDIR=/usr/lib DEBIANBUILD=1` and `make install ...` without `NO_REBUILD_TABLE=1`.
- Sender: core-agent-linux `qubes-rpc/qvm-copy` runs `qubes-fs-tree-check --allow-symlinks --allow-directories --machine`; exit 2 selects `qubes.Filecopy+allow-all-names` (added for QubesOS/qubes-issues#8332 in 903b038a and 59d94f30).
- Receiver: `qubes-rpc/qubes.Filecopy` runs `qfile-unpacker`, plus `--allow-all-names` for that argument; `qrexec-lib/unpack.c` `process_one_file()` passes `QUBES_PURE_ALLOW_UNSAFE_CHARACTERS` only in that case, and `qubes_pure_validate_file_name_v2()` otherwise checks every non-ASCII character with the table.

## Proof

| Tier | What | Files |
|---|---|---|
| Live, bare metal (`perf2bm`, Qubes OS 4.3.2, KSM off, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`) | the four transfers in the table above, with the sender check logged | `poc/live-copy-perf2bm.log` |
| Live, nested lab `u40` (KSM on at L0) | `uni.py` loads the installed `libqubes-pure.so.0` in each template and calls `qubes_pure_code_point_safe_for_display()` for every code point | `poc/live-fedora-44-xfce.uni.json`, `poc/live-debian-13-xfce.uni.json`, `poc/unicode-debian-only-codepoints.txt` |
| Repository package | the same enumeration on `libqubes-pure0 4.3.19+deb12u1` from `deb.qubes-os.org/r4.3/vm` (SHA256 checked against the index) | `poc/repo-debian-12-libqubes-pure0_4.3.19+deb12u1.uni.json` |
| Container build (Debian trixie with the Qubes R4.3 repository) | three arms, below | `poc/uni-*.json`, `poc/run-*.out`, `poc/build-*-excerpt.txt` |

| Arm | Source | Table at build | Code points | Set sha256 |
|---|---|---|---|---|
| shipped | tag `v4.3.19` (`2c79ddbf`), the version in Debian 13 templates | regenerated | 116,248 | `eeec44077f392cf5` (same as the live Debian 13 qube) |
| fixed | `main` (`3272160c`) + patch (`2ea5d3b5`) | checked-in table | 115,608 | `28cd05d6e766bfc1` (same as the live Fedora 44 qube) |
| reverted | `main` (`3272160c`) without the patch | regenerated | 116,248 | `eeec44077f392cf5` |

## Fix

`patch/0001-debian-build-with-the-checked-in-unicode-allowlist.patch` (qubes-linux-utils, two lines in `debian/rules`, author faycalbaklouti, unsigned): pass `NO_REBUILD_TABLE=1` to `make all` and `make install`, as the RPM spec does. With it, a Debian 13 sender flags these names like Fedora does and uses `+allow-all-names`, so the copy succeeds whatever the receiving template.

Must keep working (checked in the fixed arm): the package builds; upstream's `make -C qrexec-lib check` (`validator-test`) passes on trixie with the checked-in table (`poc/check-fixed.log`; it passes with the regenerated table too, `poc/check-stock.log`, so the test suite doesn't notice the difference, and the Debian build doesn't run it); names in the checked-in table are still accepted; BiDi, format, combining and space characters are still rejected.

Alternative for the maintainer: update the checked-in table to a newer ICU (and re-enable `check-table-up-to-date` for the Fedora release that has it) if Unicode 16 names should be accepted everywhere. Either way the table should be the same on every template.

## Am I affected

In a Debian 13 qube, create `x-Ᲊ.txt` (U+1C89) and `qvm-copy` it to a Fedora qube: it fails with "Forbidden character in file or link target". `python3 poc/uni.py` prints `count` 116248 on Debian 13 and 115608 on Fedora 44 and Debian 12.

## Duplicate check (14 Dec 2026)

GitHub search: `repo:QubesOS/qubes-issues NO_REBUILD_TABLE` (0), `org:QubesOS unicode-allowlist-table debian` (0), `repo:QubesOS/qubes-issues allow-all-names unicode` (only #8332, closed: the allow-list being too strict in general, which led to `+allow-all-names`). Tracker `advisories/`, `proofs/`, `docs/`: no entry on the Debian table rebuild. EXP-U12 checked the allow-list on Fedora only.
