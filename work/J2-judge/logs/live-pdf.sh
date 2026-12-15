#!/bin/bash
# J2 judge live spot-check (read-only for upstream): pdf-converter in a throwaway qube.
D=/root/completion-20261212/J2-judge
Q=j2-pdf
PLAIN='JVBERi0xLjQKMSAwIG9iago8PCAvVHlwZSAvQ2F0YWxvZyAvUGFnZXMgMiAwIFIgPj4KZW5kb2JqCjIgMCBvYmoKPDwgL1R5cGUgL1BhZ2VzIC9LaWRzIFszIDAgUl0gL0NvdW50IDEgPj4KZW5kb2JqCjMgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAgUiAvTWVkaWFCb3ggWzAgMCAzMDAgMjAwXSAvQ29udGVudHMgNCAwIFIgL1Jlc291cmNlcyA8PCAvRm9udCA8PCAvRjEgNSAwIFIgPj4gPj4gPj4KZW5kb2JqCjQgMCBvYmoKPDwgL0xlbmd0aCAzNiA+PgpzdHJlYW0KQlQgL0YxIDE4IFRmIDIwIDEwMCBUZCAoaGVsbG8pIFRqIEVUCmVuZHN0cmVhbQplbmRvYmoKNSAwIG9iago8PCAvVHlwZSAvRm9udCAvU3VidHlwZSAvVHlwZTEgL0Jhc2VGb250IC9IZWx2ZXRpY2EgPj4KZW5kb2JqCnhyZWYKMCA2CjAwMDAwMDAwMDAgNjU1MzUgZiAKMDAwMDAwMDAwOSAwMDAwMCBuIAowMDAwMDAwMDU4IDAwMDAwIG4gCjAwMDAwMDAxMTUgMDAwMDAgbiAKMDAwMDAwMDI0MSAwMDAwMCBuIAowMDAwMDAwMzI3IDAwMDAwIG4gCnRyYWlsZXIKPDwgL1NpemUgNiAvUm9vdCAxIDAgUiA+PgpzdGFydHhyZWYKMzk3CiUlRU9GCg=='
TITLED='JVBERi0xLjQKMSAwIG9iago8PCAvVHlwZSAvQ2F0YWxvZyAvUGFnZXMgMiAwIFIgPj4KZW5kb2JqCjIgMCBvYmoKPDwgL1R5cGUgL1BhZ2VzIC9LaWRzIFszIDAgUl0gL0NvdW50IDEgPj4KZW5kb2JqCjMgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAgUiAvTWVkaWFCb3ggWzAgMCAzMDAgMjAwXSAvQ29udGVudHMgNCAwIFIgL1Jlc291cmNlcyA8PCAvRm9udCA8PCAvRjEgNSAwIFIgPj4gPj4gPj4KZW5kb2JqCjQgMCBvYmoKPDwgL0xlbmd0aCAzNiA+PgpzdHJlYW0KQlQgL0YxIDE4IFRmIDIwIDEwMCBUZCAoaGVsbG8pIFRqIEVUCmVuZHN0cmVhbQplbmRvYmoKNSAwIG9iago8PCAvVHlwZSAvRm9udCAvU3VidHlwZSAvVHlwZTEgL0Jhc2VGb250IC9IZWx2ZXRpY2EgPj4KZW5kb2JqCjYgMCBvYmoKPDwgL1RpdGxlIChTdW1tYXJ5IFwoUGFnZXM6IDEtNFwpKSA+PgplbmRvYmoKeHJlZgowIDcKMDAwMDAwMDAwMCA2NTUzNSBmIAowMDAwMDAwMDA5IDAwMDAwIG4gCjAwMDAwMDAwNTggMDAwMDAgbiAKMDAwMDAwMDExNSAwMDAwMCBuIAowMDAwMDAwMjQxIDAwMDAwIG4gCjAwMDAwMDAzMjcgMDAwMDAgbiAKMDAwMDAwMDM5NyAwMDAwMCBuIAp0cmFpbGVyCjw8IC9TaXplIDcgL1Jvb3QgMSAwIFIgL0luZm8gNiAwIFIgPj4Kc3RhcnR4cmVmCjQ1MAolJUVPRgo='
exec > $D/live-pdf.log 2>&1
date -u
cleanup(){ echo "## cleanup"; qvm-kill $Q 2>/dev/null; sleep 3; qvm-remove -f $Q; qvm-ls --raw-list | grep -c "^$Q$"; date -u; echo CLEANUP_DONE; }
trap cleanup EXIT
run(){ timeout 900 qvm-run -p --no-gui $Q "$1" 2>&1 | tr '\r' '\n' | grep -v '^\s*$'; }
echo "## dom0: $(cat /etc/qubes-release) $(rpm -q qubes-core-dom0 qubes-pdf-converter-dom0 | tr '\n' ' ')"
grep -rh PdfConvert /etc/qubes/policy.d/ | grep -v '^#'
qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= $Q || exit 1
[ -n "$(qvm-prefs $Q default_dispvm)" ] || qvm-prefs $Q default_dispvm default-dvm
echo "## default_dispvm of $Q: $(qvm-prefs $Q default_dispvm)"
timeout 600 qvm-start $Q || exit 1
echo "## qube versions and filesystems"
run 'rpm -q qubes-pdf-converter poppler-utils python3; echo "/tmp: $(findmnt -n -o FSTYPE,SOURCE -T /tmp)"; echo "/home/user: $(findmnt -n -o FSTYPE,SOURCE -T /home/user)"; grep -n "self.path.rename\|shutil.move" /usr/lib/python3*/site-packages/qubespdfconverter/client.py; grep -n "Pages:" /usr/lib/python3*/site-packages/qubespdfconverter/server.py'
echo "$PLAIN" | timeout 120 qvm-run -p --no-gui $Q 'base64 -d > /tmp/doc.pdf && cp /tmp/doc.pdf /home/user/control.pdf && cp /tmp/doc.pdf /tmp/doc2.pdf && sha256sum /tmp/doc.pdf'
echo "$TITLED" | timeout 120 qvm-run -p --no-gui $Q 'base64 -d > /home/user/titled.pdf && pdfinfo /home/user/titled.pdf | grep -E "^(Title|Pages)"'
echo "## TEST 1 (stock package): qvm-convert-pdf /tmp/doc.pdf  [PDF on tmpfs, home on another filesystem]"
date -u
run 'qvm-convert-pdf /tmp/doc.pdf; echo "exit code: $?"; echo "-- /tmp:"; ls -1 /tmp/doc.*; echo "-- ~/QubesUntrustedPDFs:"; ls -1 /home/user/QubesUntrustedPDFs 2>&1'
echo "## TEST 2 control (stock package): qvm-convert-pdf ~/control.pdf  [same filesystem]"
date -u
run 'qvm-convert-pdf /home/user/control.pdf; echo "exit code: $?"; echo "-- home:"; ls -1 /home/user/*.pdf; echo "-- ~/QubesUntrustedPDFs:"; ls -1 /home/user/QubesUntrustedPDFs 2>&1'
echo "## TEST 3 (stock package): qvm-convert-pdf ~/titled.pdf  [Title: Summary (Pages: 1-4)]"
date -u
run 'qvm-convert-pdf /home/user/titled.pdf; echo "exit code: $?"; echo "-- home:"; ls -1 /home/user/*.pdf'
echo "## TEST 4 (installed client.py with the one-line change, edited in this throwaway qube only): qvm-convert-pdf /tmp/doc2.pdf"
date -u
run 'f=$(ls /usr/lib/python3*/site-packages/qubespdfconverter/client.py); sudo sed -i "s/self.path.rename(Path(archive, self.path.name))/shutil.move(self.path, Path(archive, self.path.name))/" $f; grep -n "def _archive" -A3 $f; qvm-convert-pdf /tmp/doc2.pdf; echo "exit code: $?"; echo "-- /tmp:"; ls -1 /tmp/doc2.*; echo "-- ~/QubesUntrustedPDFs:"; ls -1 /home/user/QubesUntrustedPDFs 2>&1'
date -u
echo TESTS_DONE
