#!/bin/bash
cd /src/qubes-core-admin
export QUBES_TEST_SKIP_DEP=1
./run-tests -q -p no:cacheprovider "$@"
