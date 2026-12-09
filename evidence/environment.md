# Environment verification

Checks captured on 2026-12-07 in the dedicated Ubuntu 22.04.5 LTS WSL 2 instance. //use code block of wsl -l -v that resulting our current WSL environments and inside that we can see the RAN-LAB-2204 as version 2 which means WSL 2 and then use lsb_release -ds to see the version of ubuntu//

| Check | Observed |
| --- | --- |
| Init process | `systemd`// use the code block of ps -p 1 -o comm=  that results systemd which means we have service manager that need to run the things such as open5gs and Mongodb // |
| TUN | Created `lab-test-tun` in a temporary network namespace |
| SCTP | Bound and listened on loopback in the temporary namespace |
| Open5GS N2 | `127.0.0.5:38412`, SCTP listener owned by `open5gs-amfd` |
| Open5GS N4 | SMF and UPF logged reciprocal PFCP associations on port 8805 |
| UPF tunnel | `ogstun` up with `10.45.0.1/16` |
| HTTP server smoke test | HTTP 200 for `GET /acceptance` from the core namespace |
| Pre-attach UE route | `Network is unreachable` for `10.45.0.1` from the UE namespace |

The HTTP client in the smoke test ran in the same namespace as the server. UE user-plane acceptance requires a separate request from the UE namespace after PDU session establishment.
