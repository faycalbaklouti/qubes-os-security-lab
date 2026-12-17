#!/bin/bash
set -euo pipefail
cat > /etc/yum.repos.d/q43.repo <<'REPO'
[q43-current]
name=q43-current
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41/
enabled=1
gpgcheck=0
REPO

dnf5 -y -q install cpio python3 rpm-libs rpm-sequoia >/dev/null 2>&1
mkdir -p /tmp/shipped
dnf5 -q download --releasever=41 --repo=q43-current --arch=x86_64 --destdir=/tmp/shipped qubes-rpm-oxide >/dev/null 2>&1
pkg=$(ls /tmp/shipped/qubes-rpm-oxide-*.x86_64.rpm | head -n 1)
echo "Downloaded: $pkg"
rpmkeys --dbpath /u72/fuzz-results/keydb -K --define='_pkgverify_level all' --define='_pkgverify_flags 0x0' "$pkg"
(cd /tmp/shipped && rpm2cpio "$pkg" | cpio -idm ./usr/bin/rpmcanon 2>/dev/null)
sha256sum /tmp/shipped/usr/bin/rpmcanon
echo "Installed rpm/rpm-sequoia versions:"
rpm -q rpm rpm-libs rpm-sequoia

python3 - <<'PY'
import collections, glob, hashlib, json, os, struct, subprocess, tarfile, tempfile

RPMCANON = "/tmp/shipped/usr/bin/rpmcanon"
KEYDB = "/u72/fuzz-results/keydb"
ACCEPTED = "/u72/fuzz-results/accepted"
SEEDS = "/u72/fuzz-results/seeds"
ENV = {"LC_ALL": "C", "PATH": "/usr/bin:/bin"}

def run_rpmcanon(inp, out):
    p = subprocess.run([RPMCANON, "--allow-old-pkgs", "--dbpath=" + KEYDB, "--", inp, out],
                       capture_output=True, env=ENV, timeout=60)
    return p.returncode, p.stderr.decode(errors="replace").strip()

def run_rpmkeys(path):
    p = subprocess.run(["rpmkeys", "--dbpath", KEYDB, "-K", "--define=_pkgverify_level all",
                        "--define=_pkgverify_flags 0x0", "--", path],
                       capture_output=True, env=ENV, timeout=60)
    ok = (p.returncode == 0 and p.stdout == path.encode() + b": digests signatures OK\n")
    return ok, (p.stdout + p.stderr).decode(errors="replace").strip()

def main_hdr_and_payload(pkg):
    il, dl = struct.unpack(">II", pkg[104:112])
    main_off = (112 + il * 16 + dl + 7) & ~7
    return pkg[main_off:]

# 1. Load exact signed content of all 8 seeds
seed_content = {}
for s in sorted(glob.glob(os.path.join(SEEDS, "*.rpm"))):
    b = open(s, "rb").read()
    h = hashlib.sha256(main_hdr_and_payload(b)).hexdigest()
    seed_content[h] = os.path.basename(s)
print(f"Loaded {len(seed_content)} seeds")

# 2. Independently verify ALL accepted samples
outs = sorted(glob.glob(os.path.join(ACCEPTED, "*.out.rpm")))
print(f"Total accepted .out.rpm files: {len(outs)}")
stats = collections.Counter()
failures = []
with tempfile.TemporaryDirectory() as tmp:
    for out_path in outs:
        base = out_path[:-len(".out.rpm")]
        in_path = base + ".in.rpm"
        re_out = os.path.join(tmp, "re.rpm")
        rc, err = run_rpmcanon(in_path, re_out)
        if rc != 0:
            stats["shipped_rpmcanon_reject"] += 1
            failures.append(("rpmcanon_reject", os.path.basename(base), err))
            continue
        b_saved = open(out_path, "rb").read()
        b_re = open(re_out, "rb").read()
        if b_saved != b_re:
            stats["bytes_mismatch"] += 1
            failures.append(("bytes_mismatch", os.path.basename(base), ""))
        else:
            stats["bytes_identical"] += 1
        ok_out, msg_out = run_rpmkeys(re_out)
        if not ok_out:
            stats["rpmkeys_out_fail"] += 1
            failures.append(("rpmkeys_out_fail", os.path.basename(base), msg_out))
        else:
            stats["rpmkeys_out_ok"] += 1
        h_signed = hashlib.sha256(main_hdr_and_payload(b_re)).hexdigest()
        if h_signed in seed_content:
            stats["signed_content_matches_seed"] += 1
        else:
            stats["SIGNED_CONTENT_DIFFERS"] += 1
            failures.append(("SIGNED_CONTENT_DIFFERS", os.path.basename(base), h_signed))
        os.unlink(re_out)

print("Accepted verification stats:", dict(stats))
print("Accepted verification failures:", len(failures), failures[:10])

# 3. Verify random-disagree.tar.gz sample (verify ALL 3364 are rejected by shipped rpmcanon and accepted by rpmkeys, or spot-check 200 + count all)
tf = tarfile.open("/u72/fuzz-results/random-disagree.tar.gz", "r:gz")
members = [m for m in tf.getmembers() if m.isfile()]
print(f"random-disagree.tar.gz file count: {len(members)}")
rd_stats = collections.Counter()
with tempfile.TemporaryDirectory() as tmp:
    for m in members[:300]:
        data = tf.extractfile(m).read()
        p = os.path.join(tmp, "rd.rpm")
        o = os.path.join(tmp, "rd.out.rpm")
        open(p, "wb").write(data)
        rc, err = run_rpmcanon(p, o)
        ok_k, _ = run_rpmkeys(p)
        rd_stats[(rc == 0, ok_k)] += 1
        if os.path.exists(o):
            os.unlink(o)
print("random-disagree spot-check (first 300) (rpmcanon_ok, rpmkeys_ok):", dict(rd_stats))

# 4. Verify corpus disagreements + counts in oracle-report.json
orep = json.load(open("/u72/fuzz-results/logs/oracle-report.json"))
print("oracle-report accepted_samples:", orep["accepted_samples"], "failures:", len(orep["accepted_oracle_failures"]))
print("oracle-report disagreements:", len(orep["corpus_differential"]["disagreements"]))
for d in orep["corpus_differential"]["disagreements"]:
    print("  corpus disagree:", d["target"], d["corpus_file"], "rpmcanon=", d["rpmcanon_accepts"], "rpmkeys=", d["rpmkeys_accepts"], "err=", d["rpmcanon_error"][:80])

# 5. Check crash dirs are empty and final-stats matches run logs
crashes = []
for root, _, files in os.walk("/u72/fuzz-results/crashes"):
    for fn in files:
        crashes.append(os.path.join(root, fn))
print("crash artifacts found:", len(crashes))
res = {
    "accepted_count": len(outs),
    "accepted_stats": dict(stats),
    "accepted_failures": failures[:20],
    "random_disagree_total": len(members),
    "random_disagree_spotcheck_300": {str(k): v for k, v in rd_stats.items()},
    "crash_artifacts": len(crashes),
}
json.dump(res, open("/w/logs/fuzz_reverify.json", "w"), indent=1)
PY
