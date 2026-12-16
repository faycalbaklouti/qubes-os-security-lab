When widget is not initialized yet, simply take system time - surely
user didn't had a chance to set something different in the widget yet.
This fixes initial state to not block installation just because UI for
changing date is not initialized.

QubesOS/qubes-issues#9686
