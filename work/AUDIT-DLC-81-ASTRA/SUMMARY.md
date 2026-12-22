I would hold the change for two regressions. A remote standalone qube can lose its Start shortcut on refresh, and template lookup fails with the server objects used in integration tests. `REVIEW.md` ranks these and six non-blocking findings. The counts cover engineering checks only, not a security sign-off.

## Revisions and scope

The supplied lab repository directory was absent. I copied both input diffs and snapshots from the lab and used read-only local mirrors as clone sources. I did not fetch the PR tip from GitHub. The desktop head object itself was unavailable in the mirror.

I applied the textual changes to `992d022cd39bc4523d67d62d52f2f4374b6ff0e1`. The diff marked 20 binary deletions without full indices. I checked the original blobs before removing those files in scratch. All 24 deleted and 11 resulting file hashes matched the snapshot for `496945d1cec977c2660b83a8d3ca480451595a98`. The staged tree was `4964b17ac375112928f39fb569b4789f7304e992`. The diff totals matched: 35 paths, 734 additions and 45 deletions.

I checked out client head `02e525b17b89d25992e4735cfc92c494bc1b94c4` and checked the supplied companion diff in reverse without modifying the tree. That commit still reports 4.4.2. Release 4.4.3 (`5b0fa85`) includes its merge. Core-admin was `e4f81ba1`, and linux-utils was `3272160c`. See `logs/verified.log`, `logs/manifest.log` and the input snapshots in the sibling inputs directory.

## Results

| Check | Result | Evidence under logs/ |
| --- | --- | --- |
| Menu suite with companion head | 40 passed | menus.log |
| Menu suite with minimum release | 40 passed, same cases | minimum-client.log |
| Changed companion modules | 89 passed | companion.log |
| Extra menu checks | 1 passed, 5 failed | ordinary.py, ordinary.log, base-start.log |
| Offline server object lookup | Base passed, PR failed | core-base.log, core-head.log |
| Icon-only RPM transaction | Upgrade left 19 obsolete icons | icons.spec, icons-build.log, icons-system.log |
| Queue request counts | 1,122 vs 34 template reads for 32 children | queue.log |
| Staged installation | Manifest and command entry points checked | manifest.log, staged-cli.log, wrapper.log |

The overall test result is fail because the added checks exposed defects. No upstream test failed. The first coverage run excluded the extension by configuration. With the extension included, statement coverage was 79% for menus, 76% for receive and 55% for the extension.

I used Python 3.12 offline and a disposable RPM root. The counts are API calls, not timings. I did not test live qrexec policy, isolation, hostile inputs or resource exhaustion. No product edits, commits, posts, pushes, queue entries or VM launches.

## Setup notes

The initial clone and fetch errors in `source.log` and `objects.log` concern the absent desktop head object. The staged command initially lacked the temporary module path (`install.log`). With that path set, both help screens and version checks worked. The first manifest check expected only files, but the package includes a test-data directory. `manifest.log` checks both types. Missing `dh-python` and `python3-all-dev` precluded a full Debian build.

The first icon sandbox lacked a root account (`icons-upgrade.log`), so I discarded that result. `icons-system.log` uses a fresh root with a root account and the system icon directory. The test packages contain only the icon payload and relevant scriptlets. The RPM assertion fails because the obsolete copy exists.

I split a dense sentence in the server regression and shortened the summary disclosure after the style check flagged them.

## Model provenance

Every completed assistant message in the lane transcript used the model named below. No fallback model or subagent contributed. I wrote no upstream patch and made no claim of cross-family verification. `logs/lane-notes.txt` records the loaded skills and host setting.

Written with AI assistance: GPT-6.3 Astra handled input verification, review, harnesses, tests, ranking and both reports without human verification.
