REPLACE "A keypress message with a keycode of 256 or more" WITH "A keycode of 256 or more" because the next sentence identifies the keypress handler.
REPLACE "keycode from the message to the key synthesis" WITH "keycode to key synthesis" because the handler already establishes where the keycode comes from.
REPLACE "The stock GUI daemon doesn't send such keycodes, because" WITH "The stock GUI daemon doesn't send them because" because the preceding paragraph identifies the invalid keycodes.
REPLACE "Ignore such a keycode with a warning right after the message is read." WITH "Warn and ignore invalid keycodes immediately after reading the message." because the active form keeps both the warning and its timing.
REPLACE "The check comes before the CapsLock sync, the key synthesis and the" WITH "Do this before CapsLock sync, key synthesis and the" because the preceding sentence already describes the check.
DELETE "Keycodes below 256 are handled as before." because the stated boundary already makes clear which keycodes the change affects.
