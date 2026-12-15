
R=/srv/qubes-lab/repos
cd $R/qubes-app-linux-usb-proxy; git show -s --format='%H%n%an %ad%n%B' --date=iso 9d4e53d
cd $R/qubes-core-qrexec
echo "== qrexec log 205db68..main (all)"; git log --format='%h %ad %an %s' --date=short 205db68a..origin/main | head -40
echo "== 662cbf0"; git show -s --format='%H%n%an %ad%n%B' --date=iso 662cbf0; git show 662cbf0 --stat | tail -5; git show 662cbf0 -- qubes-rpc-dom0/policy.RegisterArgument | head -60
echo "== pr/244 merge"; git show -s --format='%H %ad %B' --date=iso 4fe2cee | head -12
echo "== dbc3ac8"; git show -s --format='%B' dbc3ac8 | head -30; git show dbc3ac8 --stat | tail -6
echo "== is 205db68 an ancestor of main"; git merge-base --is-ancestor 205db68 origin/main && echo yes
echo "== daemon recv of trigger params on main"; git show origin/main:daemon/qrexec-daemon.c | grep -n -E 'params4|handle_vchan_error|libvchan_recv' | head -20
