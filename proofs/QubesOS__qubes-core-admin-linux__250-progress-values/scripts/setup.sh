#!/bin/bash
# Create the two throwaway templates for the #250 live run (or reuse the ones this lane created) and install the
# test hook in them.
set -eu
D=/var/tmp/rcal250
for q in test-upd-odd test-upd-normal; do
    if qvm-check -q $q 2>/dev/null; then
        grep -q "RESUBMIT-CODE-core-admin-linux NOTE START: throwaway templates test-upd-odd and test-upd-normal" /root/e2e/SWAP.log ||
            { echo "$q exists and was not created by this lane"; exit 1; }
        echo "$q: reusing the template this lane created"
    else
        qvm-clone -q fedora-44-xfce $q
        qvm-prefs $q netvm ''
    fi
done
printf 'nan\n   \n250\n-3\n20.0\ninf\n40.0\n100.0\n<EOF>\n' > $D/progress.odd
printf '25.0\n50.0\n75.0\n100.0\n<EOF>\n' > $D/progress.normal
for q in test-upd-odd test-upd-normal; do
    qvm-start -q $q
    site=$(qvm-run -p -u root $q "python3 -c 'import sysconfig; print(sysconfig.get_paths()[\"purelib\"])'")
    qvm-run -p -u root $q "mkdir -p $site && cat > $site/sitecustomize.py" < $D/test_sitecustomize.py
    qvm-run -p -u root $q "python3 -c 'import sitecustomize; print(\"   hook loads from\", sitecustomize.__file__)'"
done
qvm-run -p -u root test-upd-odd "cat > /etc/test-progress" < $D/progress.odd
qvm-run -p -u root test-upd-normal "cat > /etc/test-progress" < $D/progress.normal
qvm-shutdown --wait test-upd-odd test-upd-normal
qvm-ls --raw-data --fields NAME,CLASS,STATE,NETVM test-upd-odd test-upd-normal
