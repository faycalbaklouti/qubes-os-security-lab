#!/usr/bin/env python3
"""Assemble a Xen source tree the way xen.spec builds it.

Steps, mirroring the package:
  1. source: `git archive` of the signed RELEASE-<version> tag (the package's
     .qubesbuilder fetches xen.git at that tag and checks it with
     xen.org-key.asc); the tag signature is checked with that key.
  2. %autosetup -p1: every PatchNNNN line of xen.spec.in, in spec order,
     applied with patch -p1 --fuzz=0 (rpm's default fuzz).
  3. %prep: the package's hypervisor `config` copied to xen/.config.

It also records, for every line of the final tree, which Qubes patches
added or changed it (patch-lines.json), so functions changed by a Qubes
patch can be flagged later.

usage: assemble_tree.py XEN_GIT TAG VMM_GIT VMM_REV OUT_DIR META_DIR
"""
import difflib
import hashlib
import io
import json
import os
import re
import subprocess
import sys
import tarfile
import tempfile


def run(cmd, **kw):
    return subprocess.run(cmd, check=True, capture_output=True, **kw).stdout


def read_lines(path):
    try:
        with open(path, "rb") as f:
            return f.read().decode("utf-8", "surrogateescape").splitlines()
    except FileNotFoundError:
        return None


def carry(old_lines, new_lines, old_attr, num):
    """Map per-line patch attributions from old to new, marking changed lines."""
    new_attr = [set() for _ in new_lines]
    sm = difflib.SequenceMatcher(None, old_lines, new_lines, autojunk=False)
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op == "equal":
            for k in range(i2 - i1):
                new_attr[j1 + k] = set(old_attr[i1 + k])
        elif j2 > j1:
            for j in range(j1, j2):
                new_attr[j] = {num} | (old_attr[i1] if i1 < len(old_attr) and op == "replace" else set())
        else:
            # pure deletion: mark the lines around the deletion point
            for j in (j1 - 1, j1):
                if 0 <= j < len(new_attr):
                    new_attr[j].add(num)
    return new_attr


def main():
    xen_git, tag, vmm_git, vmm_rev, out, meta = sys.argv[1:7]
    if os.path.exists(out):
        sys.exit(f"{out} exists; refusing to overwrite")
    os.makedirs(meta, exist_ok=True)
    version = tag.replace("RELEASE-", "")
    info = {"tag": tag, "version": version, "vmm_rev": vmm_rev}
    info["tag_object"] = run(["git", "-C", xen_git, "rev-parse", tag]).decode().strip()
    info["commit"] = run(["git", "-C", xen_git, "rev-parse", tag + "^{commit}"]).decode().strip()
    info["tree"] = run(["git", "-C", xen_git, "rev-parse", tag + "^{tree}"]).decode().strip()
    info["vmm_commit"] = run(["git", "-C", vmm_git, "rev-parse", vmm_rev]).decode().strip()
    info["vmm_version"] = run(["git", "-C", vmm_git, "show", vmm_rev + ":version"]).decode().strip()
    info["vmm_rel"] = run(["git", "-C", vmm_git, "show", vmm_rev + ":rel"]).decode().strip()

    # 1. tag signature with the package's key
    with tempfile.TemporaryDirectory() as gh:
        key = run(["git", "-C", vmm_git, "show", vmm_rev + ":xen.org-key.asc"])
        subprocess.run(["gpg", "--homedir", gh, "--import"], input=key, capture_output=True, check=True)
        v = subprocess.run(["git", "-C", xen_git, "verify-tag", "--raw", tag],
                           capture_output=True, env=dict(os.environ, GNUPGHOME=gh))
        info["tag_verify_rc"] = v.returncode
        info["tag_verify"] = [l for l in v.stderr.decode().splitlines()
                              if "VALIDSIG" in l or "GOODSIG" in l or "BADSIG" in l or "ERRSIG" in l]
        if v.returncode != 0:
            sys.exit("tag signature check failed: " + v.stderr.decode())

    # 2. source archive, as the package's tarball xen-<version>/
    prefix = f"xen-{version}/"
    tar = run(["git", "-C", xen_git, "archive", "--format=tar", "--prefix=" + prefix, tag])
    info["archive"] = f"git archive --format=tar --prefix={prefix} {tag}"
    info["archive_sha256"] = hashlib.sha256(tar).hexdigest()
    info["archive_bytes"] = len(tar)
    os.makedirs(out)
    with tarfile.open(fileobj=io.BytesIO(tar)) as tf:
        members = []
        for m in tf.getmembers():
            if m.name == prefix.rstrip("/") or m.name == "pax_global_header":
                continue
            if not m.name.startswith(prefix):
                continue
            m.name = m.name[len(prefix):]
            members.append(m)
        tf.extractall(out, members=members, filter="tar")

    # 3. patches in spec order
    spec = run(["git", "-C", vmm_git, "show", vmm_rev + ":xen.spec.in"]).decode()
    patches = [(int(n), name) for n, name in re.findall(r"^Patch(\d+):\s*(\S+)", spec, re.M)]
    info["spec_patch_count"] = len(patches)
    info["spec_order_is_numeric"] = patches == sorted(patches)
    listed = {name for _, name in patches}
    repo_files = run(["git", "-C", vmm_git, "ls-tree", "--name-only", vmm_rev]).decode().split()
    info["patch_files_not_in_spec"] = sorted(f for f in repo_files if f.endswith(".patch") and f not in listed)
    line_patches = {}
    rows = []
    for num, name in patches:
        text = run(["git", "-C", vmm_git, "show", f"{vmm_rev}:{name}"])
        files = sorted(set(re.findall(rb"^\+\+\+ b/(\S+)", text, re.M)))
        files = [f.decode() for f in files]
        olds = [f.decode() for f in sorted(set(re.findall(rb"^--- a/(\S+)", text, re.M)))]
        touched = sorted(set(files) | set(olds))
        before = {f: read_lines(os.path.join(out, f)) for f in touched}
        r = subprocess.run(["patch", "-p1", "-s", "--fuzz=0", "--no-backup-if-mismatch", "-f",
                            "-d", out], input=text, capture_output=True)
        status = "OK" if r.returncode == 0 else "FAIL"
        rows.append({"num": num, "name": name, "sha256": hashlib.sha256(text).hexdigest(),
                     "files": files, "status": status,
                     "output": (r.stdout + r.stderr).decode(errors="replace")[-2000:]})
        if r.returncode != 0:
            json.dump({"info": info, "patches": rows}, open(os.path.join(meta, "manifest.json"), "w"), indent=1)
            sys.exit(f"patch {num} {name} failed:\n{rows[-1]['output']}")
        for f in touched:
            after = read_lines(os.path.join(out, f))
            old = before[f]
            if after is None:
                line_patches.pop(f, None)
                continue
            if old is None:
                line_patches[f] = [{num} for _ in after]
                continue
            cur = line_patches.get(f) or [set() for _ in old]
            line_patches[f] = carry(old, after, cur, num)

    # 4. %prep: cp config xen/.config
    cfg = run(["git", "-C", vmm_git, "show", vmm_rev + ":config"])
    with open(os.path.join(out, "xen", ".config"), "wb") as f:
        f.write(cfg)
    info["config_sha256"] = hashlib.sha256(cfg).hexdigest()

    lines_json = {f: {str(i + 1): sorted(s) for i, s in enumerate(a) if s}
                  for f, a in line_patches.items()}
    json.dump(lines_json, open(os.path.join(meta, "patch-lines.json"), "w"))
    json.dump({"info": info, "patches": rows}, open(os.path.join(meta, "manifest.json"), "w"), indent=1)
    with open(os.path.join(meta, "patches.tsv"), "w") as f:
        f.write("order\tnum\tname\tsha256\tstatus\tfiles\n")
        for i, p in enumerate(rows, 1):
            f.write(f"{i}\t{p['num']}\t{p['name']}\t{p['sha256']}\t{p['status']}\t{','.join(p['files'])}\n")
    print(json.dumps(info, indent=1))
    print(f"applied {sum(p['status'] == 'OK' for p in rows)}/{len(rows)} patches")


if __name__ == "__main__":
    main()
