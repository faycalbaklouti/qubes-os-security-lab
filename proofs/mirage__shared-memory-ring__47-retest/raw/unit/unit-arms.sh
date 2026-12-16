#!/bin/bash
cd /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/tmp/pr47/smr
echo "date_utc: $(date -u +%FT%TZ)"; echo "ocaml: $(ocaml -version)"; echo "dune: $(dune --version)"; echo "lwt-dllist (vendored for the build): $(git -C vendor/lwt-dllist rev-parse HEAD)"
arm() { name=$1; to=$2; shift 2; echo; echo "===== $name"; git checkout -q -f pr47; git checkout -q pr47 -- lib/ring.ml; "$@"; echo "lib/ring.ml from: $(git hash-object lib/ring.ml)"; rm -rf _build; timeout $to dune runtest > /tmp/pr47-arm.log 2>&1; rc=$?; grep -E 'Ran:|^OK|FAILED|Error: ring|Failure: ring|^Error' /tmp/pr47-arm.log; echo "dune_runtest_exit=$rc$( [ $rc = 124 ] && echo ' (timeout '$to's: killed)')"; }
arm "#47 head f1f4c823 (dune runtest, as CI)" 600 true
arm "main lib/ring.ml (8278e6ea) with #47 tests" 120 git checkout -q origin/main -- lib/ring.ml
arm "#46 lib/ring.ml (7b0bbbc2) with #47 tests" 120 git checkout -q pr46 -- lib/ring.ml
git checkout -q -f pr47
echo "date_utc_end: $(date -u +%FT%TZ)"
