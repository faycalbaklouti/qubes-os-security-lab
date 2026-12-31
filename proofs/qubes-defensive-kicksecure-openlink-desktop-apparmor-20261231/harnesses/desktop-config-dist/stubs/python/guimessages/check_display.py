"""Stand-in for guimessages.check_display."""


def exit_if_no_gui() -> None:
    """The checks run on the offscreen platform and need no display."""
