#!/bin/bash
/fix/out/scripts/run_before_after.sh > /fix/out/asan-before-after.log 2>&1
/fix/out/scripts/run_regression_all.sh > /fix/out/regression.log 2>&1
echo EVERYTHING-DONE > /fix/out/everything.done
