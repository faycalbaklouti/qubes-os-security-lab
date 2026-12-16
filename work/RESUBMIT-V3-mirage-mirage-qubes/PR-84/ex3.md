<!-- mirage/mirage-qubes#61 "RExec: Close connection with peer on unknown msgs by reynir", merged; opening text -->

This greatly improves the semantics of QRExec: instead of raising an exception, now an error is logged, and the connection is closed. Returning an error could be done at some point, the benefit would be that API clients would be able to handle such an Error different from Eof -- I'm not sure whether this is worth it, and clearly this can be done when needed.
