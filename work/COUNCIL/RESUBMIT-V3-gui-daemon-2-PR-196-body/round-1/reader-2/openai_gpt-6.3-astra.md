1. This is a small fix to how xside reads the `_NET_WORKAREA` X11 property. The title suggests the read currently starts at the wrong offset.

2. Not stated.

3. It reads `_NET_WORKAREA` from the beginning of the property.

4. Not stated.

5. What offset does xside use today? What visible problem does that cause? Does the fix select the correct work area when there are multiple virtual desktops?

6. None. The title is the only text.

7. Yes, if available. I'd want to see the affected desktop configuration and the behavior before and after the fix. No such section is visible.
