# Prints the compile and link flags of the configured xfce4-screensaver tree.
print-cflags: ; @echo '$(DEFS) $(DEFAULT_INCLUDES) $(AM_CPPFLAGS) $(CPPFLAGS) $(AM_CFLAGS) $(CFLAGS)'
print-libs: ; @echo '$(xfce4_screensaver_LDADD) $(LDFLAGS) $(LIBS)'
print-objects: ; @echo '$(am_xfce4_screensaver_OBJECTS)'
