VERDICT: PASS

Tree: `25b3ae855dcad1fc680bc0e8d8fd275be6fbbd0d`

Round 3 resolves the only Round 2 finding. Only `doc/manpages/qvm-template.rst:144-152` changed. The paragraph now says that the reset deliberately keeps `anon-timezone`. A template can request that dom0 enable it, not disable it. When enabled, it keeps dom0 from publishing the system timezone to the qube (`qubes/ext/core_features.py:208-212`, `qubes/vm/qubesvm.py:3316-3322`).

The three value checks match the client and the dom0 handlers. The reset removes `apparmor` only at `1`, `audio-model` only at `ich6`, and `timezone` only at `localtime`. Other values stay. Matching settings can be removed even if an administrator set them. `--skip-start` skips `qubes.PostInstall`, not the reset.

## Verification

| Revision | Commit | Tree |
|---|---|---|
| Base | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` | `ededa56114dba30594aa56cba25cf0c890939c7d` |
| Fix | `ee58948c46c9fbe36c9fcff456f6a5deb116134f` | `4ee62a36cc1004892ff97a1c8dd9dc536948768b` |
| Tests / HEAD | `934723ede76c033e7a04c768f9ed3a84584d8785` | `25b3ae855dcad1fc680bc0e8d8fd275be6fbbd0d` |

Both direct parents matched. I compared the Python files byte for byte at each commit against Round 2 (`786f5443cb7b92d16294f45894b1dd83d5a32146` and `3e2b20e36506818df9778702087a4a39a193ed34`). Both files and both commit messages matched.

| File at HEAD | Blob |
|---|---|
| `qubesadmin/tools/qvm_template_postprocess.py` | `dc6e8b82b9c3e8fa913b827c9cebaf4e7c2b84aa` |
| `qubesadmin/tests/tools/qvm_template_postprocess.py` | `c3b0b64018da9336b57e5f683a2a77e1c0f65e92` |

Docutils parsed the paragraph without warnings. The client reset passed 375 combinations of the four settings using in-memory feature maps. I checked the handlers at `qubes-core-admin` `8e45f31d198d5e70a991e77ab38395ea60424ada` and `qubes-core-admin-addon-whonix` `cc2b3689c8e0b1f7776dd377043887e4b9302dff`. I didn't rerun the full suite or a live Qubes install.

Both exports matched `git format-patch --no-signature --stdout -1 <commit>` byte for byte (6,526 and 7,007 bytes, respectively). `git diff --check` passed for each commit and the series. The worktree was clean before and after review.

## Removal-only shape: ship

`post_install` owns the reset on existing templates. The client has one filter (`qubesadmin/tools/qvm_template_postprocess.py:161-186`) and one call (`:339`), before package settings and startup. No duplicate reset or unrelated change to remove.

`style-check --kind commit-msg` reported zero failures and zero warnings for each commit. `style-check --kind shape` against the base reported zero failures and three warnings:

| Warning | Assessment |
|---|---|
| `size` (35 lines) | The explicit names, prefixes and three comparisons keep the reset from deleting unrelated settings. |
| `test-ratio` (89/19) | The Admin API fixtures check removal, preservation and ordering separately. |
| `test-copy` (`:663-667`) | The repeated lines call the existing entry point and check success and expected calls, not the reset logic. |

Independent reviewer: `openai/gpt-6.3-astra`.
