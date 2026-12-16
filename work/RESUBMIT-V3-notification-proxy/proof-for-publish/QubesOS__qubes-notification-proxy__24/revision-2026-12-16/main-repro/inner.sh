set -e
cat > /etc/yum.repos.d/qubes.repo <<'EOF'
[qubes-vm-r4.3-current]
name=Qubes OS r4.3 VM current
baseurl=https://yum.qubes-os.org/r4.3/current/vm/fc41
gpgcheck=0
enabled=1
EOF
dnf -q -y install cargo rust gcc git qubes-utils-devel dbus-daemon glib2 python3 >/tmp/dnf.log 2>&1 || { tail -20 /tmp/dnf.log; exit 1; }
rpm -q qubes-utils-devel cargo rust dbus-daemon glib2
git config --global --add safe.directory '*'
rm -rf /w && git clone -q /src /w && cd /w
for rev in b8c3dd971f219fd2beb415570d39f15a9eb5e05f fix/notification-category-panic; do
  git checkout -q $rev
  echo "=== $rev $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"
  cargo build --release --bin notification-proxy-client 2>&1 | tail -1
  dbus-run-session -- python3 /repro/fake_server.py target/release/notification-proxy-client
done
