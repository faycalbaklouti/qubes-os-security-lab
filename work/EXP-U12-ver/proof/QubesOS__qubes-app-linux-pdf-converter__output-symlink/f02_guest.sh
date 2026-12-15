#!/bin/bash
# runs in the caller qube as user: $1 = label
L=$1
cd ~ && rm -rf u12v && mkdir -p u12v/build/bundle && cd u12v
echo "SAFE canary $(date +%s)" > ~/u12v/canary.txt
python3 -c "from PIL import Image, ImageDraw; im=Image.new('RGB',(300,200),'white'); ImageDraw.Draw(im).text((20,90),'EXP-U12-ver test page',fill='black'); im.save('build/bundle/doc.pdf')"
ln -s /home/user/u12v/canary.txt build/bundle/doc.trusted.pdf
tar -C build -cf untrusted.tar bundle && rm -rf build
mkdir extracted && tar -C extracted -xf untrusted.tar
echo "[$L] package: $(rpm -q qubes-pdf-converter)"
echo "[$L] /tmp: $(stat -c %d /tmp) home: $(stat -c %d ~)  (different st_dev = different filesystems)"
echo "[$L] archive listing:"; tar -tvf untrusted.tar | sed 's/^/    /'
echo "[$L] canary before: $(cat canary.txt)"
timeout 300 qvm-convert-pdf extracted/bundle/doc.pdf > convert.log 2>&1; echo "[$L] qvm-convert-pdf rc=$?"
tr "\r" "\n" < convert.log | grep -v "^ *$" | tail -4 | sed 's/^/    /'
echo "[$L] canary after: $(head -c 40 canary.txt | tr -c '[:print:]' '.')"
echo "[$L] output: $(ls -l extracted/bundle/ | grep trusted | sed 's/ \+/ /g'); type: $(file -b extracted/bundle/doc.trusted.pdf)"
# regression: plain conversion with no symlink
mkdir plain && python3 -c "from PIL import Image; Image.new('RGB',(300,200),'white').save('plain/a.pdf')"
timeout 300 qvm-convert-pdf plain/a.pdf > plain.log 2>&1; echo "[$L] regression plain/a.pdf rc=$? -> $(file -b plain/a.trusted.pdf); archived: $(ls ~/QubesUntrustedPDFs/ 2>/dev/null | tr '\n' ' ')"
rm -rf ~/QubesUntrustedPDFs
