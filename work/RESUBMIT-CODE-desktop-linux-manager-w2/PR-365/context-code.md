# Context for PR 365 (code on main 364dc8a and gui-daemon main 4d8c2519)

## qubes_config/widgets/gtk_utils.py on main (lines 54-57, 320-341)
```python
APPVIEWER_LOCK = "/var/run/qubes/appviewer.lock"
DATA = "/var/run/qubes/qubes-clipboard.bin"
FROM = "/var/run/qubes/qubes-clipboard.bin.source"
XEVENT = "/var/run/qubes/qubes-clipboard.bin.xevent"
@contextlib.contextmanager
def appviewer_lock():
    """Used for purposes of copying to Qubes Global Clipboard"""
    fd = os.open(APPVIEWER_LOCK, os.O_RDWR | os.O_CREAT, 0o0666)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        yield
    finally:
        fcntl.flock(fd, fcntl.LOCK_UN)
        os.close(fd)


def copy_to_global_clipboard(text: str):
    """Copy provided text to global clipboard"""
    with appviewer_lock():
        with open(DATA, "w", encoding="utf-8") as contents:
            contents.write(text)
        with open(FROM, "w", encoding="ascii") as source:
            source.write("dom0")
        with open(XEVENT, "w", encoding="ascii") as timestamp:
            timestamp.write(str(Gtk.get_current_event_time()))

```

Callers: qubes_config/global_config/thisdevice_handler.py:256 (Copy system information), qui/updater/progress_page.py:417 (copy update log).

## qui/clipboard.py on main: dom0 copy and its metadata writer (lines 454-538, fepitre 3c27009)
```python
    def copy_dom0_clipboard(self, *_args, **_kwargs):
        clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
        text = clipboard.wait_for_text()
        pixbuf = None if text else clipboard.wait_for_image()

        if not text and not pixbuf:
            self.send_notify(_("Dom0 clipboard is empty!"), icon="dialog-information")
            return

        try:
            with appviewer_lock():
                if pixbuf:
                    if not pixbuf.get_has_alpha():
                        pixbuf = pixbuf.add_alpha(False, 0, 0, 0)
                    width, height = pixbuf.get_width(), pixbuf.get_height()
                    rowstride, pixels = pixbuf.get_rowstride(), pixbuf.get_pixels()
                    rgba = b"".join(
                        pixels[y * rowstride : y * rowstride + width * 4]
                        for y in range(height)
                    )
                    with open(DATA, "w", encoding="utf-8") as contents:
                        contents.truncate(0)
                    with open(DATA_IMAGE, "wb") as image:
                        image.write(rgba)
                    sent_size = len(rgba)
                else:
                    with open(DATA, "w", encoding="utf-8") as contents:
                        contents.write(text)
                    if os.path.exists(DATA_IMAGE):
                        with open(DATA_IMAGE, "wb") as image:
                            image.truncate(0)
                    width, height = 0, 0
                    sent_size = os.path.getsize(DATA)
                with open(FROM, "w", encoding="ascii") as source:
                    source.write("dom0")
                with open(XEVENT, "w", encoding="ascii") as timestamp:
                    timestamp.write(str(Gtk.get_current_event_time()))
                self.write_metadata(
                    successful=1,
                    copy_action=1,
                    cleared=0,
                    sent_size=sent_size,
                    data_type=DATA_TYPE_IMAGE if pixbuf else DATA_TYPE_TEXT,
                    image_width=width,
                    image_height=height,
                )
            if pixbuf:
                self.update_clipboard_contents(
                    "dom0", "{}x{} image, {} bytes".format(width, height, sent_size)
                )
            else:
                self.update_clipboard_contents("dom0", "{} bytes".format(sent_size))
        except Exception:  # pylint: disable=broad-except
            self.send_notify(
                _("Error while accessing global clipboard!"),
                icon="dialog-error",
            )

    @staticmethod
    def write_metadata(**values):
        """
        Write the dom0 side of qubes-clipboard.bin.metadata.
        """
        fields = {
            "xevent_timestamp": Gtk.get_current_event_time(),
            "successful": 0,
            "copy_action": 0,
            "paste_action": 0,
            "malformed_request": 0,
            "oversized_request": 0,
            "cleared": 0,
            "qrexec_clipboard": 0,
            "sent_size": 0,
            "buffer_size": 256000,
            "data_type": DATA_TYPE_TEXT,
            "image_width": 0,
            "image_height": 0,
            "protocol_version_xside": 0x00010009,
            "protocol_version_vmside": 0x00010009,
        }
        fields.update(values)
        lines = ['"vmname":"dom0"']
        lines += ['"{}":{}'.format(key, value) for key, value in fields.items()]
        with open(METADATA, "w", encoding="ascii") as metadata:
            metadata.write("{\n" + ",\n".join(lines) + "\n}\n")
```

## qui/clipboard.py on main: watcher reading the record (lines 223-274)
```python
    def process_IN_CLOSE_WRITE(self, _unused=None):
        """Reacts to modifications of the FROM file"""
        metadata = {}
        with appviewer_lock():
            # an image copy leaves the text file empty or absent, so compare
            # the metadata against whichever data file is actually there
            data_mtime = max(
                (
                    os.path.getmtime(path)
                    for path in (DATA, DATA_IMAGE)
                    if os.path.isfile(path)
                ),
                default=0.0,
            )
            if os.path.isfile(METADATA) and os.path.getmtime(METADATA) >= data_mtime:
                # parse JSON .metadata file if qubes-guid protocol 1.8 or newer
                try:
                    with open(METADATA, "r", encoding="ascii") as metadata_file:
                        metadata = json.loads(metadata_file.read())
                except OSError:
                    return
                except json.decoder.JSONDecodeError:
                    return
            else:
                # revert to .source file on qubes-guid protocol 1.7 or older
                # synthesize metadata based on limited available information
                with open(FROM, "r", encoding="ascii") as vm_from_file:
                    metadata["vmname"] = vm_from_file.readline().strip("\n")

                metadata["copy_action"] = metadata["vmname"] != ""
                metadata["paste_action"] = metadata["vmname"] == ""

                try:
                    metadata["sent_size"] = os.path.getsize(DATA)
                except OSError:
                    metadata["sent_size"] = 0

                metadata["cleared"] = metadata["sent_size"] == 0
                metadata["qrexec_clipboard"] = False
                metadata["malformed_request"] = False
                metadata["oversized_request"] = metadata["sent_size"] >= 65000
                metadata["buffer_size"] = 65000

                if metadata["copy_action"] and metadata["sent_size"] == 0:
                    metadata["successful"] = False
                else:
                    metadata["successful"] = True

        if metadata["copy_action"]:
            self._copy(metadata=metadata)
        elif metadata["paste_action"]:
            self._paste(metadata=metadata)
```

## gui-daemon/xside.c on main: reading the record on copy and paste
```c
/* caller must take inter_appviewer_lock first */
static enum get_clipboard_xevent_result
get_clipboard_xevent_timestamp(bool logging, uint32_t *out_time) {
    struct clipboard_metadata metadata = {0};
    FILE *file;

    /* do not do a detailed logging for metadata parsing. handle non-existent
     * .metadata file independently here */
    file = fopen(QUBES_CLIPBOARD_FILENAME ".metadata", "r");
    if (!file && errno == ENOENT) {
        if (logging)
            perror("Can not get xevent timestamp from non-existent " QUBES_CLIPBOARD_FILENAME ".metadata");
        return METADATA_NO_FILE;
    } else if (!file) {
        if (logging)
            perror("Failed to open " QUBES_CLIPBOARD_FILENAME ".metadata");
        return METADATA_ERROR;
    } else {
       fclose(file);
    }

    if (!load_clipboard_metadata(&metadata, logging)) {
        if (logging)
            perror("Can not get xevent timestamp from " QUBES_CLIPBOARD_FILENAME ".metadata");
        return METADATA_ERROR;
    } else {
        *out_time = metadata.xevent_timestamp;
        return METADATA_OKAY;
    }
}


/* caller must take inter_appviewer_lock first */
static bool clipboard_holds_image(bool logging, unsigned int *width, unsigned int *height)
{
    struct clipboard_metadata metadata = {0};

    if (!load_clipboard_metadata(&metadata, logging))
        return false;
    if (metadata.data_type != CLIPBOARD_DATA_IMAGE || metadata.cleared)
        return false;
    *width = metadata.image_width;
    *height = metadata.image_height;
    return true;
}

    }

    /* paste */
    if (((int)ev->state & SPECIAL_KEYS_MASK) == g->paste_seq_mask
        && ev->keycode == XKeysymToKeycode(g->display, g->paste_seq_key)) {
        if (ev->type != KeyPress)
            return 1;
        inter_appviewer_lock(g, 1);
        switch (get_clipboard_xevent_timestamp(g->log_level > 0, &clipboard_file_xevent_time)) {
            case METADATA_NO_FILE:
                /* no other operation happened yet */
                break;
            case METADATA_ERROR:
                /* error already logged */
                inter_appviewer_lock(g, 0);
                return 1;
            case METADATA_OKAY:
                /* X11 time is just 32-bit miliseconds counter, which make it wrap
                 * every ~50 days - something that is realistic. Handle that
                 * wrapping too. */
                if (clipboard_file_xevent_time - (uint32_t)ev->time < (1U<<31)) {
                    /* some other clipboard operation happened in the meantime,
                     * discard request */
                    inter_appviewer_lock(g, 0);
                    fprintf(stderr,
                            "received clipboard xevent after some other clipboard op, discarding\n");
                    return 1;
                }
        }
        unsigned int image_width = 0, image_height = 0;
        bool is_image = clipboard_holds_image(g->log_level > 0,
                &image_width, &image_height);
        if (!evaluate_clipboard_policy(g, is_image)) {
            inter_appviewer_lock(g, 0);
```

## HW42 open PR QubesOS/qubes-desktop-linux-manager#361 (qui/clipboard.py only)
```diff
diff --git a/qui/clipboard.py b/qui/clipboard.py
index 839ec6d..0296540 100644
--- a/qui/clipboard.py
+++ b/qui/clipboard.py
@@ -74,6 +74,14 @@ APPVIEWER_LOCK = "/var/run/qubes/appviewer.lock"
 COPY_FEATURE = "gui-default-secure-copy-sequence"
 PASTE_FEATURE = "gui-default-secure-paste-sequence"
 
+MAX_CLIPBOARD_BUFFER_SIZE = 256000
+
+MAX_CLIPBOARD_IMAGE_WIDTH = 4096
+MAX_CLIPBOARD_IMAGE_HEIGHT = 4096
+MAX_CLIPBOARD_IMAGE_BUFFER_SIZE = (
+    MAX_CLIPBOARD_IMAGE_WIDTH * MAX_CLIPBOARD_IMAGE_HEIGHT * 4
+)
+
 DATA_TYPE_TEXT = 0
 DATA_TYPE_IMAGE = 1
 
@@ -466,19 +474,37 @@ class NotificationApp(Gtk.Application):
                     if not pixbuf.get_has_alpha():
                         pixbuf = pixbuf.add_alpha(False, 0, 0, 0)
                     width, height = pixbuf.get_width(), pixbuf.get_height()
+                    if (
+                        width > MAX_CLIPBOARD_IMAGE_WIDTH
+                        or height > MAX_CLIPBOARD_IMAGE_HEIGHT
+                    ):
+                        self.send_notify(
+                            _("Image in dom0 clipboard is too big!"),
+                            icon="dialog-information",
+                        )
+                        return
                     rowstride, pixels = pixbuf.get_rowstride(), pixbuf.get_pixels()
                     rgba = b"".join(
                         pixels[y * rowstride : y * rowstride + width * 4]
                         for y in range(height)
                     )
-                    with open(DATA, "w", encoding="utf-8") as contents:
+                    sent_size = len(rgba)
+                    assert sent_size <= MAX_CLIPBOARD_IMAGE_BUFFER_SIZE
+                    with open(DATA, "wb") as contents:
                         contents.truncate(0)
                     with open(DATA_IMAGE, "wb") as image:
                         image.write(rgba)
-                    sent_size = len(rgba)
                 else:
-                    with open(DATA, "w", encoding="utf-8") as contents:
-                        contents.write(text)
+                    text_enc = text.encode("utf-8")
+                    sent_size = len(text_enc)
+                    if sent_size > MAX_CLIPBOARD_BUFFER_SIZE:
+                        self.send_notify(
+                            _("Text in dom0 clipboard is too big!"),
+                            icon="dialog-information",
+                        )
+                        return
+                    with open(DATA, "wb") as contents:
+                        contents.write(text_enc)
                     if os.path.exists(DATA_IMAGE):
                         with open(DATA_IMAGE, "wb") as image:
                             image.truncate(0)
```
