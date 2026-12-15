# EXP-U46 summary: qubes-builderv2 job graph and caches, CI templates

One security finding, in the openQA trigger API rather than the builder: a pull request's CI artifact can publish or move server files through symlinks. A fix exists and passed a three-arm harness test; it is queued as a draft PR because it was not run on a real openQA instance. The builder's caches and job graph held up: no path was found by which a component's build cage writes a cache that a later, different job trusts. Two small builderv2 hardening bugs stay tracker-only.

| ID | Kind (proposed) | Component | Boundary | Config | Evidence tier | Result |
|---|---|---|---|---|---|---|
| EXP-U46-01 | `sec:low` | `openqa-tests-qubesos` `api/gitlab_api.py` `75ca7bdb` | PR CI artifact → openQA server files outside the published repo dir | routine PR test (`openQArun`) | harness (real code, real unzip, mocked HTTP) | stock leaks/moves files; fix refuses (400); revert leaks again |
| EXP-U46-02 | `bug:low`, tracker-only | builderv2 `cli_list_deps.is_safe_dep` `12fc331b` | none demonstrated | opt-in `qb list-deps update` | unit tests (stock 3 fail / patched 51 pass) | patch ready, not for upstream (non-security) |
| EXP-U46-03 | `bug:low`, tracker-only | builderv2 `deep_check` / fetch plugin | none beyond a signed-source author's reach | default fetch | source + unit check | note only, no patch |

Refuted: `QubesExecutor` copy-out symlink escape across PR #274's staging rename (the unpacker validator keeps links inside the transferred entry; perf3bm bare metal, KSM off, throwaway qube removed). Details and every clean surface: `covered-clean.md`. Cache map: `cache-map.md`.

## Outputs

- `cache-map.md`, `covered-clean.md`, `findings.json`, `finding-01..03/`
- `proof-for-publish/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/` (please publish; the PR body's `PROOF_URL` points there)
- Judge item `JUDGE-QUEUE/items/EXP-U46-openqa-repo-artifact-symlinks-pr.json` (draft PR, security)
- `evidence/exp3-qfile-depth-perf3bm.log`

## Environments

aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) rootless podman `qubesos-ci:latest`. perf3bm dom0 (boot_id `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, KSM off, `qubes-utils-4.3.19-1.fc44` in the qube): one throwaway qube `e2e-exp-u46-cage`, removed (leftover count 0); no dom0 package swap, no lock needed. Private labs on aws3/aws4 were not booted (CAPACITY WAIT on both); none was needed.

## Not done

- No end-to-end run against a real openQA web UI (an openQA container could close this before the PR leaves draft).
- The pesign / qubes-windows runner exposure of PR pipelines depends on runner configuration not in these repos; not assessed.
