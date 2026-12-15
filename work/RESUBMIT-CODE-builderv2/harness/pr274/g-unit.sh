. ~/g-lib.sh
for t in ${TREES:-basetest fixed reverted}; do
    tree $t
    echo "\$ QUBES_EXECUTOR_DISPVM=qubes-builder-dvm ./run-tests.sh tests/test_executors.py -k 'test_qubes_copy_out_extra_entry or test_qubes_copy_out_unwritable_destination'"
    ./run-tests.sh tests/test_executors.py -k 'test_qubes_copy_out_extra_entry or test_qubes_copy_out_unwritable_destination' > ~/unit-$t.log 2>&1
    echo "exit=$?"
    sed 's/\x1b\[[0-9;]*m//g' ~/unit-$t.log | grep -E '^(PASSED|FAILED|ERROR) |Failed: DID NOT RAISE|^E  |=+ .*(passed|failed|error).* =+$' | head -12
done
