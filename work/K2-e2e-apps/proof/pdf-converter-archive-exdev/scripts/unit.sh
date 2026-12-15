#!/bin/bash
dnf -y -q install python3-pytest python3-click python3-pillow python3-tqdm python3-magic poppler-utils GraphicsMagick qpdf git >/dev/null 2>&1
git config --global --add safe.directory "*"
useradd -u 1000 -m tester 2>/dev/null
for v in main exdev pages; do
  rm -rf /home/tester/$v; git clone -q /lane/src/qubes-app-linux-pdf-converter /home/tester/$v
  cd /home/tester/$v; git -c user.name=b -c user.email=b@l am -q $(case $v in exdev) echo /kits/pdf-converter-archive-exdev/patch/*.patch;; pages) echo /kits/pdf-converter-pages-metadata/patch/*.patch;; esac) 2>/dev/null
  chown -R tester /home/tester/$v
  echo "## $v $(git log --oneline -1)"
  runuser -u tester -- python3 -m pytest -q -p no:cacheprovider qubespdfconverter/tests 2>&1 | tail -4
done
cd /home/tester/main
for p in /kits/pdf-converter-archive-exdev/patch/*.patch /kits/pdf-converter-pages-metadata/patch/*.patch; do
  echo "## new test from $(basename $p) on main (expected to fail):"
  git checkout -q -- . ; git apply --include="*/tests/*" $p; chown -R tester .
  runuser -u tester -- python3 -m pytest -q -p no:cacheprovider qubespdfconverter/tests -k "TC_Archive or ignores_pages_in_metadata" 2>&1 | tail -3
done
