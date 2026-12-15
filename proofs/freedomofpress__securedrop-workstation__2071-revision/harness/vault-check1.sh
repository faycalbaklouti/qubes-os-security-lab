echo "--- where the key went (base, first CLÉ attempt)"
find /run/media/user/CL -ls
sha256sum /run/media/user/CL/lost+found/SecureDrop.asc
ls -la "/run/media/user/CLÉ"
findmnt -n -o TARGET,SOURCE,FSTYPE --target /run/media/user/CL/lost+found
sudo rm -rf /run/media/user/CL
sudo rmdir "/run/media/user/CLÉ/lost+found" /run/media/user/EXTDISK/lost+found
echo "--- after cleanup"
ls -b /run/media/user/ "/run/media/user/CLÉ" /run/media/user/EXTDISK
