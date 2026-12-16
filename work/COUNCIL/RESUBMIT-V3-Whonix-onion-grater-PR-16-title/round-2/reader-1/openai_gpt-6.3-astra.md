1. This is about which Tor hidden service descriptor events onion-grater forwards to each client. It restricts those events to the client's own onion services and descriptor lookups.

2. The title implies clients can receive events concerning other clients' onion services or lookups. The affected configurations and what information is exposed are not stated.

3. It limits `HS_DESC` events to the client's own onion services and lookups.

4. Not stated.

5. I'd check how onion-grater associates events with clients, whether concurrent lookups work, and whether legitimate notifications still reach the right clients.

6. None.

7. Yes. I'd want to see two clients receiving their own events without learning about each other's activity. The supplied title doesn't include a testing section.
