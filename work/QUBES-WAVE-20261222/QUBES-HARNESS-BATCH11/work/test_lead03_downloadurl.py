import sys, types, io, contextlib, pathlib, subprocess, tempfile, os, xml.etree.ElementTree as ET

for rel in ["r44", "r43"]:
    src_path = pathlib.Path(f"<lanes>/qubeswave/trees/{rel}/qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py")
    print(f"=== [{rel}] Importing unmodified {src_path.name} ===")
    fake_dnf = types.ModuleType("dnf")
    fake_dnf.cli = types.ModuleType("dnf.cli")
    fake_dnf.cli.option_parser = types.ModuleType("dnf.cli.option_parser")
    fake_dnf.cli.option_parser.OptionParser = object
    class FakeBaseCmd:
        def __init__(self, cli):
            self.cli = cli
            self.base = cli.base
    fake_dnf.cli.Command = FakeBaseCmd
    fake_dnf.plugin = types.ModuleType("dnf.plugin")
    fake_dnf.plugin.register_command = lambda cls: cls
    fake_dnf.exceptions = types.ModuleType("dnf.exceptions")
    fake_dnf.exceptions.Error = RuntimeError
    fake_dnf.i18n = types.ModuleType("dnf.i18n")
    fake_dnf.i18n.translation = lambda name: (lambda s: s, lambda s, p, n: s)
    fake_dnf.subject = types.ModuleType("dnf.subject")
    fake_dnf.util = types.ModuleType("dnf.util")
    fake_hawkey = types.ModuleType("hawkey")
    fake_hawkey.CMDLINE_REPO_NAME = "@commandline"
    for name, mod in [
        ("dnf", fake_dnf), ("dnf.cli", fake_dnf.cli),
        ("dnf.cli.option_parser", fake_dnf.cli.option_parser),
        ("dnf.plugin", fake_dnf.plugin), ("dnf.exceptions", fake_dnf.exceptions),
        ("dnf.i18n", fake_dnf.i18n), ("dnf.subject", fake_dnf.subject),
        ("dnf.util", fake_dnf.util), ("hawkey", fake_hawkey),
    ]:
        sys.modules[name] = mod

    ns = {}
    exec(compile(src_path.read_text(), str(src_path), "exec"), ns)
    DownloadCommand = ns["DownloadCommand"]

    class FakeLibRepo:
        def __init__(self, mirrors):
            self._m = mirrors
        def getMirrors(self):
            return list(self._m)

    class FakePkg:
        def __init__(self, mirrors, location):
            self.repoid = "third-party"
            self.name = "test-template"
            self.location = location
            self.repo = types.SimpleNamespace(_repo=FakeLibRepo(mirrors))
        def remote_location(self, schemes=None):
            return None

    fake_cli = types.SimpleNamespace(base=types.SimpleNamespace(conf=types.SimpleNamespace(strict=False)))
    cmd = DownloadCommand(fake_cli)
    cmd.opts = types.SimpleNamespace(
        source=False, debuginfo=False, debugsource=False,
        packages=["test-template"], url=True, all_mirrors=True,
        urlprotocols=None
    )

    canary_file = tempfile.NamedTemporaryFile("w", delete=False)
    canary_file.write("LOCAL_UPDATEVM_CANARY_DATA_12345\n")
    canary_file.close()

    xml_doc = f'<package><location href="pkg.rpm&#10;file://{canary_file.name}&#10;-V"/></package>'
    parsed_href = ET.fromstring(xml_doc).find("location").attrib["href"]
    print(f"  [0] XML &#10; decoded href = {parsed_href!r}")

    mirrors = ["https://mirror.example/repo", f"file://{canary_file.name}"]
    cmd._get_pkg_objs_rpms = lambda pkgs: [FakePkg(mirrors, parsed_href)]

    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        cmd.run()
    out_lines = buf.getvalue().splitlines()
    print(f"  [1] Unsanitized DownloadCommand.run stdout lines ({len(out_lines)}):")
    for idx, line in enumerate(out_lines):
        print(f"      line[{idx}] = {line!r}")

    cmd.opts.urlprotocols = ["https"]
    try:
        with contextlib.redirect_stdout(io.StringIO()):
            cmd.run()
        print("  [2] --urlprotocols=https: unexpectedly succeeded")
    except NameError as e:
        print(f"  [2] --urlprotocols=https crashed with NameError: {e}")

    if rel == "r44":
        print("  [3] Feeding DownloadCommand.run output into real curl matching qvm-template-repo-query:115:")
        for u in [f"file://{canary_file.name}", "-V"]:
            p = subprocess.run(
                ["curl", "--fail", "--silent", "--continue-at", "0", "-L", u, "-o", "-"],
                capture_output=True, text=True, timeout=5
            )
            first = (p.stdout.splitlines()[0] if p.stdout else "")[:120]
            print(f"      curl url={u!r} -> rc={p.returncode} first_stdout={first!r}")

    os.unlink(canary_file.name)
