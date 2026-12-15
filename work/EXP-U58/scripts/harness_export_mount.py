import os
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, "/export")
from securedrop_export.disk.cli import CLI
from securedrop_export.disk.volume import EncryptionScheme, Volume

with tempfile.TemporaryDirectory() as td:
    bin_dir = Path(td) / "bin"
    bin_dir.mkdir()
    cwd_dir = Path(td) / "cwd_home"
    cwd_dir.mkdir()
    media_dir = Path(td) / "media_usb_at_dot"
    media_dir.mkdir()
    arc_dir = Path(td) / "arc"
    (arc_dir / "export_data").mkdir(parents=True)
    (arc_dir / "export_data" / "secret.txt").write_text("JOURNALIST_SECRET_FILE\n")

    fake_udisks = bin_dir / "udisksctl"
    fake_udisks.write_text(
        "#!/bin/sh\n"
        'if [ "$1" = "info" ]; then\n'
        '  echo "  PreferredDevice: /dev/sda1"\n'
        "  exit 0\n"
        'elif [ "$1" = "mount" ]; then\n'
        f'  echo "Mounted /dev/dm-0 at {media_dir}/USB at ."\n'
        "  exit 0\n"
        'elif [ "$1" = "unmount" ] || [ "$1" = "lock" ]; then\n'
        "  exit 0\n"
        "fi\n"
    )
    fake_udisks.chmod(0o755)

    os.environ["PATH"] = f"{bin_dir}:{os.environ['PATH']}"
    os.chdir(cwd_dir)

    cli = CLI()
    vol = Volume("/dev/sda1", EncryptionScheme.LUKS)
    mv = cli._mount_volume(vol, "/dev/dm-0")
    print("PARSED_MOUNTPOINT=", repr(mv.mountpoint))
    cli.write_data_to_device(mv, str(arc_dir), "sd-export-test")
    print("FILES_IN_CWD_HOME=", [str(p.relative_to(cwd_dir)) for p in cwd_dir.rglob("*")])
    print("FILES_IN_REAL_USB=", [str(p.relative_to(media_dir)) for p in media_dir.rglob("*")])
