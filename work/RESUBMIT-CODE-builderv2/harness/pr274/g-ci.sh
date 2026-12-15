. ~/g-lib.sh
sudo systemctl start docker && sudo chmod 666 /var/run/docker.sock && docker pull -q fedora:latest
T="tests/test_executors.py tests/test_functions.py tests/test_objects.py tests/test_scripts.py tests/test_log.py tests/test_plugins.py tests/test_self_upgrade.py"
for t in ${TREES:-basetest fixed}; do
    tree $t
    echo "\$ QUBES_EXECUTOR_DISPVM=qubes-builder-dvm ./run-tests.sh $T"
    timeout 3600 ./run-tests.sh $T > ~/ci-$t.log 2>&1
    echo "exit=$?"
    sed 's/\x1b\[[0-9;]*m//g' ~/ci-$t.log | grep -E '^(FAILED|ERROR) |=+ .*(passed|failed|error).* =+$' | tail -40
done
