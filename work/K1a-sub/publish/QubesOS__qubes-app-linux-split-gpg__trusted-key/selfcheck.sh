# Am I affected? Run as the backend's user in the Split GPG backend qube.
# Prints the fingerprint of every key that GnuPG treats as ultimately
# trusted although the owner never set that trust (no ":6:" entry in
# --export-ownertrust). No output means nothing was planted.
comm -23 \
  <(gpg --batch --with-colons --list-keys 2>/dev/null |
      awk -F: '$1=="pub"{u=($9=="u")} $1=="fpr"&&u{print $10; u=0}' | sort) \
  <(gpg --batch --export-ownertrust 2>/dev/null | awk -F: '$2==6{print $1}' | sort)
