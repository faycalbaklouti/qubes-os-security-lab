
R=/srv/qubes-lab/repos
cd $R/qubes-core-qrexec; git show 205db68abd6d89dff1bc03bce8ce0c88749b7248:libqrexec/qrexec.h | sed -n '40,43p' | cat -n
git log -1 --format='%H %s' 4fe2cee; git log -1 --format='%H %s' 0a3835f
cd $R/qubes-core-admin; printf 'core-admin main version: '; git show origin/main:version; printf 'release4.3 version: '; git show origin/release4.3:version
git show c62902d2bb4b --stat --format='%H %ad %s' --date=short | head -3
git merge-base --is-ancestor c62902d2bb4b origin/release4.3 && echo "c62902d2 in release4.3" || echo "c62902d2 not in release4.3"
