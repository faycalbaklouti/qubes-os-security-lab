gpg --version | head -1
cp -a /src /w && cd /w && USER=root timeout 150 python3 -m unittest -v splitgpg2.test_scratch_hidden.HiddenRecipient.test_hidden > /out/deb12-main-hidden.log 2>&1; echo "exit=$?"; grep -E '^RESULT|Ran|^OK|FAILED' /out/deb12-main-hidden.log; grep -E 'C >>>: (SCD|SETKEY|PKDECRYPT|HAVEKEY|KEYINFO)' /out/deb12-main-hidden.log | head -12
