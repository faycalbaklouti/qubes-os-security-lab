import html
from PyQt6 import QtCore, QtGui, QtWidgets
app = QtWidgets.QApplication(["x", "-platform", "offscreen"])
Qt = QtCore.Qt
print("PyQt", QtCore.PYQT_VERSION_STR, "Qt", QtCore.QT_VERSION_STR)
def helper(t):
    return '<span style="white-space: pre-wrap">{}</span>'.format(html.escape(t))
def shown(markup, width=420):
    lab = QtWidgets.QLabel(); lab.setWordWrap(True); lab.setText(markup); lab.setFixedWidth(width)
    doc = QtGui.QTextDocument(); doc.setDefaultFont(lab.font())
    rich = Qt.mightBeRichText(markup)
    if rich: doc.setHtml(markup)
    else: doc.setPlainText(markup)
    doc.setTextWidth(width)
    return "rich " if rich else "plain", lab.heightForWidth(width), ascii(doc.toPlainText())
def row(label, markup):
    print("   %-44s %s height %3d  text %s" % (label, *shown(markup)))
one = "Failed to send backup: tar: write error"
multi = "Backup header retrieval failed (exit code 2): Starting Restorecopy\nArguments: /home/user/no-such-backup\n  Paths: backup-header"
long = "Writing backup to VM backup failed: " + "word " * 40
ordinary = "tar: can't read 'R&D' -> exit 2"
hostile = 'x <img src="data:image/svg+xml;base64,AAAA"> <b>bold</b> &amp;'
stderr = "[Qrexec] qvm-template: error: no such repository 'R&D'\n[Qrexec]   see --help\nERROR: qrexec call 'qubes.TemplateSearch' failed.\n"
print("== place 7, 'Failed to fetch template list: \\n' + stderr")
prefix = "Failed to fetch template list: \n"
row("stock (Qt guesses plain text)", prefix + stderr)
row("helper around the whole message", helper(prefix + stderr))
row("helper around stderr only (not chosen)", prefix + helper(stderr))
row("stock, hostile stderr", prefix + hostile)
row("helper around the whole message, hostile", helper(prefix + hostile))
print("== place 3, 'ERROR: {}'")
for name, t in (("one line", one), ("three lines", multi), ("long line", long), ("ordinary punctuation", ordinary), ("hostile", hostile)):
    row("stock, " + name, "ERROR: {}".format(t))
    row("helper around the error only, " + name, "ERROR: {}".format(helper(t)))
    row("helper around the whole message, " + name, helper("ERROR: {}".format(t)))
print("   a translation with a line break before the error:")
row("helper around the error only", "FEHLER:\n{}".format(helper(one)))
row("helper around the whole message", helper("FEHLER:\n{}".format(one)))
print("== place 4, red title then the errors")
title = '<b><font color="red">Finished with errors!</font></b><br />'
errors = (multi, "Partially restored files left in ~/QubesIncoming/backup#restore-*, investigate them and/or clean them up")
row("stock", title + '<br />'.join(errors))
row("one span per error, joined with <br />", title + '<br />'.join(helper(m) for m in errors))
row("one span around the errors joined with \\n", title + helper('\n'.join(errors)))
row("stock, hostile", title + '<br />'.join((hostile, errors[1])))
row("one span, hostile", title + helper('\n'.join((hostile, errors[1]))))
