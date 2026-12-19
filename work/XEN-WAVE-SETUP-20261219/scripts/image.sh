set -e
mkdir -p /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/img; cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/img
cat > Containerfile <<'CEOF'
FROM registry.fedoraproject.org/fedora:41
RUN (dnf -y install gcc make binutils python3 flex bison diffutils findutils which git ctags cscope patch xz gzip tar perl-interpreter gawk || \
     (sed -i -e 's|^metalink=|#metalink=|' -e 's|^#baseurl=http://download.example/pub/fedora/linux|baseurl=https://archives.fedoraproject.org/pub/archive/fedora/linux|' /etc/yum.repos.d/*.repo && \
      dnf -y install gcc make binutils python3 flex bison diffutils findutils which git ctags cscope patch xz gzip tar perl-interpreter gawk)) && dnf clean all

CEOF
podman build -t localhost/xenwave-build:f41 . > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/image-build.log 2>&1 || { tail -30 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/image-build.log; echo IMAGE_FAIL; exit 1; }
podman run --rm localhost/xenwave-build:f41 sh -c 'gcc --version | head -1; ld --version | head -1; ctags --version | head -1; cscope -V 2>&1; rpm -q gcc binutils ctags cscope'
echo IMAGE_DONE
