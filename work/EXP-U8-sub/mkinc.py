import pathlib, sys
p = pathlib.Path(sys.argv[1]) / 'qubesadmin/backup/restore.py'
s = p.read_text()
old1 = """        if wait:
            self.tar2_process.wait()
            if self.import_process is not None:
                self.import_process.join()
        elif self.tar2_process.poll() is None:
            return
"""
new1 = """        import_failed = False
        if wait:
            self.tar2_process.wait()
            if self.import_process is not None:
                self.import_process.join()
                import_failed = self.import_process.exitcode != 0
                self.import_process = None
        elif self.tar2_process.poll() is None:
            return
"""
old2 = """        if self.tar2_process.returncode != 0:
            self.log.error(
                "ERROR: unable to extract files for %s, tar "
"""
new2 = """        if self.tar2_process.returncode != 0 or import_failed:
            self.log.error(
                "ERROR: unable to extract files for %s, tar "
"""
old3 = """            self.log.error('Failed to restore volume %s (size %s) of VM %s: %s',
                volume.name, file_size, vm.name, err)
"""
new3 = old3 + "            raise\n"
for o, n in ((old1, new1), (old2, new2), (old3, new3)):
    assert s.count(o) == 1, o
    s = s.replace(o, n)
p.write_text(s)
