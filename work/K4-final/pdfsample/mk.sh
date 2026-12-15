set -e
dnf -y -q install qpdf python3 >/dev/null
cd /out
python3 - <<"PY"
objs=[b"<< /Type /Catalog /Pages 2 0 R >>",b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",None,b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"]
s=b"BT /F1 24 Tf 72 700 Td (Test page) Tj ET"
objs[3]=b"<< /Length %d >>\nstream\n"%len(s)+s+b"\nendstream"
out=b"%PDF-1.4\n"; off=[]
for i,o in enumerate(objs):
    off.append(len(out)); out+=b"%d 0 obj\n"%(i+1)+o+b"\nendobj\n"
x=len(out); out+=b"xref\n0 %d\n0000000000 65535 f \n"%(len(objs)+1)+b"".join(b"%010d 00000 n \n"%o for o in off)
out+=b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n"%(len(objs)+1,x)
open("raw.pdf","wb").write(out)
PY
qpdf raw.pdf plain.pdf
qpdf --encrypt secret secret 256 -- plain.pdf locked.pdf
rm raw.pdf; qpdf --version | head -1; qpdf --show-encryption --password=<redacted> locked.pdf | head -3; sha256sum plain.pdf locked.pdf
