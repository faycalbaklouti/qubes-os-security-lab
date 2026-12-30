/* Feeds bytes to on_key_event() of the patched src/libply-splash-core/ply-keyboard.c.
 *
 * usage: keyboard_harness FIRST [SECOND]
 * FIRST is put into the key buffer and on_key_event() runs. With SECOND, that is
 * appended to what the first call left in the buffer and on_key_event() runs again.
 * The output is the number of bytes left in the buffer and the bytes that the
 * input handler received, in hex. A call that does not return in 2 seconds is
 * killed by SIGALRM.
 */
#include "ply-keyboard.c"
#include <signal.h>

static char received[512];
static size_t received_size;

static void
on_input (void       *user_data,
          const char *input,
          size_t      size)
{
        (void) user_data;
        for (size_t i = 0; i < size; i++)
                received_size += snprintf (received + received_size, sizeof(received) - received_size,
                                           "%02x", (unsigned char) input[i]);
}

int
main (int    argc,
      char **argv)
{
        ply_keyboard_t *keyboard = ply_keyboard_new_for_terminal (NULL);
        ply_buffer_t *buffer = ply_buffer_new ();

        if (argc < 2)
                return 2;

        ply_keyboard_add_input_handler (keyboard, on_input, NULL);

        for (int i = 1; i < argc && i < 3; i++) {
                ply_buffer_append_bytes (buffer, argv[i], strlen (argv[i]));
                alarm (2);
                on_key_event (keyboard, buffer);
                alarm (0);
        }

        printf ("left=%zu received=%s\n", ply_buffer_get_size (buffer), received);
        return 0;
}
