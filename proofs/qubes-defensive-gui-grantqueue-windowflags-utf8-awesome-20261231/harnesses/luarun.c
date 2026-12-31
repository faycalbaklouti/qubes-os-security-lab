/* Minimal runner for qubes-lua.lua on hosts that have the Lua 5.3 library but
 * no lua command. The library has no development files here, so the few
 * functions that are needed are declared by hand.
 *
 * usage: luarun SCRIPT QUBES-LUA-IN-PATH */
#include <stdio.h>
#include <stdint.h>
#include <stddef.h>

typedef struct lua_State lua_State;

lua_State *luaL_newstate(void);
void luaL_openlibs(lua_State *L);
int luaL_loadfilex(lua_State *L, const char *filename, const char *mode);
int lua_pcallk(lua_State *L, int nargs, int nresults, int msgh, intptr_t ctx,
        void *k);
const char *lua_pushstring(lua_State *L, const char *s);
void lua_setglobal(lua_State *L, const char *name);
const char *lua_tolstring(lua_State *L, int index, size_t *len);
void lua_close(lua_State *L);

int main(int argc, char **argv)
{
    lua_State *L;
    int status;

    if (argc != 3) {
        fprintf(stderr, "usage: %s SCRIPT QUBES-LUA-IN-PATH\n", argv[0]);
        return 2;
    }
    L = luaL_newstate();
    luaL_openlibs(L);
    lua_pushstring(L, argv[2]);
    lua_setglobal(L, "QUBES_LUA_PATH");
    status = luaL_loadfilex(L, argv[1], NULL);
    if (status == 0)
        status = lua_pcallk(L, 0, 0, 0, 0, NULL);
    if (status != 0) {
        fprintf(stderr, "%s\n", lua_tolstring(L, -1, NULL));
        return 1;
    }
    lua_close(L);
    return 0;
}
