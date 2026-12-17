
set -u
R=/srv/qubes-lab/repos/qubes-core-admin
echo "#### commits introducing wants_arg / dest_adminvm"
git -C $R log --format='%h %ad %cd %an %s' --date=short -S 'dest_adminvm' origin/main -- qubes/api/__init__.py qubes/api/admin.py | head
git -C $R log --format='%h %ad %cd %an %s' --date=short -S 'wants_arg' origin/main -- qubes/api/__init__.py | head
echo "#### reboot commit"; git -C $R show --stat --format='%h %ad %cd %an %s%n%b' 56b3b941 | head -40
echo "#### pr merges dates"; for c in d6f47cb4 593b38eb 8dbe9275; do git -C $R log -1 --format='%h %cd %s' $c; git -C $R log --format='   %h %an %s' $c^1..$c^2 | head -12; done
