1. This changes which events the admin API sends to subscribers. It excludes `features-request` from the `admin.Events` stream.

2. Not stated.

3. It stops sending `features-request` on `admin.Events`.

4. Not stated.

5. Why should this event stay internal? Do any existing subscribers rely on it? I'd check that feature requests still reach their intended handlers and that subscribers still receive ordinary feature changes.

6. None. I read the whole title.

7. Yes. I'd look for a test showing that the event no longer reaches subscribers while feature processing still works. No testing section is visible here.
