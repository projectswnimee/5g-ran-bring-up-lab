# Multi-UE follow-on exercise

The verified lab uses one UE. A future multi-UE run would need a separate test subscriber and UE network namespace for each simulated phone, plus a ZeroMQ arrangement that connects both UEs to the same cell.

Start from the [srsRAN multi-UE walkthrough](https://docs.srsran.com/projects/project/en/latest/tutorials/source/srsUE/source/index.html#multi-ue-emulation). For each UE, verify registration, its own PDU session and IP address, the route through its tunnel, and an HTTP response from the local server. Run both UEs concurrently and match both source addresses in the server log.
