from qrexec.tests.gtkhelpers import FocusStealingHelperTest, map_x_window


class MovePromptScratch(FocusStealingHelperTest):
    def test_prompt_moved_clear_of_qube_window(self):
        self._show_window()
        self.assertTrue(self._test_button.get_sensitive())

        map_x_window(self._x_conn, 180, 10, vmname=b"test-red1")
        self.flush_gtk_events(self._test_time * 2)
        self.assertFalse(self._test_button.get_sensitive())
        self.assertFalse(self.helper.can_confirm())

        self._test_window.move(300, 250)
        self._test_window.get_display().sync()
        self.flush_gtk_events()
        self.assertFalse(self.helper.can_confirm())
        self.flush_gtk_events(self._test_time * 2)
        self.assertTrue(self.helper.can_confirm())
        self.assertTrue(self._test_button.get_sensitive())
