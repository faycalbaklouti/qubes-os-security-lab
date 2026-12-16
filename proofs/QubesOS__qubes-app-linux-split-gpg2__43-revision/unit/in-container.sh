set -u
gpg --version | head -1; python3 --version
for t in main c1 c2 c3 arm-base; do
    rm -rf /w && cp -a "/arms/$t" /w && cd /w && rm -rf build
    if [ "$t" = arm-base ]; then
        USER=root timeout 300 python3 -m unittest -v splitgpg2.test_server.TC_Server.test_015_key_usage > "/out/$t-test015.log" 2>&1
        echo "$t test_015 exit=$?"; grep -E '^(AssertionError|Ran|OK|FAILED)' "/out/$t-test015.log"
    else
        ENABLE_SLOW_TESTS=1 USER=root timeout 900 ./run-tests.sh > "/out/$t-tests.log" 2>&1
        echo "$t suite exit=$?"; grep -E '^(Ran|OK|FAILED)' "/out/$t-tests.log"; grep -E '^(FAIL|ERROR):|skipped ' "/out/$t-tests.log" | head -5
    fi
done
GNUPGHOME=$(mktemp -d) && export GNUPGHOME
printf 'Key-Type: RSA\nKey-Length: 2048\nKey-Usage: cert,sign\nSubkey-Type: RSA\nSubkey-Length: 2048\nSubkey-Usage: renc\nName-Real: Joe Tester\nName-Email: renc@example.org\nExpire-Date: 0\n%%no-protection\n%%commit\n' \
    | gpg --batch --gen-key --expert > /out/renc-batch-keygen.log 2>&1
echo "batch key generation with Subkey-Usage: renc exit=$?"; tail -3 /out/renc-batch-keygen.log
