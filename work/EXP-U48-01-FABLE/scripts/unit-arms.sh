#!/bin/bash
# Three-arm unit-test run inside a Fedora 44 container: /arms/{base,fix,revert,main}/contrib/qubes are prepared by the caller.
set -u
dnf -q -y install python3-pytest openssl >/dev/null 2>&1
echo "container: $(. /etc/os-release; echo "$PRETTY_NAME"), $(python3 --version), $(openssl version)"
for arm in base fix revert; do
  echo
  echo "=== arm=$arm: $(cat /arms/$arm/ARM)"
  cd /tmp && rm -rf q && cp -r /arms/$arm/contrib/qubes q && cd q
  echo "$ PYTHONPATH=src python3 -m pytest -v -k handle_metadata test/"
  PYTHONPATH=src python3 -m pytest -v -k handle_metadata -p no:cacheprovider test/ 2>&1 | grep -E '::|passed|failed|AssertionError|Error:' | head -20
done
for arm in main fix; do
  echo
  echo "=== full suite, arm=$arm: $(cat /arms/$arm/ARM)"
  cd /tmp && rm -rf q && cp -r /arms/$arm/contrib/qubes q && cd q
  echo "$ PYTHONPATH=src python3 -m pytest -q test/"
  PYTHONPATH=src python3 -m pytest -q -p no:cacheprovider test/ 2>&1 | tail -1
done
