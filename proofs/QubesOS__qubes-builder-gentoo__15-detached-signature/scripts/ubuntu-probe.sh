#!/bin/bash
# The GnuPG home probe on Ubuntu 24.04's own gnupg. usage (in ubuntu:24.04): ubuntu-probe.sh <e2e dir> <keys dir>
apt-get update -qq > /dev/null 2>&1
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq gnupg > /dev/null 2>&1
gpg --version | head -1
bash "$1/gpg-home-probe.sh" "$2"
