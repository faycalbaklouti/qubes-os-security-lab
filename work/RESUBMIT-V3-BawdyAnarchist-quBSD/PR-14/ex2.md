A comment by the maintainer (BawdyAnarchist) on issue #9, 2025-07-24, describing the Xephyr setup and the clipboard broker. Verbatim.

Hi @mtlll , sorry for the significant delay in response. There was a moment that I was pretty hardcore planning to push this into ports, but the window-segregation kinda stopped me in my tracks for awhile, and eventually got onto other projects.

I actually figured out the window-segregation issue - It's basically Xephyr with socat, to give each jail direct access to solely its own nested servers without having any access to the hosts /tmp/.X11. I have it working on my system right now, even managed to write a clipboard broker between the Xephyr displays that doesnt actually expose the clipboard to any other display until the user inputs a raw Keypress event only detectable on :0. Right now I'm struggling with getting more seamless OpenGL integration, with a GLX context on the GPU for hardware acceleration. This can be done via software, but, that's probably not gonna be good enough for certain applications.

But yes, your suspicion that it's sort of a "works for me rn" status is about correct. I am close, but closing the last major gaps and packaging it up, is still quite alot of work. The installer has to touch quite a many things directly on the host (altho I've done a good bit of work to limit that as much as possible), but I need to buy a cheap laptop for testing the installer script.

I'm not expecting to release a production build for probably many months, altho I do have the aspiration to do so one day. There's also plenty of other little bugs and ticks that need worked out. I think I'm pushing the limits of what's doable with shell scripts, lol. 

dispjails only on RAM would be an interesting nice-to-have. Definitely I have to get the more problematic bugs worked out first tho.
