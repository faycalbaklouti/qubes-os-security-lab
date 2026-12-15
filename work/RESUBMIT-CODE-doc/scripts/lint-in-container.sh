#!/bin/bash
set -u
L=/srv/lanes/RESUBMIT-CODE-doc
python -m pip install --no-cache-dir sphinx-lint==1.1.0 > $L/logs/lint-pip.txt 2>&1; echo "pip install sphinx-lint exit $?"
echo "sphinx-lint $(python -m pip show sphinx-lint 2>/dev/null | sed -n 's/^Version: //p')"
for pair in origin-main:user/how-to-guides/backup-emergency-restore-v4.rst doc-emergency-restore-verify:user/how-to-guides/backup-emergency-restore-v4.rst origin-main:user/security-in-qubes/firewall.rst doc-connecttcp-port:user/security-in-qubes/firewall.rst; do
  n=${pair%%:*}; f=${pair#*:}
  cd $L/sphinx/wt-$n && echo "LINT $n $f: $(sphinx-lint $f 2>&1 | tr '\n' ' ') (exit ${PIPESTATUS[0]})"
done
