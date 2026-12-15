#!/usr/bin/python3
"""Put a newer build of the anaconda packages into an installer stage-2 image.

The image (images/install.img, a squashfs of the installer's root) has no RPM
database, so the upgrade is done by hand, the way rpm would do it:

  - a file the new package ships replaces the image's copy;
  - a file only the old package shipped is removed;
  - a file lorax had removed from the image (shipped by the old package, absent
    from the image) stays absent, and so does /usr/lib/.build-id, which the
    image doesn't have;
  - a file that lorax had changed in the image (differs from the old package)
    is reported and left alone, unless the new package changes it too.

usage: respin.py IMAGE OLD_RPM_DIR NEW_RPM_DIR OUT_IMAGE REPORT
Run as root so that ownership and extended attributes survive.
"""
import filecmp
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile

PACKAGES = (
    "anaconda",
    "anaconda-core",
    "anaconda-dracut",
    "anaconda-gui",
    "anaconda-install-env-deps",
    "anaconda-install-img-deps",
    "anaconda-tui",
    "anaconda-widgets",
)


def run(*cmd, **kwargs):
    return subprocess.run(cmd, check=True, **kwargs)


def find_rpm(directory, name):
    hits = [
        f
        for f in sorted(os.listdir(directory))
        if f.endswith(".x86_64.rpm")
        and run("rpm", "-qp", "--nosignature", "--qf", "%{NAME}", os.path.join(directory, f), capture_output=True, text=True).stdout == name
    ]
    if len(hits) != 1:
        sys.exit("expected one %s RPM in %s, found %s" % (name, directory, hits))
    return os.path.join(directory, hits[0])


def unpack(rpm, dest):
    os.makedirs(dest)
    cpio = subprocess.run(["rpm2cpio", rpm], check=True, capture_output=True).stdout
    run("cpio", "-idm", "--quiet", cwd=dest, input=cpio)


def files_in(tree):
    out = set()
    for base, dirs, files in os.walk(tree):
        for name in files + [d for d in dirs if os.path.islink(os.path.join(base, d))]:
            out.add(os.path.relpath(os.path.join(base, name), tree))
    return out


def same(a, b):
    if os.path.islink(a) or os.path.islink(b):
        return os.path.islink(a) and os.path.islink(b) and os.readlink(a) == os.readlink(b)
    return filecmp.cmp(a, b, shallow=False)


def sha256(path):
    with open(path, "rb") as fh:
        return hashlib.file_digest(fh, "sha256").hexdigest()


def main():
    image, old_dir, new_dir, out_image, report_path = sys.argv[1:6]
    work = tempfile.mkdtemp(prefix="respin-", dir=os.path.dirname(os.path.abspath(out_image)))
    root = os.path.join(work, "root")
    run("unsquashfs", "-no-progress", "-d", root, image, stdout=subprocess.DEVNULL)
    report = ["image: %s sha256 %s" % (os.path.basename(image), sha256(image))]
    counts = dict(replaced=0, unchanged=0, added=0, removed=0, lorax_removed=0)
    for name in PACKAGES:
        old_rpm, new_rpm = find_rpm(old_dir, name), find_rpm(new_dir, name)
        old, new = os.path.join(work, "old", name), os.path.join(work, "new", name)
        unpack(old_rpm, old)
        unpack(new_rpm, new)
        report.append("package %s: %s -> %s (sha256 %s)" % (name, os.path.basename(old_rpm), os.path.basename(new_rpm), sha256(new_rpm)))
        old_files, new_files = files_in(old), files_in(new)
        for rel in sorted(new_files):
            target = os.path.join(root, rel)
            in_image = os.path.lexists(target)
            if (rel in old_files and not in_image) or rel.startswith("usr/lib/.build-id/"):
                counts["lorax_removed"] += 1
                continue
            if in_image and same(os.path.join(new, rel), target):
                counts["unchanged"] += 1
                continue
            if in_image and rel in old_files and not same(os.path.join(old, rel), target) and same(os.path.join(old, rel), os.path.join(new, rel)):
                report.append("  kept (changed in the image by lorax, same in both packages): /" + rel)
                continue
            if not rel.endswith(".pyc"):
                report.append("  %s: /%s" % ("replaced" if in_image else "added", rel))
            counts["replaced" if in_image else "added"] += 1
            os.makedirs(os.path.dirname(target), exist_ok=True)
            if in_image:
                os.unlink(target)
            shutil.copy2(os.path.join(new, rel), target, follow_symlinks=False)
            os.chown(target, 0, 0, follow_symlinks=False)
        for rel in sorted(old_files - new_files):
            target = os.path.join(root, rel)
            if os.path.lexists(target):
                os.unlink(target)
                counts["removed"] += 1
                report.append("  removed: /" + rel)
    report.append("files: " + ", ".join("%s %d" % item for item in counts.items()) + " (.pyc replacements are counted, not listed)")
    if os.path.exists(out_image):
        os.unlink(out_image)
    run(
        "mksquashfs", root, out_image, "-comp", "xz", "-Xbcj", "x86", "-b", "131072",
        "-processors", "6", "-no-progress", "-noappend", stdout=subprocess.DEVNULL,
    )
    report.append("output: %s sha256 %s" % (os.path.basename(out_image), sha256(out_image)))
    shutil.rmtree(work)
    with open(report_path, "w") as fh:
        fh.write("\n".join(report) + "\n")
    print("\n".join(report))


if __name__ == "__main__":
    main()
