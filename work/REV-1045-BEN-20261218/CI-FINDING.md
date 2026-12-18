# readthedocs check on QubesOS/qubes-core-admin#1045: not caused by the PR

Check: `docs/readthedocs.org:qubes-core-admin`, failure on head dbd18cfb (build 36741225, 2026-12-17 22:11 UTC,
https://app.readthedocs.org/projects/qubes-core-admin/builds/36741225/). Sphinx 9.0.4 runs with `-W`, so warnings fail
the build: "build finished with problems, 5 warnings (with warnings treated as errors)".

The five warnings (from the build log, read through https://readthedocs.org/api/v2/build/36741225/):

    doc/index.rst:13: WARNING: toctree contains reference to nonexisting document 'qubes-api' [toc.not_readable]
    qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:8: ERROR: Unexpected indentation. [docutils]
    qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:9: WARNING: Block quote ends without a blank line; unexpected unindent. [docutils]
    qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: WARNING: Definition list ends without a blank line; unexpected unindent. [docutils]
    qubes/vm/qubesvm.py:docstring of qubes.vm.qubesvm.QubesVM.get_power_state:11: ERROR: Malformed table.

#1045 changes only qubes/vm/dispvm.py (`DispVM.cleanup()`) and qubes/tests/vm/dispvm.py. Neither file is in the warnings.

| Build | PR (base release4.3) | Commit | Result |
|---|---|---|---|
| 36595528, 12 Dec 12:22 UTC | #1005 (merged as 8c29e525, now in release4.3) | 5e6c1d25 | same 5 warnings, failed |
| 36592482, 12 Dec 08:03 UTC | #1018 (ours, restores the get_power_state docstring rows) | ac008e38 | 1 warning left: the 'qubes-api' toctree entry, failed |
| 36741225, 17 Dec 22:11 UTC | #1045 | dbd18cfb | same 5 warnings, failed |

The release4.3 base d092db8b has no readthedocs status at all (only PRs and main get a build; GitHub statuses of
d092db8b list codecov, maintainer-tag and the GitLab pipeline only). Every recent build of a main-based PR in the
project's build list passed (for example 1042, 1044, 1046, 1047 on 16-18 Dec).

Causes, both on release4.3 before #1045:
- doc/index.rst: release4.3 has 684a72c4 "Update indexes" (parulin, cherry-picked from main 90363e55), which adds
  `qubes-api` to the toctree, but doc/qubes-api.rst comes from "Document the API" (deeff5d9, the head of #751), which
  is on main only.
- get_power_state docstring: release4.3 lost the table header and five rows when #1008 was cherry-picked there
  (#1018's description); #1018 restores them and is still open.

So nothing in #1045 needs to change for this check. Fixing the qubes-api entry on release4.3 would be a separate change
(drop the toctree line or bring doc/qubes-api.rst); this lane prepares nothing for it: it is non-security, and we
already have #1018 open in this repository for the docs.
