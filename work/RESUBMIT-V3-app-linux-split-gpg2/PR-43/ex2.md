When the service is called via qrexec this results in the home directory being in Pyhton's sys.path which means Python is looking for modules there too.
