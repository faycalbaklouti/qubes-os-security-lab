import unittest.mock

import qubes.tests.api_admin


class TC_99_Repro(qubes.tests.api_admin.AdminAPITestCase):
    async def dummy_coro(self, *args, **kwargs):
        pass

    def test_000_tag_set_removed_creator(self):
        value = self.call_mgmt_func(
            b"admin.vm.tag.Set", b"test-vm1", b"created-by-removed"
        )
        self.assertIsNone(value)
        self.assertIn("created-by-removed", self.vm.tags)

    @unittest.mock.patch("qubes.storage.Storage.create")
    def test_010_disposable_of_removed_creator(self, mock_storage):
        mock_storage.side_effect = self.dummy_coro
        creator = self.app.add_new_vm(
            "AppVM", label="red", name="test-vm2", template="test-template"
        )
        self.vm.template_for_dispvms = True
        self.vm.tags.add("created-by-test-vm2")
        del self.app.domains[creator]
        retval = self.call_mgmt_func(b"admin.vm.CreateDisposable", b"test-vm1")
        self.assertIn(retval, self.app.domains)
        print("DISP TAGS:", sorted(self.app.domains[retval].tags))
