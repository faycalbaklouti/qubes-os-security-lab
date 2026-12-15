import gzip, re, sys, urllib.request
base = "https://yum.qubes-os.org/r4.3"
for repo in ("current", "current-testing", "security-testing"):
    for sub in ("host/fc41", "vm/fc42", "vm/fc43", "vm/fc44"):
        url = f"{base}/{repo}/{sub}/repodata/repomd.xml"
        try:
            md = urllib.request.urlopen(url, timeout=30).read().decode()
        except Exception as e:
            print(repo, sub, "repomd error", e); continue
        m = re.search(r'<data type="primary">.*?<location href="([^"]+)"', md, re.S)
        if not m:
            print(repo, sub, "no primary"); continue
        purl = f"{base}/{repo}/{sub}/{m.group(1)}"
        raw = urllib.request.urlopen(purl, timeout=120).read()
        import subprocess
        if raw[:2] == b"\x1f\x8b":
            data = gzip.decompress(raw).decode(errors="replace")
        else:
            data = subprocess.run(["zstd", "-dc"], input=raw, capture_output=True, check=True).stdout.decode(errors="replace")
        names = sorted(set(re.findall(r"<name>(qubes-ansible[^<]*)</name>", data)))
        vers = re.findall(r"<name>qubes-ansible-setup</name>.*?<version [^>]*ver=\"([^\"]+)\" rel=\"([^\"]+)\"", data, re.S)
        print(repo, sub, m.group(1).rsplit("/",1)[-1][:24], names, vers)
