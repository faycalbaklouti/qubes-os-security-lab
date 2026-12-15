import re, pathlib
p = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/EXP-U13-ver/src/qubes-builderv2/qubesbuilder/executors/qubes.py")
s = p.read_text()
old_rm = """        # Remove local file or directory if exists
        dst_path = dst / src.name
        if os.path.exists(dst_path):
            if dst_path.is_dir():
                shutil.rmtree(dst / src.name)
            else:
                os.remove(dst_path)

        dst.mkdir(parents=True, exist_ok=True)
"""
new_rm = """        dst_path = dst / src.name
        dst.mkdir(parents=True, exist_ok=True)
"""
assert old_rm in s
s = s.replace(old_rm, new_rm)
old_call = """        encoded_src_path = encode_for_vmexec(str(src))
        qrexec_call(
            executor=self,
            what="copy-out",
            vm=self.dispvm,
            service=f"{self.copy_out_service}+{encoded_src_path}",
            args=[
                unpacker_path,
                str(os.getuid()),
                str(dst),
            ],
        )
"""
new_call = """        encoded_src_path = encode_for_vmexec(str(src))
        # Unpack into an empty directory first: the qube decides what it
        # sends, and it must not add or change anything else in dst.
        with tempfile.TemporaryDirectory(dir=dst, prefix=".copy-out-") as tmp:
            qrexec_call(
                executor=self,
                what="copy-out",
                vm=self.dispvm,
                service=f"{self.copy_out_service}+{encoded_src_path}",
                args=[
                    unpacker_path,
                    str(os.getuid()),
                    tmp,
                ],
            )
            entries = os.listdir(tmp)
            if entries != [src.name]:
                raise ExecutorError(
                    f"Failed to copy-out: expected only '{src.name}', got {sorted(entries)}",
                    name=self.dispvm,
                )

            # Remove local file or directory if exists
            if os.path.exists(dst_path):
                if dst_path.is_dir():
                    shutil.rmtree(dst_path)
                else:
                    os.remove(dst_path)
            os.rename(Path(tmp) / src.name, dst_path)
"""
assert old_call in s
s = s.replace(old_call, new_call)
s = s.replace("import subprocess\nfrom pathlib", "import subprocess\nimport tempfile\nfrom pathlib", 1)
assert "import tempfile" in s
p.write_text(s)
