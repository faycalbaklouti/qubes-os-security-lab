/* Calls String.Length of the patched src/plugins/splash/script/script-lib-string.c.
 *
 * script_obj_as_string() is wrapped by the linker (-Wl,--wrap=script_obj_as_string),
 * so that the second call gets the NULL that the function may return.
 */
#include "script-lib-string.c"

static int as_string_fails;

char *__real_script_obj_as_string (script_obj_t *obj);

char *
__wrap_script_obj_as_string (script_obj_t *obj)
{
        if (as_string_fails)
                return NULL;
        return __real_script_obj_as_string (obj);
}

int
main (void)
{
        script_state_t state = { 0 };
        script_return_t ret;

        state.this = script_obj_new_string ("hello");
        ret = script_lib_string_length (&state, NULL);
        printf ("length of a string: %g\n", script_obj_as_number (ret.object));
        script_obj_unref (ret.object);

        as_string_fails = 1;
        ret = script_lib_string_length (&state, NULL);
        printf ("result without a string: %s\n", script_obj_is_null (ret.object) ? "null" : "not null");
        script_obj_unref (ret.object);

        script_obj_unref (state.this);
        return 0;
}
