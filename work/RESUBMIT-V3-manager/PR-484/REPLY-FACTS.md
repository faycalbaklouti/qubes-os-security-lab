# Reply facts: QubesOS/qubes-manager#484

Their request (marmarta, 10 Dec): "please do not use ctypes there ... Not sure which makes for the cleanest and least
over-engineered solution, but ctypes is not it." She also asked to "write as a person". The ctypes removal was already
answered on 10 Dec ("I dropped ctypes completely and switched to time.monotonic() ...").

What changed now (one revision, pushed together with a new description):
- The code was rewritten to do only what qui-clipboard's dom0 copy does: write the metadata of a text copy (one constant
  in qubes-guid's layout) and empty the image file, plus the size limit in the shape of desktop-linux-manager#361.
- Gone: the two helper functions, the umask change, the empty-text refusal, the reordered error handling and the .xevent
  file. clipboard.py goes from +91/-24 to +46/-3 lines.
- Tests are in their own commit.
- Still no ctypes.

Not done: nothing she asked for is left undone.
