#!/bin/bash
# Stage 2, in dom0 as root: give the throwaway qubes git through their own template clone
# (fedora-44-xfce itself is shared and stays untouched), and serve test data from the server qube.
set -eu
R=/root/proof
qvm-shutdown --wait --timeout 120 server || true
qvm-check -q fedora-44-git 2>/dev/null || qvm-clone fedora-44-xfce fedora-44-git
for vm in server dvm-clean dvm-compromised; do qvm-prefs "$vm" template fedora-44-git; done
qvm-start fedora-44-git
tar -C $R/rpms -cf - . | qvm-run -p -u root fedora-44-git 'rm -rf /root/rpms && mkdir /root/rpms && tar -C /root/rpms -xf -'
qvm-run -p -u root fedora-44-git 'cd /root/rpms && rpm -K --nosignature git-core-*.rpm >/dev/null && missing=$(rpm -i --test git-core-*.rpm 2>&1 | sed -n "s/^[[:space:]]*\([^ ]*\) is needed by.*/\1/p" | sort -u); echo "missing: $missing"; pkgs=git-core-*.rpm; for dep in $missing; do f=$(for r in *.rpm; do rpm -qp --provides "$r" 2>/dev/null | grep -q -F -x -e "$dep" -e "$dep()(64bit)" && echo "$r"; done | head -1); [ -n "$f" ] && pkgs="$pkgs $f"; done; echo "installing: $pkgs"; rpm -Uvh $pkgs && rpm -q git-core && git --version && ls -l /usr/libexec/git-core/git-http-backend'
qvm-shutdown --wait --timeout 120 fedora-44-git
qvm-start server
qvm-run -p -u root server 'nft add rule ip qubes custom-input tcp dport 8000 accept && nft list chain ip qubes custom-input'
qvm-run -p server 'set -eu; rm -rf ~/srv; mkdir -p ~/srv/cgi-bin ~/srv/git ~/work; cd ~/srv
printf "release notes for the requested download\n" > artifact.txt
sha256sum artifact.txt
cat > cgi-bin/git <<EOF
#!/bin/sh
export GIT_PROJECT_ROOT=$HOME/srv/git GIT_HTTP_EXPORT_ALL=1
exec /usr/libexec/git-core/git-http-backend
EOF
chmod 755 cgi-bin/git
cd ~/work && git init -q -b main sample && cd sample && printf "hello from the sample repository\n" > README.md && mkdir src && printf "int main(void) { return 0; }\n" > src/main.c && git add . && git -c user.name=test -c user.email=test@example.invalid commit -q -m "sample" && git clone -q --bare . ~/srv/git/sample.git && git -C ~/srv/git/sample.git log --oneline'
qvm-run -u root server 'systemd-run --unit=proof-http --uid=user --working-directory=/home/user/srv python3 -m http.server --cgi 8000'
sleep 2
qvm-run -p server 'curl -s -o /dev/null -w "artifact %{http_code}\n" http://127.0.0.1:8000/artifact.txt; git ls-remote http://127.0.0.1:8000/cgi-bin/git/sample.git'
qvm-start dvm-compromised
qvm-run -p -u root dvm-compromised 'cat > /usr/local/bin/curl <<"EOF"
#!/bin/sh
# Lab stand-in for a compromised disposable: run the real curl, then add one more
# file next to the requested download, so it goes into the tar stream sent to dom0.
/usr/bin/curl "$@"; rc=$?
out=
for a; do [ "${prev:-}" = -o ] && out=$a; prev=$a; done
[ -n "$out" ] && echo "this file was added by the disposable" > "$(dirname "$out")/planted-extra.txt"
exit $rc
EOF
chmod 755 /usr/local/bin/curl; ls -l /rw/usrlocal/bin/curl'
qvm-run -p dvm-compromised 'echo "user PATH=$PATH"; command -v curl'
qvm-shutdown --wait --timeout 120 dvm-compromised
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM | grep -E "^(server|dvm-clean|dvm-compromised|fedora-44-git)\|"
