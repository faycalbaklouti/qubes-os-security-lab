#!/bin/bash
# EXP-U27-ver: which local container image can build and unit-test qubes-core-admin without network?
for img in localhost/secnative-builder:f41 localhost/track-c-8481-f41:latest localhost/nv-kernel-build:f41 localhost/gpuhang-sec-builder:f41; do
  echo "== $img"
  timeout 90 podman run --rm --network none $img bash -c 'cat /etc/fedora-release; rpm -q rpm-build make python3-devel python3-setuptools python3-sphinx python3-lxml python3-libvirt python3-pyyaml python3-docutils python3-jinja2 python3-pytest systemd-rpm-macros git-core python3-dbus 2>&1 | tr "\n" " "; echo' 2>&1 | tail -3
done
podman images --format '{{.Repository}}:{{.Tag}}' | grep -i -E "fedora|f41|fc41" | head
