#!/bin/bash
# Runs inside the l1c-pdf Fedora 44 container (/src = converter checkout).
# Converts a benign one-page PDF whose Title is "Summary (Pages: 1-4)"
# with the real client and the real server (stand-in for the disposable).
set -u
cat > /usr/local/bin/qrexec-client-vm <<'EOF'
#!/bin/sh
cd /src && exec python3 -m qubespdfconverter.server
EOF
chmod +x /usr/local/bin/qrexec-client-vm
ln -sf /usr/local/bin/qrexec-client-vm /usr/bin/qrexec-client-vm
mkdir -p /home/user/docs
cd /home/user/docs
gm convert -size 300x200 xc:white plain.pdf
python3 - <<'PY'
src = open("plain.pdf", "rb").read()
# add an Info dictionary with the title via an incremental update
import re
size = int(re.findall(rb"/Size (\d+)", src)[-1])
root = re.findall(rb"/Root (\d+ \d+ R)", src)[-1]
prev = int(re.findall(rb"startxref\s+(\d+)", src)[-1])
obj = b"%d 0 obj\n<< /Title (Summary \\(Pages: 1-4\\)) >>\nendobj\n" % size
off = len(src) + 1
body = b"\n" + obj
xref = len(src) + len(body)
tail = (b"xref\n%d 1\n%010d 00000 n \ntrailer\n<< /Size %d /Root %s /Info %d 0 R /Prev %d >>\nstartxref\n%d\n%%%%EOF\n"
        % (size, off, size + 1, root, size, prev, xref))
open("report.pdf", "wb").write(src + body + tail)
PY
echo "## $(rpm -q poppler-utils)"
pdfinfo report.pdf | head -3
echo "## qvm-convert-pdf report.pdf"
(cd /src && HOME=/home/user PYTHONPATH=/src python3 -m qubespdfconverter.client /home/user/docs/report.pdf) 2>&1 | tr '\r' '\n' | grep -v '^\s*$' | tail -4
echo "exit code: ${PIPESTATUS[0]}"
ls -1 /home/user/docs
