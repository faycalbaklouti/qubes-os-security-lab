set -u
W=/tmp/pdf67-v5; rm -rf $W; mkdir -p $W
cd /srv/lanes/RESUBMIT-V3-app-linux-pdf-converter/tmp/repo
for a in base:7ea66b6 fix:812e1f9 head:2e523a5; do n=${a%%:*}; c=${a#*:}; mkdir $W/$n; git archive $c | tar -m -x -C $W/$n; done
mkdir $W/revert; git archive 2e523a5 | tar -m -x -C $W/revert; git show 7ea66b6:qubespdfconverter/client.py > $W/revert/qubespdfconverter/client.py
chmod -R a+rwX $W
echo "# CI test command as user nobody, $(python3 --version), $(date -u +%FT%TZ)"
echo "# python3 -m coverage run -m unittest discover -p test_\*.py -v -s qubespdfconverter -t ."
echo "# base = main 7ea66b6; fix = 812e1f9; head = 2e523a5 (tree $(git rev-parse 2e523a5^{tree}))"
echo "# revert = head with client.py from main"
for n in base fix head revert; do
  echo "## arm $n"
  (cd $W/$n && sudo -u nobody env HOME=/tmp COVERAGE_FILE=/tmp/pdf67-v5/$n.cov python3 -m coverage run -m unittest discover -p 'test_*.py' -v -s qubespdfconverter -t . 2>&1) > $W/$n.log
  grep -E 'test_01[45]_archive.*(ok|ERROR|FAIL)$' $W/$n.log
  grep -E '^(ERROR|FAIL):|^OSError|^AssertionError|^Ran |^OK|^FAILED' $W/$n.log
done
for n in base head; do echo "## pylint $n (--rcfile=.pylintrc)"; (cd $W/$n && /srv/lanes/RESUBMIT-V3-app-linux-pdf-converter/tmp/venv/bin/python -m pylint --rcfile=.pylintrc qubespdfconverter 2>&1 | grep -E 'E[0-9]{4}|W[0-9]{4}|C[0-9]{4}|rated'); done
