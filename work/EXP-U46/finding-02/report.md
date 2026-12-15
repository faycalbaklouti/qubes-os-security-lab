# finding-02: `is_safe_dep()` lets option-like and URL dependency names into `cache.<dist>.packages`

**Kind:** `bug:low`, hardening, `tracker-only (code analysis, no user report)`. Non-security under the steer: it needs a maintainer to run `qb list-deps update` and commit the result without noticing the entries.
**Component:** `QubesOS/qubes-builderv2` `qubesbuilder/cli/cli_list_deps.py` at `12fc331b832e`.

## What breaks

`qb list-deps run|update` collects build dependencies from component sources (spec `BuildRequires`, `debian/control`, PKGBUILD `makedepends`) and merges them into `cache.<dist>.packages`. `init-cache` then passes those names to `mock --install`, `apt-download-packages` (which calls `apt-get install --download-only "$@"` with no `--`) and `mkarchroot`. `is_safe_dep()` exists to stop shell metacharacters and paths in that output, but its name regex allows a leading `-` and `:`. So it accepts:

```
is_safe_dep('--nogpgcheck') = True
is_safe_dep('-oAPT::Get::AllowUnauthenticated') = True
is_safe_dep('https://attacker.invalid/x-1-1.fc41.x86_64.rpm') = True
```

A component's own dependency metadata can therefore put package-manager options or remote package URLs into the dist-wide chroot cache key, the input of the cache every later build of that dist reuses.

## Patch and tests (`patch/list-deps-safe-dep.patch`, `poc/list-deps-tests.log`)

The name must start with `[A-Za-z0-9_/]`, and `:` is dropped from the allowed name characters. Epochs only appear in versions, which keep `:` in `_VERSION_RE`. Three new rejected cases were added to the existing parametrized test.

| Run | Result |
|---|---|
| stock code + new tests | 3 failed (the new cases), 29 passed |
| patched, full `tests/test_cli_list_deps.py` | 51 passed |

Container `qubesos-ci:latest` on aws2. Not tested end to end with a real `init-cache` (would need a hostile component plus a maintainer commit).
