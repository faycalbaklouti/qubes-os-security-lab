"""Stand-in for the term_colors module: livecheck only creates the object."""


class TermColors:
    """Returns an empty string for every color name."""

    def __getattr__(self, name: str) -> str:
        return ""
