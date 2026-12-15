# Source excerpts for the plan review

All from QubesOS/qubes-gui-daemon at the head of PR #201 (`deb2196a`, which is `main` `4d8c2519` plus two commits). Line numbers are those of that tree.

## gui-daemon/xside.c: x11_error_handler() (the BadWindow rules, commit 2de2bd8)

```c
  250  static int x11_error_handler(Display * dpy, XErrorEvent * ev)
  251  {
  252      /* log the error */
  253      dummy_handler(dpy, ev);
  254      if ((ev->request_code == X_DestroyWindow
  255           || ev->request_code == X_UnmapWindow
  256           || ev->request_code == X_ConfigureWindow
  257           || ev->request_code == X_GetProperty)
  258              && ev->error_code == BadWindow) {
  259          fprintf(stderr, "  someone else already destroyed this window, ignoring\n");
  260          return 0;
  261      }
  262      if (ev->request_code == X_SendEvent && ev->error_code == BadWindow) {
  263          fprintf(stderr, "  likely window manager restart in progress, ignoring\n");
  264          return 0;
  265      }
  266      /* Permit XGetWindowAttributes errors, as long as they're not for root_win */
  267      if (ev->request_code == X_GetWindowAttributes &&
  268          ev->error_code == BadWindow &&
  269          ev->resourceid != ghandles.root_win) {
  270  
  271          fprintf(stderr, "  someone else already destroyed this window, ignoring\n");
  272          return 0;
  273      }
  274  
  275  #ifdef MAKE_X11_ERRORS_FATAL
  276      exit(1);
  277  #endif
  278      return 0;
  279  }
```

## gui-daemon/xside.c: root window events selected in mkghandles()

```c
  715      /* get the work area */
  716      XSelectInput(g->display, g->root_win, PropertyChangeMask | StructureNotifyMask);
  717      update_work_area(g);
```

## gui-daemon/xside.c: process_xevent_propertynotify(), root branch

```c
 2850  /* handle local Xserver event: XPropertyEvent
 2851   * currently only _NET_WM_STATE is examined */
 2852  static void process_xevent_propertynotify(Ghandles *g, const XPropertyEvent *const ev)
 2853  {
 2854      long *state_list;
 2855      size_t nitems;
 2856      unsigned long i;
 2857      int maximize_flags_seen;
 2858      uint32_t flags;
 2859      struct msg_hdr hdr;
 2860      struct msg_window_flags msg;
 2861  
 2862      if (ev->window == g->root_win) {
 2863          if (ev->state == PropertyNewValue)
 2864              update_work_area(g);
 2865          return;
 2866      }
 2867      CHECK_NONMANAGED_WINDOW(g, ev->window);
 2868      if (ev->atom == g->wm_state) {
```

## gui-daemon/xside.c: process_xevent() (event buffering: events_max_delay, 100 ms by default for Whonix qubes)

```c
 3186  static void process_xevent(Ghandles * g)
 3187  {
 3188      XEvent event_buffer;
 3189      XNextEvent(g->display, &event_buffer);
 3190      if (g->ebuf_max_delay > 0) {
 3191          switch (event_buffer.type) {
 3192          case ConfigureNotify:
 3193          case ReparentNotify:
 3194          case MapNotify:
 3195              process_xevent_core(g, event_buffer);
 3196              break;
 3197          default:
 3198              ebuf_queue_xevent(g, event_buffer);
 3199              break;
 3200          }
 3201      } else {
 3202          process_xevent_core(g, event_buffer);
 3203      }
 3204  }
```

## gui-daemon/xside.c: should_keep_on_top(), restack_windows(), handle_map() as changed by #201

```c
 3727  /* Check if we should keep this window on top of others */
 3728  static bool should_keep_on_top(Ghandles *g, Window window) {
 3729      int ret;
 3730      XWindowAttributes attr;
 3731      XClassHint hint;
 3732      bool result;
 3733      int i;
 3734  
 3735      /* Check if the window has override_redirect attribute, and is mapped. */
 3736      ret = XGetWindowAttributes(g->display, window, &attr);
 3737      if (!(ret && attr.override_redirect && attr.map_state == IsViewable))
 3738          return false;
 3739  
 3740      /* Check if this is a dom0 screensaver window by looking at window class.
 3741       * (VM windows have a prefix, so this is not spoofable by a VM). */
 3742      ret = XGetClassHint(g->display, window, &hint);
 3743      if (!ret)
 3744          return false;
 3745  
 3746      result = false;
 3747      for (i = 0; i < MAX_SCREENSAVER_NAMES && g->screensaver_names[i]; i++) {
 3748          if (strcmp(hint.res_name, g->screensaver_names[i]) == 0) {
 3749              result = true;
 3750              break;
 3751          }
 3752      }
 3753  
 3754      XFree(hint.res_name);
 3755      XFree(hint.res_class);
 3756      return result;
 3757  }
 3758  
 3759  
 3760  /* Move an override_redirect window below windows that need to be kept on
 3761   * top, i.e. screen lockers. Returns the index of the bottom-most such window
 3762   * (-1 == there is none) */
 3763  static int restack_windows(Ghandles *g, struct windowdata *vm_window)
 3764  {
 3765      Window root;
 3766      Window parent;
 3767      Window *children_list;
 3768      unsigned int children_count;
 3769      int i, current_pos, goal_pos;
 3770  
 3771      /* Find all windows below parent */
 3772  
 3773      XQueryTree(g->display, g->root_win, &root, &parent, &children_list, &children_count);
 3774  
 3775      if (!children_list) {
 3776          fprintf(stderr, "XQueryTree returned an empty list\n");
 3777          return 0;
 3778      }
 3779  
 3780      /* Traverse children_list, looking for bottom-most window that
 3781       * need to be kept on top. The list is bottom-to-top, so we record only the
 3782       * first such window. Our own window can be anywhere: when it was mapped
 3783       * before, it stays where it was moved then. */
 3784  
 3785      current_pos = -1;
 3786      goal_pos = -1;
 3787      for (i = 0; i < (int) children_count; i++) {
 3788          if (children_list[i] == vm_window->local_winid)
 3789              current_pos = i;
 3790          else if (goal_pos == -1 && should_keep_on_top(g, children_list[i]))
 3791              goal_pos = i;
 3792      }
 3793  
 3794      /* Reorder if needed */
 3795  
 3796      if (current_pos != -1 && goal_pos != -1 && current_pos > goal_pos) {
 3797          Window to_restack[2];
 3798  
 3799          if (g->log_level > 0) {
 3800              fprintf(stderr, "restack_windows: moving window 0x%x deeper\n",
 3801                      (int) vm_window->local_winid);
 3802          }
 3803  
 3804          to_restack[0] = children_list[goal_pos];
 3805          to_restack[1] = vm_window->local_winid;
 3806  
 3807          XRestackWindows(g->display, to_restack, 2);
 3808      }
 3809  
 3810      XFree(children_list);
 3811      return goal_pos;
 3812  }
 3813  
 3814  
 3815  /* handle VM message: MSG_MAP
 3816   * Map a window with given parameters */
 3817  static void handle_map(Ghandles * g, struct windowdata *vm_window)
 3818  {
 3819      struct genlist *trans;
 3820      struct msg_map_info untrusted_txt;
 3821      XSetWindowAttributes attr;
 3822  
 3823      read_struct(g->vchan, untrusted_txt);
 3824      if (g->invisible)
 3825          return;
 3826      /* if mapped, don't allow changing attributes */
 3827      if (vm_window->is_mapped)
 3828          return;
 3829      /*
 3830       * Mapping/unmapping of a docked window should be done via setting
 3831       * _XEMBED_INFO property. Consider doing this in the future, but definitely
 3832       * avoid direct action behind embedder backs.
 3833       */
 3834      if (vm_window->is_docked)
 3835          return;
 3836      if (untrusted_txt.transient_for
 3837          && (trans =
 3838          list_lookup(g->remote2local,
 3839                  untrusted_txt.transient_for))) {
 3840          struct windowdata *transdata = trans->data;
 3841          vm_window->transient_for = transdata;
 3842          XSetTransientForHint(g->display, vm_window->local_winid,
 3843                       transdata->local_winid);
 3844      } else {
 3845          if (vm_window->transient_for)
 3846              XDeleteProperty(g->display, vm_window->local_winid,
 3847                      XA_WM_TRANSIENT_FOR);
 3848          vm_window->transient_for = NULL;
 3849      }
 3850  
 3851      vm_window->override_redirect =
 3852          validate_override_redirect(g, vm_window, !!(untrusted_txt.override_redirect));
 3853      attr.override_redirect = vm_window->override_redirect;
 3854      XChangeWindowAttributes(g->display, vm_window->local_winid,
 3855                              CWOverrideRedirect, &attr);
 3856      if (vm_window->override_redirect
 3857          && force_on_screen(g, vm_window, override_redirect_padding,
 3858                             "handle_map"))
 3859          moveresize_vm_window(g, vm_window, false);
 3860      vm_window->is_mapped = 1;
 3861  
 3862      /* Put an override redirect window in its place before mapping it, so it
 3863       * never shows up above a screensaver, not even for a moment. Raise it
 3864       * only if no screensaver is active. */
 3865      if (vm_window->override_redirect && restack_windows(g, vm_window) == -1)
 3866          XRaiseWindow(g->display, vm_window->local_winid);
 3867  
 3868      (void) XMapWindow(g->display, vm_window->local_winid);
 3869  
 3870      if (vm_window->override_redirect) {
 3871          /* force window update to draw colorful frame, even when VM have not
 3872           * sent any content yet */
 3873          do_shm_update(g, vm_window, 0, 0, vm_window->width, vm_window->height);
 3874          XFlush(g->display);  // Ensure redraw and raise takes effect immediately
 3875      }
 3876  }
 3877  
```

## gui-daemon/xside.c: main loop (one X event and one VM message per turn)

```c
 5390      send_xconf(&ghandles);
 5391  
 5392      for (;;) {
 5393          int busy;
 5394          if (ghandles.reload_requested) {
 5395              fprintf(stderr, "reloading X server parameters...\n");
 5396              reload(&ghandles);
 5397              ghandles.reload_requested = 0;
 5398          }
 5399          do {
 5400              busy = 0;
 5401              if (XPending(ghandles.display)) {
 5402                  process_xevent(&ghandles);
 5403                  busy = 1;
 5404              }
 5405              if (libvchan_data_ready(ghandles.vchan) >= (int)sizeof(struct msg_hdr)) {
 5406                  handle_message(&ghandles);
 5407                  busy = 1;
 5408              }
 5409              if (ghandles.ebuf_max_delay > 0) {
 5410                  ebuf_release_xevents(&ghandles);
 5411              }
 5412          } while (busy);
 5413          if (ghandles.ebuf_max_delay > 0) {
 5414              wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, ghandles.ebuf_next_timeout);
 5415          } else {
 5416              wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, VCHAN_DEFAULT_POLL_DURATION);
```

## gui-common/txrx-vchan.c: read_data() (fact 1 of the plan: it waits on the vchan only)

```c
   94  int read_data(libvchan_t *vchan, char *buf, int size)
   95  {
   96      int written = 0;
   97      int ret;
   98      while (written < size) {
   99          while (!libvchan_data_ready(vchan))
  100              wait_for_vchan_or_argfd_once(vchan, -1, 1000);
  101          ret = libvchan_read(vchan, buf + written, size - written);
  102          if (ret <= 0)
  103              handle_vchan_error(vchan, "read data");
  104          written += ret;
  105      }
  106  //      fprintf(stderr, "read %d bytes\n", size);
  107      return size;
  108  }
```

## qubes-core-qrexec `main` af105736, qrexec/tools/qrexec_policy_agent.py: the guard the dialog has today

```python
class FocusStealingHelper(GtkOneTimerHelper):
    def __init__(self, window, target_button, wait_seconds=1):
        GtkOneTimerHelper.__init__(self, wait_seconds)
        self._window = window
        self._target_button = target_button

        self._window.connect("window-state-event", self._window_state_event)

        self._target_sensitivity = False
        self._target_button.set_sensitive(self._target_sensitivity)

    def _window_changed_focus(self, window_is_focused):
        self._target_button.set_sensitive(False)
        self._invalidate_timer_completed()

        if window_is_focused:
            self._timer_schedule()
        else:
            self._invalidate_current_timer()

    def _window_state_event(self, window, event):
        assert (
            window == self._window
        ), "Window state callback called with wrong window"

        changed_focus = event.changed_mask & Gdk.WindowState.FOCUSED
        window_focus = event.new_window_state & Gdk.WindowState.FOCUSED

        if changed_focus:
            self._window_changed_focus(window_focus != 0)

        # Propagate event further
        return False

    def _timer_run(self, timer_id):
        self._target_button.set_sensitive(self._target_sensitivity)

    def request_sensitivity(self, sensitivity):
        if self._timer_has_completed() or not sensitivity:
            self._target_button.set_sensitive(sensitivity)

        self._target_sensitivity = sensitivity

    def can_perform_action(self):
        return self._timer_has_completed()


```

`RPCConfirmationWindow._show()` calls `self._rpc_window.set_keep_above(True)` before `show_all()`; Enter in the target field calls `_clicked_ok()`, which acts when `can_perform_action()` is true.
