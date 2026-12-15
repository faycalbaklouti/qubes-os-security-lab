#!/bin/bash
set -u; D=/srv/lanes/EXP-U51/tmp/kali; rm -rf $D; mkdir -p $D; cd $D; export GNUPGHOME=$D/gnupg; mkdir -m 700 gnupg
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "### guide step 1: gpg --keyserver hkps://keys.openpgp.org --recv-key 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6"
timeout 60 gpg -q --keyserver hkps://keys.openpgp.org --recv-key 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6 2>&1 | tail -3
gpg --export 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6 > guide-key.gpg; ls -l guide-key.gpg
echo "### the guide's key from a keyserver that keeps user IDs (keyserver.ubuntu.com), to test the key itself"
timeout 60 gpg -q --keyserver hkps://keyserver.ubuntu.com --recv-key 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6 2>&1 | tail -2
gpg --list-keys --with-fingerprint 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6 2>&1 | sed -n '1,4p'
gpg --export 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6 > guide-key.gpg; ls -l guide-key.gpg | awk '{print $5, $9}'
curl -sL -o InRelease https://http.kali.org/kali/dists/kali-rolling/InRelease; ls -l InRelease | awk '{print $5, $9}'; grep -m3 -E '^(Origin|Suite|Date):' InRelease
echo "--- verified with the guide's key only"
gpgv --keyring ./guide-key.gpg InRelease > out1.txt 2>&1; echo "gpgv rc=$?"; tail -4 out1.txt
curl -s -o kali-archive-keyring.gpg https://archive.kali.org/archive-keyring.gpg; sha1sum kali-archive-keyring.gpg
echo "--- verified with Kali's current keyring"
gpgv --keyring ./kali-archive-keyring.gpg InRelease > out2.txt 2>&1; echo "gpgv rc=$?"; tail -4 out2.txt
cd /; rm -rf $D
