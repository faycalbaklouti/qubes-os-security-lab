# QUBES-WAVE-SETUP-20261222 notes

- Date (UTC): 2026-12-22
- Host: `<runner-host>` (`boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, 16-core AMD EPYC-Genoa, 30 GiB RAM).
- Network & host constraints honored: 100% local on `aws2`, cloned public `QubesOS/*` repos and `faycalbaklouti/qubes-os-security-lab` (`GIT_LFS_SKIP_SMUDGE=1`) directly from GitHub; zero SSH calls to `aws` or `perf3bm`; zero GitHub/Matrix posts; zero git pushes; zero subagents spawned.
- Architecture reference: `/srv/lanes/xenwave/`. Reused `/srv/lanes/xenwave/model` (`Qwen/Qwen3-Embedding-0.6B`, revision `97b0c614be4d77ee51c0cef4e5f07c00f9eb65b3`, Apache-2.0) and `/srv/lanes/xenwave/venv` (`torch 2.16.0+cpu`, `transformers 4.57.6`, `numpy 2.5.5`, `pytest 9.2.0`) via symlinks `/srv/lanes/qubeswave/model` and `/srv/lanes/qubeswave/venv`.

## Pipeline scripts (`/srv/lanes/qubeswave/scripts/`)

1. Tree assembly & `manifest.tsv`: shallow-cloned (`--depth=1 --single-branch`) 14 `r44` (`main`) repos, 11 `r43` (`release4.3`) repos (3 repos have no `release4.3` branch: `qubes-app-linux-input-proxy`, `qubes-app-linux-split-gpg`, `qubes-app-linux-split-gpg2`), plus `ref/qubes-secpack` and `ref/tracker` (`GIT_LFS_SKIP_SMUDGE=1`).
2. `scripts/build_wave.py`:
   - Enumerates `.c`, `.h`, `.py`, `.sh`, `.nft`, stubdom `.patch`, and all extensionless/service-named Python and shell shebang scripts (`qubes.*`, `admin.*`, `network/*`, `qubes-rpc/*`, `udev/*`, `rootfs/*`, etc.).
   - Classifies every file into `G`, `R43D`, `S`, or `NB` (`scope.tsv`, `r43-delta.tsv`), skipping whitespace/comment/version-only diffs for `R43D`.
   - Extracts per-file function/handler inventories (`functions/<tree>/<repo>/<file>.tsv`):
     - Python (`ast`): every `def` / `async def` with `Class.method` qualification and decorator start lines, plus contiguous `<module-top>` blocks when top-level executable logic exceeds 15 lines.
     - C/H (lexical tokenizer + brace-depth parser with `#if`/`#else` brace-snapshot handling): 100% of `static` and global functions plus inline header functions >5 lines (and `<header-defs>`/`<file-data>` fallback for functionless headers/tables like `qubes-gui-protocol.h` and `unicode-allowlist-table.c`).
     - Shell: every shell function plus `<script-main>` for top-level execution lines.
     - `.nft` -> `<nft-ruleset>`, stubdom `.patch` -> `<patch:<target_file>>`.
   - Cuts risk-ordered whole-function chunks (`<= 900` lines, grouping small same-dir helper files up to `700` lines) into `chunks.tsv` and `chunks/<CHUNK_ID>.tsv` and independently verifies `coverage-check.txt` (`0 missing, 0 duplicate`).
3. `scripts/build_history.py`: parses 132 QSBs from `ref/qubes-secpack/QSBs/` plus 119 tracker advisories, 48 tracker audits, and 336 entries in `ref/tracker/docs/submissions.md` into `history.tsv` (635 rows).
4. `ledger_check.py` + `test_ledger_check.py`: adapted from `/srv/lanes/xenwave/ledger_check.py` for multi-language Qubes chunks and `calib/chunks/QC-*.tsv` fallback, with exact qualified (`path:function`) and bare matching that supports colons inside `<patch:...>` names.
5. `scripts/build_index.py` + `qubesidx.py` + `test_qubesidx.py`: builds `index/{records.tsv,calls.tsv,vectors.npy,meta.json}` covering all 5,512 `G`/`R43D`/`S` functions (5,669 windowed records, 4,065 deduplicated 1024-dim float16 vectors, 23,656 direct calls across Python/C/H/Shell) in 961.6s on CPU (`QUBESIDX_BUILD_THREADS=8`), then verifies 50/50 self-retrieval and 5 cross-repo semantic queries in `index/sanity.txt`.
6. Blind calibration (`calib/QC-01`, `QC-02`, `QC-03`, `calib/chunks/QC-0{1,2,3}.tsv`, `calib/chunks-calib.tsv`): created via an inline ephemeral fetch in `/tmp/calib-fetch` (deleted immediately afterward) with all git metadata and QSB identifiers stripped, source files set read-only (`0444`), and ground-truth key written solely to `/root/qubeswave-calib-answers.md` (`chmod 600`).
7. `FINDER-BRIEF.template.md` and `README.md`: adapted from `xenwave` to Qubes OS cross-boundary threat models and wave conventions.

## Verification highlights

- `coverage-check.txt`: `r44 G` 348 files / 3,066 functions / 171 chunks; `r43 R43D` 109 files / 2,136 functions / 99 chunks; `r44 S` 88 files / 310 functions / 37 chunks; `summary: 0 missing, 0 duplicate`.
- Exhaustive gate verification: `ledger_check.py` tested across all 310/310 chunks (307 wave + 3 calibration = 5,590 function rows), fixing a colon-splitting bug discovered on `<patch:...>` block names in `Q44-G-0079` and adding a unit test for it.
- Full pytest suite (`test_ledger_check.py` + `test_qubesidx.py`): **37 passed in 0.61s**.
- `index/sanity.txt`: **50/50** self-retrieval; all 5 cross-repo semantic queries returned exact target handlers across C, Python, and Shell in 0.17s–0.22s each after 3.6s model load (`QUBESIDX_THREADS=4`).
- Calibration isolation: zero QSB/commit leaks under `/srv/lanes/qubeswave/calib/`, `/root/qubeswave-calib-answers.md` mode `0600`, `/tmp/calib-fetch` removed.
