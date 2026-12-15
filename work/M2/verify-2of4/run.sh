set -u
cat /etc/alpine-release
apk add -q abuild alpine-sdk >/dev/null 2>&1
adduser -D b; addgroup b abuild
cp -a /q /home/b/q; chown -R b /home/b/q
apk info -v abuild 2>/dev/null | head -1
su - b -c "cd /home/b/q/qubes-vm-core && abuild fetch >/dev/null 2>&1; abuild verify"; echo "abuild verify exit=$?"
