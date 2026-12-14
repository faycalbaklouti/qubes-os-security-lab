import html
from PyQt6 import QtCore, QtGui, QtWidgets
app = QtWidgets.QApplication(["x", "-platform", "offscreen"])
RED = "<font color='red'>ERROR PERFORMING OPERATION</font>"
def helper(t):
    return '<span style="white-space: pre-wrap">{}</span>'.format(html.escape(t))
def stock(te, s):
    te.setHtml(s.replace("\n", "<br />") + "<br />" + RED)
def patched(te, s):
    te.setHtml(helper(s) + "<br />" + RED)
def appended(te, s):
    te.append(RED)
cases = {
    "ends with newline": "Downloading...\n  50%  [====    ]\nERROR: qrexec call 'qubes.TemplateSearch' failed.\n",
    "no final newline": "Downloading...\nERROR: failed",
    "empty output": "",
    "two final newlines": "line one\n\n",
}
for name, s in cases.items():
    print("==", name)
    for label, f in (("stock setHtml", stock), ("helper in setHtml", patched), ("append to the plain text", appended)):
        te = QtWidgets.QTextEdit(); te.resize(500, 200)
        te.setPlainText(s)
        f(te, s)
        doc = te.document()
        cur = te.textCursor(); cur.movePosition(QtGui.QTextCursor.MoveOperation.End)
        print("   %-26s blocks %d  height %5.1f  last line red: %s  text %s" % (label, doc.blockCount(), doc.size().height(), cur.charFormat().foreground().color().name() == "#ff0000", ascii(te.toPlainText())))
