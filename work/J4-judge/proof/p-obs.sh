# runs in the client qube as user
cd ~; rm -rf QubesUntrustedPDFs locked* plain*; cp /tmp/j4/locked.pdf /tmp/j4/plain.pdf .
echo "$(rpm -q qubes-pdf-converter); $(rpm -q qpdf)"
echo "\$ pdfinfo -upw secret locked.pdf | grep Encrypted"; pdfinfo -upw secret locked.pdf | grep Encrypted
echo "\$ qvm-convert-pdf --password secret locked.pdf"
timeout 300 qvm-convert-pdf --password secret locked.pdf 2>&1 | tr '\r' '\n' | sed 's/\x1b\[A//g' | grep -v '^ *$' | awk '!seen[$0]++'; echo "exit code: ${PIPESTATUS[0]}"
echo "\$ ls"; ls -1 ~ | grep -E "locked|Untrusted"; ls -1 ~/QubesUntrustedPDFs 2>/dev/null | sed 's/^/QubesUntrustedPDFs\//'
if [ -e locked.trusted.pdf ]; then echo "\$ pdfinfo locked.trusted.pdf (no password)"; pdfinfo locked.trusted.pdf 2>&1 | grep -E "Incorrect|Pages|Encrypted"; echo "\$ pdfinfo -upw secret locked.trusted.pdf"; pdfinfo -upw secret locked.trusted.pdf 2>&1 | grep -E "Pages|Encrypted"; fi
echo "\$ qvm-convert-pdf plain.pdf   # regression: no password"
timeout 300 qvm-convert-pdf plain.pdf 2>&1 | tr '\r' '\n' | sed 's/\x1b\[A//g' | grep -v '^ *$' | awk '!seen[$0]++'; echo "exit code: ${PIPESTATUS[0]}"
pdfinfo plain.trusted.pdf 2>&1 | grep -E "Pages|Encrypted"
