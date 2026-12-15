Updating a disposable template's firewall rules or tags does not mark already-preloaded disposables outdated, so the next `qvm-run --dispvm` hands out a preloaded qube running stale firewall rules or old tags.

Compare firewall rules and non-system tags in `is_preload_outdated()` and refresh waiting preloads on template firewall or tag changes. Without #1000, a waiting preload whose template has custom firewall rules will also be replaced after a `qubesd` restart.

Tested in Fedora 45 (new firewall, tag, and refresh tests fail on `main`, pass with fix; `pylint 4.2` `10.00/10`, `black -l80`, `mypy`, `0` merge conflicts with #989, #999, #1000, #1010, #1011). Not run live for this exact commit (bug observed live in Trace 09).

Fixes QubesOS/qubes-issues#11372

Written with AI assistance.
