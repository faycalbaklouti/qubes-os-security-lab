#!/usr/bin/python3
"""Capture the whole dom0 screen (root window of :0) and count pixels of three colours:
the marker colour of the test images, and the red and green the dialogs use for their own text.

usage: grab.py <file.png>
"""
import sys

from PyQt6 import QtGui

COLOURS = {"marker": (255, 0, 255), "red": (255, 0, 0), "green": (0, 128, 0)}
APP = QtGui.QGuiApplication(sys.argv[:1])


def capture():
    return APP.primaryScreen().grabWindow(0).toImage().convertToFormat(QtGui.QImage.Format.Format_RGB888)


def describe(image):
    counts = dict.fromkeys(COLOURS, 0)
    for y in range(image.height()):
        row = image.constScanLine(y).asstring(image.width() * 3)
        for name, colour in COLOURS.items():
            if bytes(colour) in row:
                counts[name] += sum(1 for x in range(0, len(row), 3) if row[x:x + 3] == bytes(colour))
    return "%dx%d %s" % (image.width(), image.height(),
                         " ".join("%s_pixels=%d" % item for item in counts.items()))


if __name__ == "__main__":
    screen = capture()
    screen.save(sys.argv[1])
    print(describe(screen))
