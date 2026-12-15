#!/bin/bash
# Build a derived test image from the Qubes CI image with qubes-core-admin's checks:tests dependencies (aws2).
set -u
W=/srv/qubes-lab/runs/UPSTREAM-DELTA-REVIEW-20261214
IMG=registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest
CTX=$W/imgctx
rm -rf $CTX; mkdir -p $CTX
git -C $W/repos/qubes-core-admin show origin/main:ci/requirements.txt > $CTX/requirements.txt
git -C $W/repos/qubes-linux-utils archive --prefix=qubes-linux-utils/ origin/main | tar -x -C $CTX
ORIGUSER=$(podman image inspect --format '{{.Config.User}}' $IMG)
echo "image default user: [$ORIGUSER]"
cat > $CTX/Containerfile <<EOF
FROM $IMG
USER root
RUN dnf install -y lvm2 vim-common python3-lxml python3-docutils sequoia-sqv python3-pip gcc make git && (dnf install -y python3-pyasyncore || true) && dnf clean all
COPY requirements.txt /tmp/requirements.txt
COPY qubes-linux-utils /tmp/qubes-linux-utils
RUN make -C /tmp/qubes-linux-utils/qrexec-lib NO_REBUILD_TABLE=1 && install /tmp/qubes-linux-utils/qrexec-lib/libqubes-pure.so.0 /usr/lib64 && ldconfig
USER ${ORIGUSER:-root}
RUN pip3 install --user --quiet -r /tmp/requirements.txt && python3 --version && python3 -m pytest --version
EOF
echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) base=$IMG $(podman image inspect --format '{{.Digest}}' $IMG)"
podman build -t localhost/udr-core-admin-ci:latest -f $CTX/Containerfile $CTX 2>&1 | tail -25
echo "BUILD_EXIT=${PIPESTATUS[0]}"
podman run --rm localhost/udr-core-admin-ci:latest bash -c 'id; python3 --version; python3 -c "import lxml, jinja2, docutils, yaml, pytest; print(\"deps ok\", pytest.__version__)"; cat /etc/fedora-release; ls -la /usr/lib64/libqubes-pure.so.0'
