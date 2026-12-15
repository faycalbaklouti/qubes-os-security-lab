import sys
p = sys.argv[1]
s = open(p).read()
anchor = '\n\nif __name__ == "__main__":\n'
new = '''

class TC_Start(unittest.IsolatedAsyncioTestCase):
    async def test_000_output_replaces_symlink(self):
        import errno
        with tempfile.TemporaryDirectory() as tmpdir:
            canary = Path(tmpdir, "canary")
            canary.write_bytes(b"canary")
            source = Path(tmpdir, "test.pdf")
            source.write_bytes(b"untrusted")
            dest = Path(tmpdir, "test.trusted.pdf")
            dest.symlink_to(canary)
            Path(tmpdir, "out").mkdir()

            job = Job(source, 0)
            job.base = mock.Mock(sanitize=mock.AsyncMock())
            job.output = Path(tmpdir, "out", dest.name)
            job.output.write_bytes(b"sanitized")
            # /tmp and the destination are usually on different filesystems
            exdev = OSError(errno.EXDEV, os.strerror(errno.EXDEV))
            with mock.patch("qubespdfconverter.client.wait_proc",
                            new=mock.AsyncMock()), \\
                    mock.patch("os.rename", side_effect=exdev):
                await job._start(Path(tmpdir, "archive"), 1, True)

            self.assertEqual(canary.read_bytes(), b"canary")
            self.assertFalse(dest.is_symlink())
            self.assertEqual(dest.read_bytes(), b"sanitized")
'''
assert s.count(anchor) == 1
open(p, "w").write(s.replace(anchor, new + anchor))
