

class TestStaleEntries(unittest.TestCase):
    def setUp(self):
        self.ext = mic.MicDeviceExtension()
        self.vm = mock.Mock()
        self.vm.name = "work"

    def handlers(self, event):
        return [
            name
            for name in dir(self.ext)
            if event in getattr(getattr(self.ext, name), "ha_events", ())
        ]

    def test_000_cleared_on_start(self):
        (name,) = self.handlers("domain-spawn")
        getattr(self.ext, name)(self.vm, "domain-spawn", start_guid=True)
        self.assertEqual(
            self.vm.audiovm.untrusted_qdb.rm.mock_calls,
            [
                mock.call("/audio-input-config/work"),
                mock.call("/audio-input/work"),
                mock.call("/audio-input-request/work"),
            ],
        )

    def test_001_audiovm_not_running(self):
        self.vm.audiovm.is_running.return_value = False
        (name,) = self.handlers("domain-spawn")
        getattr(self.ext, name)(self.vm, "domain-spawn", start_guid=True)
        self.vm.audiovm.untrusted_qdb.rm.assert_not_called()

    def test_002_kept_on_qdb_refresh(self):
        # "domain-qdb-create" also fires when the netvm of a running qube
        # changes; the microphone attachment must survive that
        self.assertEqual(self.handlers("domain-qdb-create"), [])
