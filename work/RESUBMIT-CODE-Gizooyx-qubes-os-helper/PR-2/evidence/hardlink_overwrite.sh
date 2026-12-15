#!/bin/bash
set -u
B=$(mktemp -d /srv/lanes/RESUBMIT-CODE-Gizooyx-qubes-os-helper/work/exp/hl-XXXXXX); trap 'rm -rf "$B"' EXIT; cd "$B"
bash -c 'grep -qv "^[-d]" <<<""; echo "grep -qv on empty here-string: rc=$?"'
python3 - <<'PY'
import io, tarfile
def mk(path, members):
    with tarfile.open(path, "w:gz", format=tarfile.GNU_FORMAT) as tf:
        for name, kind, extra in members:
            ti = tarfile.TarInfo(name)
            if kind == "dir":
                ti.type = tarfile.DIRTYPE; ti.mode = 0o755; tf.addfile(ti)
            elif kind == "hard":
                ti.type = tarfile.LNKTYPE; ti.linkname = extra; tf.addfile(ti)
            else:
                data = extra.encode(); ti.size = len(data); ti.mode = 0o644; tf.addfile(ti, io.BytesIO(data))
mk("one.tgz", [("payload/", "dir", None), ("payload/h", "hard", "secret")])
mk("two.tgz", [("payload/", "dir", None), ("payload/h", "file", "from the qube\n")])
PY
mkdir dest; echo "dom0 data" > dest/secret
tar xzf one.tgz -C dest -- payload; echo "after first archive: links of secret=$(stat -c %h dest/secret)"
tar xzf two.tgz -C dest -- payload; echo "after second archive: secret=[$(cat dest/secret)] links=$(stat -c %h dest/secret) payload/h=[$(cat dest/payload/h)]"
