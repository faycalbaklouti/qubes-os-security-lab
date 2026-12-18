#!/bin/bash
# driver3.sh: the steps left after the pause for the shape review (round 3 found a broken setup order in test_090; the tests
# commit was amended and its packages rebuilt; the fix commit and its packages are unchanged). The fix-f44 run is redone:
# its first run hit a broken qubes.xml load (dying domains of another lane) and tested nothing.
. /root/e2e/REV-SPLITSSH3-DEMI-20261218/scripts/lib.sh
S=$W/scripts
step() { prog "step: $*"; bash "$S/$1.sh" "${@:2}" > /dev/null 2>> $W/logs/driver.err; prog "done: $*"; }
prog "DRIVER3 START (packages $(sha256sum $W/pkgs/SHA256SUMS | cut -c1-12))"
step run-tests $TF fix fix-f44
step tpl-install $TF tests
step tpl-install $TD tests
step run-tests $TF tests tests-f44
step run-tests $TD tests tests-d13
step tpl-install $TF stock
step run-tests $TF tests revert-f44 test_080_agent_applies_add_options test_090_cli_reload_fails_on_unreadable_options test_100_agent_skips_key_with_unreadable_options
step cleanup
prog "DRIVER3 END"
