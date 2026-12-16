Listening on qubesdb events is set early, it's possible the request to
allow recording will come before pulseaudio context is fully set. That
may lead to errors like this:

    Connection to qube established, connecting to PulseAudio daemon
    rec pa_stream_new() failed: Invalid argument

Fix this by manipulating recording stream only after pulseaudio is fully
set (use u->rec_stdio_event as a proxy for that info). If it isn't, only
save requested state, context_state_callback() will later connect the
stream.

And also, fix error handling in connect_disconnect_rec_stream_locked() -
return early in case of error, quit() function only schedules
termination, but it does return.
