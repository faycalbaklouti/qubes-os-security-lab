"""Scratch check (not part of the PR): what remove() leaves under mutant M3."""
import subprocess
import sys

from qubes.tests.storage_zfs import ONEMEG_SAVE_ON_STOP, TC_10_ZFSPool


class Scratch(TC_10_ZFSPool):
    def test_scratch_m3(self) -> None:
        def ls(label):
            out = subprocess.getoutput(
                "zfs list -t all -r -o name,origin,volsize testpool/vms"
            )
            print(f"--- {label}\n$ zfs list -t all -r -o name,origin,volsize testpool/vms\n{out}", file=sys.stderr)
        volume = self.get_vol(ONEMEG_SAVE_ON_STOP, name="032")
        self.rc(volume.create())
        exported = self.rc(volume.export())
        self.rc(volume.export_end(exported))
        self.rc(volume.export())
        ls("second export left open")
        self.rc(volume.remove())
        ls("after volume.remove()")
