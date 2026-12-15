import gi, sys
gi.require_version("Gtk", "3.0"); gi.require_version("GtkSource", "4")
from gi.repository import Gtk, GtkSource
from qrexec.policy.admin_client import PolicyClient
v = GtkSource.View(); b = v.get_buffer()
print("implicit-trailing-newline:", b.get_property("implicit-trailing-newline"))
c = PolicyClient()
text, token = c.policy_get("90-default-gui-daemon")
print("policy_get endswith newline:", text.endswith("\n"), "len", len(text))
b.set_text(text)
t = b.get_text(b.get_start_iter(), b.get_end_iter(), False)
print("buffer after set_text endswith newline:", t.endswith("\n"), "len", len(t), "same:", t == text)
# simulate a user edit: insert a comment line at the top
b.insert(b.get_start_iter(), "# edit\n")
t2 = b.get_text(b.get_start_iter(), b.get_end_iter(), False)
print("after edit endswith newline:", t2.endswith("\n"), "lines", b.get_line_count())
