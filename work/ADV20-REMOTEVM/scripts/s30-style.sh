set -u
R=/srv/qubes-lab/runs/completion-20261212
cd $R/ADV20-REMOTEVM/src/qubes-core-qrexec
echo "### StringPolicy/TestPolicy idioms in TC_40_evaluate"
grep -n -E 'StringPolicy\(|TestPolicy\(|policy = ' $R/ADV20-REMOTEVM/src/tests-parser-main.py | sed -n '1,25p'
sed -n '2060,2100p' $R/ADV20-REMOTEVM/src/tests-parser-main.py
echo "### tail of the RemoteVM tests (134) and class end"
sed -n '2686,2736p' $R/ADV20-REMOTEVM/src/tests-parser-main.py
echo "### imports at top of the test file"
sed -n '1,36p' $R/ADV20-REMOTEVM/src/tests-parser-main.py | grep -n -E 'import|from'
echo "### parser.py imports"
sed -n '20,66p' $R/ADV20-REMOTEVM/src/parser-main.py | grep -n -E 'import|from|uuid_to_name'
echo "### recent upstream commit subjects (style)"
git log --format='%h %an: %s' -n 14 origin/main -- qrexec/policy/parser.py qrexec/tests/policy/parser.py
echo "### our earlier qrexec patch header (trailers/style)"
sed -n '1,30p' $R/EXP-U17-rev/patches/finding-02-qubes-core-qrexec.patch 2>/dev/null | cut -c1-160
