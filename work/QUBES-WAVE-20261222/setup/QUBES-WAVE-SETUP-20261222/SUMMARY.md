# QUBES-WAVE-SETUP-20261222 Summary

Phase 1 (Setup) of the Qubes OS high-risk per-file audit wave is complete under `/srv/lanes/qubeswave/` on `<runner-host>` (`boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), following the architecture and conventions of `/srv/lanes/xenwave/`.

## 1. Repository Trees (`manifest.tsv`)

All 14 `r44` (`main`) repos, 11 `r43` (`release4.3`) repos, and 2 reference repos (`qubes-secpack`, `tracker` with `GIT_LFS_SKIP_SMUDGE=1`) were shallow-cloned (`--depth=1`) directly from GitHub:

| Repo | `r44` (`main`) HEAD SHA | `r43` (`release4.3`) HEAD SHA |
|---|---|---|
| `qubes-core-vchan-xen` | `866285adb87896e3e25d97c5865e3fef1ec73689` | `a1337c282ffefcfc13a570683c57bc04813038db` |
| `qubes-gui-common` | `f8237f662f1b8dd66388bad6616b5764be705a14` | `66b879e36d6cd2a01271fc8d4c2c0f3be85d0029` |
| `qubes-gui-daemon` | `cd07eadd039f2108985020fb8c28769a92d650f3` | `89e98a401e7da1ae8958dd0f502f3a8a95c6afd9` |
| `qubes-core-qrexec` | `b36b25193bf1dbddb7424fa0eb3f9d09ee5dc1aa` | `205db68abd6d89dff1bc03bce8ce0c88749b7248` |
| `qubes-core-qubesdb` | `ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9` | `ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9` |
| `qubes-linux-utils` | `fc2391371f38e23cd996822fb6950a18a0a311db` | `252cbdb3450b91e5ca24ea51db193a0de5bb1332` |
| `qubes-app-linux-input-proxy` | `7d6ceb87f1b25bdff97811a91fc508f9fe783544` | *(no `release4.3` branch)* |
| `qubes-app-linux-usb-proxy` | `7c09f19ec50519fafa578d7edace23e6f8be8760` | `ae8b6034f7c850afe231f787bdd4e210d3a30e41` |
| `qubes-vmm-xen-stubdom-linux` | `33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8` | `45b6b8687b080947b2643910c5897ad3d95ddc50` |
| `qubes-core-admin` | `f4313e562fcf0f3937dc9ddde362396d8c079b17` | `d092db8bd99f77b08eefa6e63e39b3313c26db34` |
| `qubes-core-agent-linux` | `8966e19c77194cad518b24052cd387cb145b0086` | `e1cf5585c03149ec9e331983515b0431779f2da0` |
| `qubes-desktop-linux-common` | `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` | `3667bff4eddc3c901ac1b09902b089c0ac712d8d` |
| `qubes-app-linux-split-gpg` | `7cf73390709f547cfa5065d74b3c7849183d10ae` | *(no `release4.3` branch)* |
| `qubes-app-linux-split-gpg2` | `c72f19ce425e16f5120322422c52ad1568ffcbb2` | *(no `release4.3` branch)* |

Reference repos:
- `ref/qubes-secpack` (`main`): `32b11ee0eeb16f630e806f228e47c63baf928b3c`
- `ref/tracker` (`main`, `GIT_LFS_SKIP_SMUDGE=1`): `8ec8443487f30cb6142cc7a17c433f582cffb041`

## 2. Scope, Function Inventory & Chunk Counts

Overall totals (`scope.tsv`, `r43-delta.tsv`, `chunks.tsv`, `coverage-check.txt`):

| Class | Tree | Files | Functions | Lines | Chunks | Chunk Line Range (min / med / max) |
|---|---|---:|---:|---:|---:|---|
| `G` | `r44` | 348 | 3,066 | 86,468 | 171 (`Q44-G-0001`..`Q44-G-0171`) | 6 / 540 / 899 |
| `R43D` | `r43` | 109 | 2,136 | 52,967 | 99 (`Q43-D-0001`..`Q43-D-0099`) | 6 / 571 / 900 |
| `S` | `r44` | 88 | 310 | 8,404 | 37 (`Q44-S-0001`..`Q44-S-0037`) | 3 / 128 / 844 |
| `NB` | `r44` | 195 | 0 | 77,849 | 0 (excluded) | - |
| **In-scope total** | `r44`+`r43` | **545** | **5,512** | **147,839** | **307** | **max 900 lines** |

Per-repository breakdown (ordered by `G` risk priority):

| Priority | Repo | `G` (files / funcs / chunks) | `R43D` (files / funcs / chunks) | `S` (files / funcs / chunks) | `NB` files |
|---|---|---:|---:|---:|---:|
| G01 | `qubes-core-vchan-xen` | 4 / 23 / 2 | 3 / 18 / 1 | 5 / 19 / 2 | 4 |
| G02 | `qubes-gui-common` | 2 / 2 / 1 | 1 / 1 / 1 | 0 / 0 / 0 | 0 |
| G02 | `qubes-gui-daemon` | 26 / 241 / 19 | 4 / 146 / 9 | 2 / 2 / 2 | 4 |
| G03 | `qubes-core-qrexec` | 45 / 455 / 30 | 22 / 315 / 19 | 8 / 28 / 3 | 34 |
| G04 | `qubes-core-qubesdb` | 10 / 102 / 9 | 0 / 0 / 0 | 2 / 11 / 1 | 4 |
| G05 | `qubes-linux-utils` | 23 / 130 / 10 | 4 / 37 / 3 | 11 / 34 / 6 | 11 |
| G06 | `qubes-app-linux-input-proxy` | 12 / 34 / 3 | 0 / 0 / 0 | 0 / 0 / 0 | 3 |
| G07 | `qubes-app-linux-usb-proxy` | 10 / 59 / 4 | 1 / 39 / 1 | 0 / 0 / 0 | 2 |
| G08 | `qubes-vmm-xen-stubdom-linux` | 32 / 91 / 8 | 9 / 49 / 2 | 1 / 2 / 1 | 1 |
| G09 | `qubes-core-admin` | 69 / 1,519 / 56 | 46 / 1,428 / 53 | 11 / 96 / 7 | 88 |
| G10 | `qubes-core-agent-linux` | 92 / 216 / 18 | 17 / 51 / 8 | 46 / 116 / 13 | 24 |
| G11 | `qubes-desktop-linux-common` | 6 / 64 / 3 | 2 / 52 / 2 | 1 / 1 / 1 | 4 |
| G12 | `qubes-app-linux-split-gpg` | 11 / 39 / 4 | 0 / 0 / 0 | 1 / 1 / 1 | 5 |
| G12 | `qubes-app-linux-split-gpg2` | 6 / 91 / 4 | 0 / 0 / 0 | 0 / 0 / 0 | 11 |

In-scope language distribution: `py` (190 files, 3,984 funcs), `c` (89 files, 1,017 funcs), `sh` (185 files, 342 funcs), `patch` (33 files, 121 blocks), `h` (44 files, 44 inline funcs/header blocks), `nft` (4 files, 4 rulesets).

Coverage check (`/srv/lanes/qubeswave/coverage-check.txt`): **100.0% coverage — `0 missing, 0 duplicate`** across `G`, `R43D`, and `S`.

## 3. Deduplication History (`history.tsv`)

635 rows combining:
- 132 QSBs from `ref/qubes-secpack/QSBs/` (`QSB-001` through `QSB-132`)
- 119 published advisories from `ref/tracker/advisories/`
- 48 audit documents from `ref/tracker/docs/audits/`
- 336 open/merged/closed upstream submissions from `ref/tracker/docs/submissions.md`

## 4. Mechanical Ledger Gate & Unit Tests (`ledger_check.py`, `test_ledger_check.py`, `test_qubesidx.py`)

- Full pytest run (`/srv/lanes/qubeswave/venv/bin/pytest -v test_ledger_check.py test_qubesidx.py`): **37 passed in 0.61s** (32 tests for `ledger_check.py` + 5 tests for `qubesidx.py`).
- Additional exhaustive verification: `ledger_check.check()` passed on synthetic valid ledgers across all **310/310** chunks (`307` wave chunks + `3` calibration chunks = `5,590` function rows).

## 5. Cross-Repo Semantic Code Embedding Index (`qubesidx.py`, `index/`)

- Model: local CPU `Qwen/Qwen3-Embedding-0.6B` (symlinked from `/srv/lanes/xenwave/model`, Apache-2.0, `bfloat16`, zero external API).
- Index stats (`index/meta.json`): **5,669** windowed records covering all `G`, `R43D`, and `S` functions, **4,065** deduplicated `1024`-dim `float16` vectors (`index/vectors.npy`), **23,656** extracted direct calls across Python/C/H/Shell (`index/calls.tsv`). Build time: `961.6s` on `aws2` (`QUBESIDX_BUILD_THREADS=8`).
- Sanity benchmark (`index/sanity.txt`, `QUBESIDX_THREADS=4`, model load `3.6s`):
  - **Self-retrieval**: **50/50 (100%)** random `r44` functions retrieved themselves at rank 1.
  - **Query 1** (`"validate untrusted guest filename or path traversal"`, 0.19s): #1 `qubes_pure_validate_file_name` (`unicode.c`), #2 `qubes_pure_validate_file_name_v2`, #3 `sanitize_remote_filename` (`pack.c`), #4 `validate_path`, #5 `sanitize_string_from_vm` (`gpg-common.c`), #6 `VMProperty.sanitize` (`qubes-core-admin`), #7 `verify_path` (`qdb-client.c`).
  - **Query 2** (`"vchan ring buffer shared memory bounds check"`, 0.22s): #1–#2 `libvchan_buffer_space` (`qubes-core-vchan-xen`), #3 `vchan_wr` (`vchan-socket-proxy.c`), #5 `init_vchan` (`db-daemon.c`), #8 `read_data` (`gui-daemon/txrx-vchan.c`), #9 `read_vchan_all` (`libqrexec/txrx-vchan.c`).
  - **Query 3** (`"parse desktop file or icon from untrusted VM"`, 0.22s): #1 `Image.get_xdg_icon_from_vm` (`qubesimgconverter`), #2 `Appmenus.desktop_name` & #3 `Appmenus.write_desktop_file` (`qubesappmenus`), #4 `AdminVM.icon`, #9 `make_launcher_from_entry` (`qubesagent/xdg.py`).
  - **Query 4** (`"evaluate qrexec policy target and argument"`, 0.20s): #1 `qrexec_policy_eval` (`qrexec_policy_daemon.py`), #2 `get_result` (`qrexec_policy_exec.py`), #4 `AllowResolution.execute`, #7 `Ask.evaluate`, #9 `Allow.evaluate` (`qrexec/policy/parser.py`).
  - **Query 5** (`"check guivm ownership or prohibited feature"`, 0.17s): #1 `GUI.on_domain_load_guivm_loop_check`, #2 `GUI.on_property_pre_set_default_guivm`, #3 `GUI.displays_itself`, #5 `QubesAdminAPI.vm_feature_checkwithadminvm`, #8 `Features.check_with_adminvm`.
  - Cross-repo `similar`, `callers`, and `callees` CLI checks verified (`0.14s`–`0.20s` each).

## 6. Blind Calibration Setup (`calib/QC-01..03`)

Three blind pre-fix historical QSB calibration chunks across 3 distinct repositories and 3 languages (C, Python, Shell), stripped of git history, commit messages, and QSB identifiers (`0` leak hits verified), set read-only (`0444`), with matching `calib/chunks/QC-0{1,2,3}.tsv` validated against `ledger_check.py`:
- `QC-01`: C (`qubes-core-qrexec`, 18 functions, 669 lines) -> `ledger_check.py QC-01` `OK`
- `QC-02`: Python (`qubes-app-linux-split-gpg2`, 51 functions, 877 lines) -> `ledger_check.py QC-02` `OK`
- `QC-03`: Shell (`qubes-core-agent-linux`, 9 functions/blocks, 472 lines) -> `ledger_check.py QC-03` `OK`
- Ground-truth answer key stored exclusively at `/root/qubeswave-calib-answers.md` (`chmod 600`).

## 7. Finder Brief Template & Docs

- `/srv/lanes/qubeswave/FINDER-BRIEF.template.md`: Qubes cross-boundary threat model (7 explicit attacker->victim boundaries), mandatory `ledger_check.py` gate, no-early-stop rule, multi-language bug-class checklist, `history.tsv` deduplication, and `qubesidx.py` variant check.
- `/srv/lanes/qubeswave/README.md` and `/srv/lanes/qubeswave/NOTES.md` written.
