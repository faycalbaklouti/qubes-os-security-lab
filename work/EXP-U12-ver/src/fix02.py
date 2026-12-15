import sys
p = sys.argv[1]
s = open(p).read()
old = """        await asyncio.get_running_loop().run_in_executor(
            None,
            shutil.move,
            self.output,
            Path(self.path.parent, self.output.name)
        )
"""
new = """        dest = Path(self.path.parent, self.output.name)
        # Replace a symlink left next to the input file (e.g. by an extracted
        # archive) instead of writing the output through it.
        if dest.is_symlink():
            dest.unlink()

        await asyncio.get_running_loop().run_in_executor(
            None,
            shutil.move,
            self.output,
            dest
        )
"""
assert s.count(old) == 1
open(p, "w").write(s.replace(old, new))
