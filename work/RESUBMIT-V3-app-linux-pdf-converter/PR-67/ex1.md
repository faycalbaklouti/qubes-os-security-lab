Support both python3-magic and python3-file-magic modules

Both are available in the Fedora repository, and they conflict. Some
other applications require one or the other, which (depending on a
software selection) causes pdf-converter conflicts. Since they both
provide the same functionality (just with a different API), support both
and adjust RPM dependencies to work with either.
