
import urllib.request, re, gzip, io, xml.etree.ElementTree as ET
base = "https://yum.qubes-os.org/r4.3/%s/host/fc41/"
for repo in ("current", "security-testing", "current-testing"):
    try:
        md = urllib.request.urlopen(base % repo + "repodata/repomd.xml", timeout=40).read()
        root = ET.fromstring(md)
        ns = {"r": "http://linux.duke.edu/metadata/repo"}
        loc = None
        for d in root.findall("r:data", ns):
            if d.get("type") == "primary":
                loc = d.find("r:location", ns).get("href")
        raw = urllib.request.urlopen(base % repo + loc, timeout=60).read()
        if loc.endswith(".gz"):
            raw = gzip.decompress(raw)
        elif loc.endswith(".zst"):
            import subprocess
            raw = subprocess.run(["zstd", "-dc"], input=raw, capture_output=True).stdout
        elif loc.endswith(".xz"):
            import lzma; raw = lzma.decompress(raw)
        txt = raw.decode("utf-8", "replace")
        vers = re.findall(r'<name>qubes-core-dom0</name>\s*<arch>[^<]*</arch>\s*<version epoch="[^"]*" ver="([^"]*)" rel="([^"]*)"', txt)
        print(repo, "->", sorted(set(f"{v}-{r}" for v, r in vers), key=lambda s: [int(x) if x.isdigit() else x for x in re.split(r"[.-]", s)])[-4:] or "no qubes-core-dom0")
    except Exception as e:
        print(repo, "ERR", type(e).__name__, e)
