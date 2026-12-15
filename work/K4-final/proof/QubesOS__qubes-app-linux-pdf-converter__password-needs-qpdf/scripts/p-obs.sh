# runs in the client qube as user, in ~ ; raw terminal output is saved in ~/raw-*.txt, the cleaned view
# (carriage-return progress updates split into lines, cursor-up escapes removed, repeated lines dropped) is printed
cd ~; rm -rf QubesUntrustedPDFs locked* plain* raw-*; cp /tmp/k4/locked.pdf /tmp/k4/plain.pdf .
echo "$(rpm -q qubes-pdf-converter); $(rpm -q qpdf)"
echo "\$ pdfinfo locked.pdf | grep -E 'Error|Encrypted'"; pdfinfo locked.pdf 2>&1 | grep -E "Error|Encrypted"
echo "\$ pdfinfo -upw secret locked.pdf | grep Encrypted"; pdfinfo -upw secret locked.pdf | grep Encrypted
echo "\$ qvm-convert-pdf --password secret locked.pdf"
timeout 300 qvm-convert-pdf --password secret locked.pdf > raw-locked.txt 2>&1; rc=$?
tr '\r' '\n' < raw-locked.txt | sed 's/\x1b\[A//g' | grep -v '^ *$' | awk '!seen[$0]++'; echo "(exit $rc)"
echo "\$ ls"; ls
if [ -e locked.trusted.pdf ]; then
  echo "\$ pdfinfo locked.trusted.pdf | grep -E 'Error|Encrypted'"; pdfinfo locked.trusted.pdf 2>&1 | grep -E "Error|Encrypted"
  echo "\$ pdfinfo -upw secret locked.trusted.pdf | grep -E 'Pages|Encrypted|Producer'"; pdfinfo -upw secret locked.trusted.pdf 2>&1 | grep -E "Pages|Encrypted|Producer"
fi
echo "\$ qvm-convert-pdf plain.pdf   # regression: a PDF without a password"
timeout 300 qvm-convert-pdf plain.pdf > raw-plain.txt 2>&1; rc=$?
tr '\r' '\n' < raw-plain.txt | sed 's/\x1b\[A//g' | grep -v '^ *$' | awk '!seen[$0]++'; echo "(exit $rc)"
echo "\$ pdfinfo plain.trusted.pdf | grep -E 'Pages|Encrypted'"; pdfinfo plain.trusted.pdf 2>&1 | grep -E "Pages|Encrypted"
