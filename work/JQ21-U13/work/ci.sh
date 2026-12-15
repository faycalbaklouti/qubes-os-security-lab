cp -a /src /tmp/w && cd /tmp/w
python3 --version
python3 -m pytest -q -p no:cacheprovider tests/test_executors.py tests/test_functions.py tests/test_objects.py tests/test_scripts.py tests/test_log.py tests/test_plugins.py tests/test_self_upgrade.py 2>&1 | grep -E "FAILED|passed|failed"
