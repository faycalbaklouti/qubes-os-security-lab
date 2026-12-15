echo "--- vault: where is SecureDrop.asc"
find /run/media/user /run/media -maxdepth 4 -name SecureDrop.asc -exec sha256sum {} \; 2>/dev/null
ls -b /run/media/user/
findmnt -rn -o TARGET,SOURCE | grep /run/media/user/
