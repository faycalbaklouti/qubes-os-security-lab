#!/bin/sh
# Runs the one-line library check of the advisory on this host, in a container without
# virglrenderer, in a fresh container per image after installing the virglrenderer
# package of that distribution, and in Debian sid as a non-root login user, whose
# PATH has no sbin directory. There it also runs the form with a bare ldconfig,
# to show why the check calls /sbin/ldconfig.
set -u
CMD=$(cat <<'EOF'
/sbin/ldconfig -p | awk '/libvirglrenderer\.so\.1/ {print $NF}' | xargs -r grep -c -H -a 'DRM_AMDGPU_GEM_MMAP failed'
EOF
)
OLD=$(cat <<'EOF'
grep -c -a 'DRM_AMDGPU_GEM_MMAP failed' "$(ldconfig -p | awk '/libvirglrenderer\.so\.1/ {print $NF; exit}')"
EOF
)
run() { printf '$ %s\n' "$CMD"; sh -c "$CMD"; echo "(exit $?)"; }
date -u +%FT%TZ
. /etc/os-release
echo "== this host: $PRETTY_NAME, $(uname -m), $(podman --version)"
echo "installed: $(dpkg-query -W -f='${Package} ${Version}' libvirglrenderer1 2>/dev/null || echo 'no libvirglrenderer1 package')"
echo "ldconfig lists $(/sbin/ldconfig -p | grep -c 'libvirglrenderer\.so\.1') virglrenderer library"
run
echo "== registry.fedoraproject.org/fedora:latest, virglrenderer not installed"
podman run --rm -e CMD="$CMD" registry.fedoraproject.org/fedora:latest sh -c 'printf "\$ %s\n" "$CMD"; sh -c "$CMD"; echo "(exit $?)"'
for img in docker.io/library/archlinux:latest registry.fedoraproject.org/fedora:latest; do
  echo "== $img ($(podman image inspect --format '{{.Digest}}' "$img"))"
  case $img in
    *arch*) inst='pacman -Sy --noconfirm virglrenderer >/dev/null 2>&1; pacman -Q virglrenderer' ;;
    *) inst='dnf -y -q install virglrenderer >/dev/null 2>&1; rpm -q virglrenderer' ;;
  esac
  podman run --rm -e CMD="$CMD" "$img" sh -c "$inst"'; printf "\$ %s\n" "$CMD"; sh -c "$CMD"; echo "(exit $?)"'
done
img=docker.io/library/debian:sid
echo "== $img ($(podman image inspect --format '{{.Digest}}' "$img")), as the non-root login user reader"
podman run --rm -e CMD="$CMD" -e OLD="$OLD" "$img" sh -c '
  apt-get update -qq >/dev/null 2>&1; apt-get install -y -qq libvirglrenderer1 >/dev/null 2>&1
  dpkg-query -W -f="\${Package} \${Version}\n" libvirglrenderer1
  useradd -m reader
  printf "%s\n" "$CMD" > /tmp/new.sh; printf "%s\n" "$OLD" > /tmp/old.sh; chmod 644 /tmp/new.sh /tmp/old.sh
  su - reader -c "echo PATH=\$PATH; echo \"\$ \$(cat /tmp/new.sh)\"; sh /tmp/new.sh; echo \"(exit \$?)\"; echo \"\$ \$(cat /tmp/old.sh)\"; sh /tmp/old.sh; echo \"(exit \$?)\""'
