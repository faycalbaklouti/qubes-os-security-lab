import argparse
import json
import time
from Xlib import X, Xatom, display


def set_title(dpy, win, text):
    utf8 = dpy.intern_atom("UTF8_STRING")
    net_wm_name = dpy.intern_atom("_NET_WM_NAME")
    win.change_property(net_wm_name, utf8, 8, text.encode("utf-8"))
    win.change_property(Xatom.WM_NAME, Xatom.STRING, 8, text.encode("latin-1", "replace"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--kind", required=True, choices=["managed", "or_box", "titles"])
    ap.add_argument("--hold", type=float, default=6.0)
    args = ap.parse_args()

    dpy = display.Display(":0")
    screen = dpy.screen()
    cmap = screen.default_colormap
    wins = []

    if args.kind == "managed":
        bg = cmap.alloc_color(0x2000, 0x4000, 0x7000).pixel
        w = screen.root.create_window(
            100, 100, 400, 300, 0, screen.root_depth, X.InputOutput, X.CopyFromParent,
            background_pixel=bg, override_redirect=0,
        )
        set_title(dpy, w, "Diagnostic Managed")
        w.set_wm_class("diagmanaged", "DiagManaged")
        w.map()
        wins.append(w)

    elif args.kind == "or_box":
        bg = cmap.alloc_color(0x3000, 0x7000, 0x5000).pixel
        w = screen.root.create_window(
            920, 560, 140, 90, 0, screen.root_depth, X.InputOutput, X.CopyFromParent,
            background_pixel=bg, override_redirect=1,
        )
        set_title(dpy, w, "Diagnostic OR Box")
        w.set_wm_class("diagorbox", "DiagORBox")
        w.map()
        w.configure(stack_mode=X.Above)
        wins.append(w)

    elif args.kind == "titles":
        cases = [
            ("t_fake", "[vault] Settings"),
            ("t_long", "A" * 260),
            ("t_bidi", "\u202ecod.exe\u202c report.pdf"),
        ]
        for i, (cls_name, title_str) in enumerate(cases):
            w = screen.root.create_window(
                80 + i * 40, 80 + i * 40, 320, 160, 0, screen.root_depth, X.InputOutput, X.CopyFromParent,
                override_redirect=0,
            )
            set_title(dpy, w, title_str)
            w.set_wm_class(cls_name, cls_name.upper())
            w.map()
            wins.append(w)

    dpy.sync()
    print(json.dumps({"mapped": [w.id for w in wins], "kind": args.kind}), flush=True)
    t_end = time.monotonic() + args.hold
    while time.monotonic() < t_end:
        while dpy.pending_events():
            dpy.next_event()
        time.sleep(0.05)

    for w in wins:
        w.destroy()
    dpy.sync()


if __name__ == "__main__":
    main()
