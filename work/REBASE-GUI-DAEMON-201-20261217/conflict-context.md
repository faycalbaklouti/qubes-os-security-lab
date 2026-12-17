# Conflict when rebasing QubesOS/qubes-gui-daemon#201 (head 3ff5bfcc27) onto main cd07eadd (= #193 head)

git rebase origin/main: commit 1 (c77a37e5) applies cleanly; commit 2 (3ff5bfcc) conflicts in gui-daemon/xside.c:

```
diff --cc gui-daemon/xside.c
index 3f97766,28f16ac..0000000
--- a/gui-daemon/xside.c
+++ b/gui-daemon/xside.c
@@@ -3878,7 -3859,13 +3877,17 @@@ static void handle_map(Ghandles * g, st
          moveresize_vm_window(g, vm_window, false);
      vm_window->is_mapped = 1;
  
++<<<<<<< HEAD
 +    map_vm_window(g, vm_window);
++=======
+     /* Put an override redirect window in its place before mapping it, so it
+      * isn't shown above a screensaver while the stacking order is queried.
+      * Raise it only if no screensaver is active. */
+     if (vm_window->override_redirect && restack_windows(g, vm_window) == -1)
+         XRaiseWindow(g->display, vm_window->local_winid);
+ 
+     (void) XMapWindow(g->display, vm_window->local_winid);
++>>>>>>> 3ff5bfc (Keep qube popups below the lock screen when they are mapped)
  
      if (vm_window->override_redirect) {
          /* force window update to draw colorful frame, even when VM have not
```

## #193 as merged (4d8c2519..cd07eadd), gui-daemon/

```diff
diff --git a/gui-daemon/xside.c b/gui-daemon/xside.c
index a46bc72..d2897d3 100644
--- a/gui-daemon/xside.c
+++ b/gui-daemon/xside.c
@@ -2082,6 +2082,19 @@ static int fix_docked_xy(Ghandles * g, struct windowdata *vm_window, const char
     return ret;
 }
 
+/* Map the local window. Without override-redirect this sends a MapRequest to
+ * the window manager, which can frame and map the window later, even after
+ * an XUnmapWindow(). Remember the request until a MapNotify shows that the X
+ * server handled it. */
+static void map_vm_window(Ghandles * g, struct windowdata *vm_window)
+{
+    if (!vm_window->override_redirect) {
+        vm_window->map_request_pending = true;
+        vm_window->map_request_serial = XNextRequest(g->display);
+    }
+    (void) XMapWindow(g->display, vm_window->local_winid);
+}
+
 /*
  * Undo the calculations that fix_docked_xy did, then perform move&resize.
  * Optionally apply vm_window->override_redirect. */
@@ -2142,7 +2155,7 @@ static void moveresize_vm_window(Ghandles * g, struct windowdata *vm_window,
                 CWOverrideRedirect, &attr);
     }
     if (vm_window->is_mapped && apply_override_redirect)
-        XMapWindow(g->display, vm_window->local_winid);
+        map_vm_window(g, vm_window);
 }
 
 /* force window to not hide its frame
@@ -2274,10 +2287,12 @@ static int validate_override_redirect(Ghandles * g, struct windowdata *vm_window
         return 0;
 
     /*
-     * Do not allow changing override_redirect of a mapped window, but still
+     * Do not allow changing override_redirect of a mapped window, or of a
+     * window that the window manager has framed or may still frame, but still
      * force it off if window is getting too big.
      */
-    if (vm_window->is_mapped)
+    if (vm_window->is_mapped || vm_window->map_request_pending ||
+            vm_window->local_frame_winid)
         req_override_redirect = vm_window->override_redirect;
 
     avail = (uint64_t) g->work_width * (uint64_t) g->work_height;
@@ -2803,6 +2818,9 @@ static void process_xevent_mapnotify(Ghandles * g, const XMapEvent * ev)
     int ret;
     XWindowAttributes attr;
     CHECK_NONMANAGED_WINDOW(g, ev->window);
+    /* an older MapNotify may still be queued, compare request serials */
+    if ((long)(ev->serial - vm_window->map_request_serial) >= 0)
+        vm_window->map_request_pending = false;
     if (vm_window->is_mapped)
         return;
     ret = XGetWindowAttributes(g->display, vm_window->local_winid, &attr);
@@ -3860,7 +3878,7 @@ static void handle_map(Ghandles * g, struct windowdata *vm_window)
         moveresize_vm_window(g, vm_window, false);
     vm_window->is_mapped = 1;
 
-    (void) XMapWindow(g->display, vm_window->local_winid);
+    map_vm_window(g, vm_window);
 
     if (vm_window->override_redirect) {
         /* force window update to draw colorful frame, even when VM have not
@@ -3875,6 +3893,26 @@ static void handle_map(Ghandles * g, struct windowdata *vm_window)
     }
 }
 
+/* handle VM message: MSG_UNMAP
+ * Withdraw the window */
+static void handle_unmap(Ghandles * g, struct windowdata *vm_window)
+{
+    /*
+     * Mapping/unmapping of a docked window should be done via setting
+     * _XEMBED_INFO property. Consider doing this in the future, but definitely
+     * avoid direct action behind embedder backs.
+     */
+    if (vm_window->is_docked)
+        return;
+    vm_window->is_mapped = 0;
+    /* Unmap the window and send the synthetic UnmapNotify that ICCCM 4.1.4
+     * requires for the transition to the Withdrawn state, so that the window
+     * manager releases the window even if it is already unmapped (iconic). */
+    (void) XWithdrawWindow(g->display, vm_window->local_winid, g->screen);
+    if (vm_window->remote_winid != FULLSCREEN_WINDOW_ID)
+        release_mapped_mfns(g, vm_window);
+}
+
 /* handle VM message: MSG_DOCK
  * Try to dock window in the tray
  * Rest of XEMBED protocol is catched in VM */
@@ -4291,17 +4329,7 @@ static void handle_message(Ghandles * g)
         break;
     case MSG_UNMAP:
         CHECK_LEN(0, UNMAP);
-        /*
-         * Mapping/unmapping of a docked window should be done via setting
-         * _XEMBED_INFO property. Consider doing this in the future, but definitely
-         * avoid direct action behind embedder backs.
-         */
-        if (vm_window->is_docked)
-            break;
-        vm_window->is_mapped = 0;
-        (void) XUnmapWindow(g->display, vm_window->local_winid);
-        if (vm_window->remote_winid != FULLSCREEN_WINDOW_ID)
-            release_mapped_mfns(g, vm_window);
+        handle_unmap(g, vm_window);
         break;
     case MSG_CONFIGURE:
         CHECK_LEN(sizeof(struct msg_configure), CONFIGURE);
diff --git a/gui-daemon/xside.h b/gui-daemon/xside.h
index 552768d..091d67c 100644
--- a/gui-daemon/xside.h
+++ b/gui-daemon/xside.h
@@ -123,6 +123,10 @@ struct windowdata {
     int x;
     int y;
     int is_mapped;
+    /* XMapWindow() without override-redirect was sent, and the window
+     * manager may not have mapped the window for it yet */
+    bool map_request_pending;
+    unsigned long map_request_serial; /* request serial of that XMapWindow() */
     int is_docked;        /* is it docked tray icon */
     XID remote_winid;    /* window id on VM side */
     Window local_winid;    /* window id on X side */
```

## #201 head against its base 4d8c2519

```diff
diff --git a/gui-daemon/xside.c b/gui-daemon/xside.c
index a46bc72..28f16ac 100644
--- a/gui-daemon/xside.c
+++ b/gui-daemon/xside.c
@@ -3757,8 +3757,9 @@ static bool should_keep_on_top(Ghandles *g, Window window) {
 }
 
 
-/* Move a newly mapped override_redirect window below windows that need to be
- * kept on top, i.e. screen lockers. Returns new index (-1 == top of all) */
+/* Move an override_redirect window below windows that need to be kept on
+ * top, i.e. screen lockers. Returns the index of the bottom-most such window,
+ * or -1 if the search found none */
 static int restack_windows(Ghandles *g, struct windowdata *vm_window)
 {
     Window root;
@@ -3778,25 +3779,23 @@ static int restack_windows(Ghandles *g, struct windowdata *vm_window)
 
     /* Traverse children_list, looking for bottom-most window that
      * need to be kept on top. The list is bottom-to-top, so we record only the
-     * first such window, and break as soon as we encounter our own window. */
+     * first such window. Unmapping keeps the stacking order, so our own
+     * window can already be below such a window when it is mapped again. */
 
     current_pos = -1;
     goal_pos = -1;
     for (i = 0; i < (int) children_count; i++) {
-        if (children_list[i] == vm_window->local_winid) {
+        if (children_list[i] == vm_window->local_winid)
             current_pos = i;
-            break;
-        } else if (goal_pos == -1 && should_keep_on_top(g, children_list[i]))
+        else if (goal_pos == -1 && should_keep_on_top(g, children_list[i]))
             goal_pos = i;
     }
 
     /* Reorder if needed */
 
-    if (current_pos != -1 && goal_pos != -1) {
+    if (current_pos != -1 && goal_pos != -1 && current_pos > goal_pos) {
         Window to_restack[2];
 
-        assert(current_pos > goal_pos);
-
         if (g->log_level > 0) {
             fprintf(stderr, "restack_windows: moving window 0x%x deeper\n",
                     (int) vm_window->local_winid);
@@ -3860,17 +3859,18 @@ static void handle_map(Ghandles * g, struct windowdata *vm_window)
         moveresize_vm_window(g, vm_window, false);
     vm_window->is_mapped = 1;
 
+    /* Put an override redirect window in its place before mapping it, so it
+     * isn't shown above a screensaver while the stacking order is queried.
+     * Raise it only if no screensaver is active. */
+    if (vm_window->override_redirect && restack_windows(g, vm_window) == -1)
+        XRaiseWindow(g->display, vm_window->local_winid);
+
     (void) XMapWindow(g->display, vm_window->local_winid);
 
     if (vm_window->override_redirect) {
         /* force window update to draw colorful frame, even when VM have not
          * sent any content yet */
         do_shm_update(g, vm_window, 0, 0, vm_window->width, vm_window->height);
-        if (restack_windows(g, vm_window) == -1) {
-            // Ensure override redirect window is raised after mapping
-            // But only if no screensaver is active
-            XRaiseWindow(g->display, vm_window->local_winid);
-        }
         XFlush(g->display);  // Ensure redraw and raise takes effect immediately
     }
 }
@@ -4565,7 +4565,7 @@ static void usage(FILE *stream)
     fprintf(stream, "          specify value as \"s:text\" for string, \"a:atom\" for atom, \"c:cardinal1,cardinal2,...\" for unsigned number(s)\n");
     fprintf(stream, " --title-name, -T\tprefix window titles with VM name\n");
     fprintf(stream, " --trayicon-mode\ttrayicon coloring mode (see below); default: tint\n");
-    fprintf(stream, " --screensaver-name\tscreensaver window name, can be repeated, default: xscreensaver\n");
+    fprintf(stream, " --screensaver-name\tscreensaver window name, can be repeated, default: xscreensaver, xfce4-screensaver\n");
     fprintf(stream, " --max-clipboard-size=SIZE\tmaximum clipboard size VM is allowed to send to global clipboard\n");
     fprintf(stream, " --max-clipboard-image-size=SIZE\tmaximum clipboard image size (bytes of RGBA) VM is allowed to send to global clipboard\n");
     fprintf(stream, " --help, -h\tshow command help\n");
@@ -4891,8 +4891,10 @@ static void parse_cmdline(Ghandles * g, int argc, char **argv)
         exit(1);
     }
 
-    if (screensaver_name_num == 0)
+    if (screensaver_name_num == 0) {
         g->screensaver_names[0] = "xscreensaver";
+        g->screensaver_names[1] = "xfce4-screensaver";
+    }
 
     if (argc != optind)
         errx(1, "GUI daemon takes no non-option arguments");
```
