import html
from PyQt6 import QtCore, QtGui, QtWidgets
app = QtWidgets.QApplication(["x", "-platform", "offscreen"])
Qt = QtCore.Qt
print("PyQt", QtCore.PYQT_VERSION_STR, "Qt", QtCore.QT_VERSION_STR)
def helper(t):
    return '<span style="white-space: pre-wrap">{}</span>'.format(html.escape(t))
def qt_normal(t):
    return Qt.convertFromPlainText(t, Qt.WhiteSpaceMode.WhiteSpaceNormal)
def qt_pre(t):
    return Qt.convertFromPlainText(t, Qt.WhiteSpaceMode.WhiteSpacePre)
def label_lines(markup, width=420):
    lab = QtWidgets.QLabel(); lab.setWordWrap(True); lab.setText(markup); lab.setFixedWidth(width)
    doc = QtGui.QTextDocument(); doc.setDefaultFont(lab.font())
    if Qt.mightBeRichText(markup): doc.setHtml(markup)
    else: doc.setPlainText(markup)
    doc.setTextWidth(width)
    return lab.heightForWidth(width), ascii(doc.toPlainText())
one = "Failed to send backup: tar: write error"
multi = "Backup header retrieval failed (exit code 2): Starting Restorecopy\nArguments: /home/user/no-such-backup\n  Paths: backup-header"
long = "Writing backup to VM backup failed: " + "word " * 40
cases = {
 "place 3, 'ERROR: {}' one line": lambda f, t=one: "ERROR: {}".format(f(t)),
 "place 3, 'ERROR: {}' three lines": lambda f, t=multi: "ERROR: {}".format(f(t)),
 "place 3, 'ERROR: {}' long line": lambda f, t=long: "ERROR: {}".format(f(t)),
 "place 5, bare, three lines": lambda f, t=multi: f(t),
 "place 1, labels then description": lambda f: "<b>Build time:</b> 2026-11-01 10:00<br><br>" + f("Qubes OS template for debian-13-xfce."),
 "place 4, red title then two errors": lambda f, t=multi: '<b><font color="red">Finished with errors!</font></b><br />' + '<br />'.join(f(m) for m in (t, "Partially restored files left in ~/QubesIncoming")),
}
for name, build in cases.items():
    print("==", name)
    plain_markup = build(lambda t: t)
    print("   %-28s height %3d  text %s" % ("as plain text (stock, benign)", *label_lines(plain_markup)))
    for label, f in (("helper (span, pre-wrap)", helper), ("Qt convert, WhiteSpaceNormal", qt_normal), ("Qt convert, WhiteSpacePre", qt_pre)):
        h, txt = label_lines(build(f))
        print("   %-28s height %3d  text %s" % (label, h, txt[:150]))
