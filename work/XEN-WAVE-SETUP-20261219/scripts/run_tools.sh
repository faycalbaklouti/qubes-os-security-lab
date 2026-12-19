cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8 | tail -n 1
mkdir -p work/img3 && cd work/img3
cat > Containerfile <<'CEOF'
FROM localhost/xenwave-build:f41rpm
RUN dnf -y install acpica-tools autoconf automake bzip2-devel xz-devel libzstd-devel lzo-devel yajl-devel libnl3-devel libuuid-devel zlib-devel ncurses-devel python3-devel python3-setuptools systemd systemd-devel dev86 seabios-bin ipxe-roms-qemu gettext rsync 'perl(Pod::Man)' 'perl(Data::Dumper)' glibc-devel.i686 annobin-plugin-gcc && dnf clean all
CEOF
podman build -t localhost/xenwave-build:f41tools . > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/image3-build.log 2>&1 || { tail -n 20 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/image3-build.log; echo TOOLS_FAIL image; exit 1; }
cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219
for t in r43 r44; do
  rm -rf work/tools-$t; cp -a trees/$t work/tools-$t; chmod -R u+w work/tools-$t
  ( podman run --rm --network=none -e JOBS=12 -v /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/tools-$t:/b -v /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts:/s:ro localhost/xenwave-build:f41tools bash /s/build_tools.sh > logs/build-tools-$t.log 2>&1 && echo "TOOLS_OK $t" || { grep -nE ': (fatal )?error:|Error [0-9]|configure: error' logs/build-tools-$t.log | head -8; echo "TOOLS_FAIL $t"; } ) &
done
wait; echo TOOLS_DONE
