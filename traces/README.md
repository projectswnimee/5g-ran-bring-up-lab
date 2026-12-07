# Manual user-plane replay

On 2026-12-07 at 19:53 Asia/Colombo, the route lookup and HTTP request were rerun from the laptop's Ubuntu shell after recovery. The output below contains the relevant route and HTTP response lines.

```text
10.45.0.1 dev tun_srsue src 10.45.0.3 uid 0
HTTP/1.0 200 OK
Content-Type: text/plain
Content-Length: 28

5G user-plane acceptance OK
```

The route selects the UE tunnel and the response confirms application reachability. See the [baseline and recovery evidence](../evidence/acceptance.md) for the corresponding control-plane and server checks.
