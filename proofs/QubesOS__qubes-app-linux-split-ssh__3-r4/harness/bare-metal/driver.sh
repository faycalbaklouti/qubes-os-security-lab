#!/bin/bash
# driver.sh: the whole bare-metal run, in order; progress in logs/PROGRESS
. /root/e2e/REV-SPLITSSH3-DEMI-20261218/scripts/lib.sh
S=$W/scripts
step() { prog "step: $*"; bash "$S/$1.sh" "${@:2}" > /dev/null 2>> $W/logs/driver.err; prog "done: $*"; }
prog "DRIVER START"
step setup
step tpl-install $TF stock
step tpl-install $TD stock
step scenario $TF stock
step scenario $TD stock
step run-tests $TF tests stock-f44
step run-tests $TD tests stock-d13
step tpl-install $TF fix
step tpl-install $TD fix
step scenario $TF fix
step scenario $TD fix
step run-tests $TF fix fix-f44
step tpl-install $TF tests
step tpl-install $TD tests
step run-tests $TF tests tests-f44
step run-tests $TD tests tests-d13
step tpl-install $TF stock
step run-tests $TF tests revert-f44 test_080_agent_applies_add_options test_090_cli_reload_fails_on_unreadable_options test_100_agent_skips_key_with_unreadable_options
step cleanup
prog "DRIVER END"
