Title: fix: add existence check to image file

Stumbled on this when calling `qvm-convert-img` and mistyped the file name, I had to wait until the DisposableVM finished its launch to get the error message. Nautilus & Gnome scripts already do their existence check so no change is needed on those.
