cd ~/proof
echo '$ qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt'
qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt 2>&1
echo "verify rc=$?"
echo '$ git -C demo verify-commit HEAD'
git -C demo verify-commit HEAD 2>&1
echo "verify-commit rc=$?"
