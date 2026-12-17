REPLACE "An x86 PV guest can crash Xen, and with it every domain on the host." WITH "An x86 PV guest can crash Xen and every domain on the host." because the simpler wording retains the host-wide impact.
REPLACE "The guest kernel needs no device, no I/O permission and no other" WITH "The guest kernel needs no device, I/O permission or other" because one negation covers all three prerequisites.
REPLACE "There is no embargo. My GitHub tracker is already public, including" WITH "No embargo. My public GitHub tracker includes" because the preceding paragraph already establishes that the evidence is public.
REPLACE "The excerpt below comes from" WITH "This excerpt is from" because the trace immediately follows.
REPLACE "The x86 helpers it calls next," WITH "The x86 helpers," because the preceding sentence already establishes the call order.
DELETE "Some of those pages are out of reach." because the SeaBIOS example immediately establishes that limitation.
REPLACE "the guest flushed all of its 630,016 pages this way and Xen" WITH "the guest flushed all 630,016 of its pages and Xen" because the preceding explanation establishes how the pages were flushed.
REPLACE "A debug build reaches the page through the map cache, where the next" WITH "A debug build uses the map cache, where the next" because the mapping distinction remains clear.
REPLACE "A debug build of the same source crashed on the" WITH "The same source built for debug crashed on the" because the previous sentence already introduces debug builds.
REPLACE "Debug builds aren't security supported, so I give the debug run only" WITH "Debug builds lack security support, so this run counts only" because the shorter wording preserves the evidence limitation.
