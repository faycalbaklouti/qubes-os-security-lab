# Upstream audit: 27 December 2026

The audit covered 17 upstream commits merged between 24 and 26 December 2026 in five Qubes OS repositories: QubesDB, the admin client, core-admin 4.3, Xen and the builder. It also checked whether open PRs [QubesOS/qubes-vmm-xen#224][xen-224] and [QubesOS/qubes-vmm-xen#226][xen-226] still merge against Xen 4.22.1 and the 4.3 release branch.

Two independent model families found zero security issues and zero production user-impacting regressions. Four defects sit in one new test-helper module, so no unsolicited upstream issue or comment was filed.

The findings come from source review, compiled harnesses and patch dry-runs. They are not live Xen or dom0 tests.

## Results

| Repository | Change | Result |
| --- | --- | --- |
| `qubes-core-qubesdb` | [f018c16464][c-qdb] daemon: skip empty copies of client request headers | Clean |
| `qubes-core-admin-client` | [5492f5c309][c-5492] test helpers for the Admin API ([#550][ac-550]) | Test-helper bugs, tracker only |
| `qubes-core-admin-client` | [672f884d0a][c-672f] manpage links ([#560][ac-560]) | Clean |
| `qubes-core-admin-client` | [09f167e08c][c-09f1] drop unused dependencies ([#563][ac-563]) | Clean |
| `qubes-core-admin-client` | [9b2ec400ff][c-9b2e] drop Python 2 leftovers ([#564][ac-564]) | Clean |
| `qubes-core-admin-client` | [acefa5a1cb][c-acef] remove unused attributes ([#565][ac-565]) | Tracker note |
| `qubes-core-admin-client` | [6f1c42381b][c-6f1c] share auto-tag prefixes ([#566][ac-566]) | Clean |
| `qubes-core-admin-client` | [f61eab917c][c-f61e] `qvm-create`: drop no-op class check ([#567][ac-567]) | Clean |
| `qubes-core-admin-client` | [e1d157c1ee][c-e1d1] drop unused helpers ([#568][ac-568]) | Tracker note |
| `qubes-core-admin-client` | [260555e7ac][c-2605] `qvm-pool`: list pools when one is unavailable ([#569][ac-569]) | Tracker note |
| `qubes-core-admin-client` | [e25f8150ed][c-e25f] drop restore-only tags ([#543][ac-543]) | Clean |
| `qubes-core-admin` `release4.3` | [5945174e22][c-5945] restore `get_power_state()` docstring rows ([#1018][ca-1018]) | Clean |
| `qubes-core-admin` `release4.3` | [d68a0c86f2][c-d68a] wait for a start in progress in `DispVM.cleanup()` ([#1045][ca-1045]) | Clean |
| `qubes-core-admin` `release4.3` | [e89d3bb3d5][c-e89d] pylint comment | Clean |
| `qubes-core-admin` `release4.3` | [315b21a3a5][c-315b] version 4.3.56 | Clean |
| `qubes-vmm-xen` | [e1ac0fc936][c-xen] update to Xen 4.22.1 ([#232][xen-232]) | Clean |
| `qubes-builderv2` | [2dfa6e104f][c-bld] debian: add support for extra entries via debian-quilt ([#280][bld-280]) | Clean |
| `qubes-vmm-xen` open PR | [#224][xen-224] libxenvchan crash when server init fails | Mergeable on `main` |
| `qubes-vmm-xen` open PR | [#226][xen-226] domctl lock leak in the sequential domid patch | Mergeable on `release4.3`, not needed on `main` |

## Test helpers in admin-client #550

[QubesOS/qubes-core-admin-client#550][ac-550] adds `qubesadmin/tests/integ.py` for integration tests that use the Admin API. Four defects affect only that module. No `qvm-*` command loads it, and it crosses no security boundary, so the note stays in the tracker.

- `AsyncVM` defines `__repr__` but not `__str__`. `str(vm)` returns `<AsyncVM name>`, so indexing `domains` with an `AsyncVM`, `add_new_vm(template=vm)`, `make_vm(template=vm)` and `_template_name(vm)` all receive that string instead of the qube name.
- `AsyncQubes` annotates `labels` and `pools` but forwards neither, so both raise `AttributeError`.
- `./run-tests` imports the module unconditionally and fails with `ModuleNotFoundError` unless `pytest-asyncio` is installed.
- `typing.Unpack` is evaluated at import time, which breaks Python 3.10 although `pyproject.toml` declares `>=3.10`.

## Minor tracker notes

- [#565][ac-565] and [#568][ac-568] remove public module symbols that the Sphinx docs listed. A code search across the QubesOS organisation found no callers.
- [#569][ac-569] fixes [qubes-issues#8188][issue-8188]. `qvm-pool list` now exits 0 even when every pool query fails, for example after a policy denial. The deprecated `qvm-pool -l` path was not updated and still raises on an unavailable pool.
- QubesDB has five older edge cases across the daemon and client that [f018c16464][c-qdb] did not introduce. `qubesdb_write()` copies into `db_entry->value` before checking whether `malloc` returned `NULL`, which our open [qubes-core-qubesdb#89][qdb-89] covers. `buffer_append(q, NULL, 0)` still calls `memcpy` with a NULL source when a write hits `EAGAIN`. A local client can send a data length of `0x80000000`, which overflows a signed counter in `discard_data()`. `qubesdb_remove()` reads one byte before the path for an empty path, with no crash or leak. The client accepts 3072 bytes where the daemon rejects 3072.
- Four XSA patches are applied on `release4.3` but are not on `qubes-vmm-xen` `main`, whose 4.22.1 base predates them. This is a branch-tracking note, not a defect in [e1ac0fc936][c-xen].

## Clean results worth noting

- [f018c16464][c-qdb] is a one-line comment change, because the `if (data_len)` guard from our earlier PR [qubes-core-qubesdb#86][qdb-86] was already merged. All four daemon sources built with GCC 13.3.0 and Clang under AddressSanitizer and UndefinedBehaviorSanitizer, and 219 test cases ran with no errors or leaks.
- [e1ac0fc936][c-xen] drops three patches that Xen 4.22.1 now ships: one XSA-515 patch and two XSA-523 patches. Each is present unchanged in `RELEASE-4.22.1`. All 61 remaining RPM patches and 7 Arch patches apply with zero fuzz.
- `release4.3` 4.3.56 also includes [#1018][ca-1018] and [#1045][ca-1045]. Its final two post-merge commits are [e89d3bb3d5][c-e89d], which changes only a pylint comment, and [315b21a3a5][c-315b], which changes only the version. For [e89d3bb3d5][c-e89d], the AST and the compiled bytecode of `qubes/vm/qubesvm.py` are identical apart from one line offset.
- [2dfa6e104f][c-bld] lets `debian-quilt` take an optional third argument, `SERIES_TAIL`, and appends that file to `debian/patches/series`. Without the argument the script behaves as before.
- [#224][xen-224] merges cleanly into the `main` tip, and its updated libvchan patch applies to Xen 4.22.1 with zero fuzz. [#226][xen-226] merges cleanly into `release4.3`. On `main`, the refactored `domid_alloc()` and `do_domctl()` already release their locks, so that fix is not needed there.

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| 16-commit audit orchestration and report synthesis | Gemini 4 Carbon |
| Upstream delta audit (16 commits and PRs #224, #226) | Gemini 4 Neon |
| Independent cross-verification | GPT 6.3 Astra |
| qubes-builderv2 commit 2dfa6e104f diff check | Claude Sonnet 5.6 and Gemini 4 Carbon |
| Tracker prose | Claude Sonnet 5.6 (initial inspection before transport timeouts), Claude Sonnet 5.5 (drafting), Claude Sonnet 5.5 (round-2 revision, after Sonnet 5.6 fell back) |
| Independent prose and visual rendering review | Gemini 4 Carbon |

</details>

[xen-224]: https://github.com/QubesOS/qubes-vmm-xen/pull/224
[xen-226]: https://github.com/QubesOS/qubes-vmm-xen/pull/226
[xen-232]: https://github.com/QubesOS/qubes-vmm-xen/pull/232
[bld-280]: https://github.com/QubesOS/qubes-builderv2/pull/280
[qdb-86]: https://github.com/QubesOS/qubes-core-qubesdb/pull/86
[qdb-89]: https://github.com/QubesOS/qubes-core-qubesdb/pull/89
[issue-8188]: https://github.com/QubesOS/qubes-issues/issues/8188
[ac-550]: https://github.com/QubesOS/qubes-core-admin-client/pull/550
[ac-560]: https://github.com/QubesOS/qubes-core-admin-client/pull/560
[ac-563]: https://github.com/QubesOS/qubes-core-admin-client/pull/563
[ac-564]: https://github.com/QubesOS/qubes-core-admin-client/pull/564
[ac-565]: https://github.com/QubesOS/qubes-core-admin-client/pull/565
[ac-566]: https://github.com/QubesOS/qubes-core-admin-client/pull/566
[ac-567]: https://github.com/QubesOS/qubes-core-admin-client/pull/567
[ac-568]: https://github.com/QubesOS/qubes-core-admin-client/pull/568
[ac-569]: https://github.com/QubesOS/qubes-core-admin-client/pull/569
[ac-543]: https://github.com/QubesOS/qubes-core-admin-client/pull/543
[ca-1018]: https://github.com/QubesOS/qubes-core-admin/pull/1018
[ca-1045]: https://github.com/QubesOS/qubes-core-admin/pull/1045
[c-qdb]: https://github.com/QubesOS/qubes-core-qubesdb/commit/f018c1646439f1c1ae9a655798e87d6211ca864f
[c-5492]: https://github.com/QubesOS/qubes-core-admin-client/commit/5492f5c3091878de8b0c8b1d64a77b04cf306b34
[c-672f]: https://github.com/QubesOS/qubes-core-admin-client/commit/672f884d0aff35fb66bcfaa7ada1e607b58b03a4
[c-09f1]: https://github.com/QubesOS/qubes-core-admin-client/commit/09f167e08c9a65bb6ab465025e52be7cd6ecd343
[c-9b2e]: https://github.com/QubesOS/qubes-core-admin-client/commit/9b2ec400ff8430df724d3f135d12b9a8f019212b
[c-acef]: https://github.com/QubesOS/qubes-core-admin-client/commit/acefa5a1cb2b8e63afe794dc0c972671b7cd461d
[c-6f1c]: https://github.com/QubesOS/qubes-core-admin-client/commit/6f1c42381b2dfbfd9c2fe13aab3c925137681d28
[c-f61e]: https://github.com/QubesOS/qubes-core-admin-client/commit/f61eab917c2d443c6763cfadb1b8ba46391918dc
[c-e1d1]: https://github.com/QubesOS/qubes-core-admin-client/commit/e1d157c1eeeb49e157b2f0e41645e5ac110bdafe
[c-2605]: https://github.com/QubesOS/qubes-core-admin-client/commit/260555e7acdca5f92f04c2244a58802bc93e69a9
[c-e25f]: https://github.com/QubesOS/qubes-core-admin-client/commit/e25f8150ed9631953c43d79fd1939bcd8ce3d510
[c-5945]: https://github.com/QubesOS/qubes-core-admin/commit/5945174e22457405e4588e4de7a4e9338c1db32b
[c-d68a]: https://github.com/QubesOS/qubes-core-admin/commit/d68a0c86f25668da8b8441f40f8864e8d9803140
[c-e89d]: https://github.com/QubesOS/qubes-core-admin/commit/e89d3bb3d5a7d3b4b82429f2053efce06aa5391b
[c-315b]: https://github.com/QubesOS/qubes-core-admin/commit/315b21a3a51e7ff2333a7ccccf533ffcb069d481
[c-xen]: https://github.com/QubesOS/qubes-vmm-xen/commit/e1ac0fc936b43783c2814d197565180556f7356b
[c-bld]: https://github.com/QubesOS/qubes-builderv2/commit/2dfa6e104f91eceb8e46bd37ed4d2a80be593f03

Written with AI assistance: AI audited the commits, ran compiled harnesses and patch dry-runs, and wrote and reviewed this note without human checking or live testing.
