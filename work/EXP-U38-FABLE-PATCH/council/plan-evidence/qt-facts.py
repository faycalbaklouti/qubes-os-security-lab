import html, sys
from PyQt6 import QtCore, QtGui, QtWidgets
app = QtWidgets.QApplication(["x", "-platform", "offscreen"])
print("PyQt", QtCore.PYQT_VERSION_STR, "Qt", QtCore.QT_VERSION_STR)
plain = "tar: can't read 'R&D' -> exit 2\n  second line <b>x</b>"
for owner in (QtGui, QtCore, QtWidgets):
    ns = getattr(owner, "Qt", None)
    for fn in ("convertFromPlainText", "mightBeRichText"):
        print(f"{owner.__name__}.Qt.{fn}:", hasattr(ns, fn) if ns else "no Qt namespace")
conv = None
for owner in (QtGui, QtCore):
    ns = getattr(owner, "Qt", None)
    if ns is not None and hasattr(ns, "convertFromPlainText"):
        conv = ns.convertFromPlainText
        might = ns.mightBeRichText
if conv:
    for mode in (QtCore.Qt.WhiteSpaceMode.WhiteSpacePre, QtCore.Qt.WhiteSpaceMode.WhiteSpaceNormal):
        out = conv(plain, mode)
        print(mode, "->", ascii(out))
        doc = QtGui.QTextDocument(); doc.setHtml("ERROR: " + out)
        print("   after 'ERROR: ' prefix, plain text of the document:", ascii(doc.toPlainText()), "blocks:", doc.blockCount())
def blocks(markup):
    doc = QtGui.QTextDocument(); doc.setHtml(markup)
    return ascii(doc.toPlainText()), doc.blockCount()
ours = '<span style="white-space: pre-wrap">{}</span>'.format(html.escape(plain))
print("helper ->", ascii(ours))
print("   after 'ERROR: ' prefix:", blocks("ERROR: " + ours))
esc = html.escape("tar: can't read 'R&D' -> exit 2")
print("escaped only, no tag:", ascii(esc))
if conv:
    print("   mightBeRichText(escaped only):", might(esc), "| with span:", might(ours), "| fixed first line + newline + markup:", might("Failed to fetch template list: \n<img src=x>"))
