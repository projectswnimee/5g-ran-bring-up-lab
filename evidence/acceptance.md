# Acceptance evidence

Tested on 2026-12-07 in the private WSL 2 lab. Times below use Asia/Colombo. The tables quote selected runtime output and show only lab addresses.

## Baseline

| Gate | Observed evidence |
| --- | --- |
| gNodeB and virtual radio | `Available radio types: zmq.` followed by `==== gNodeB started ===`. The TCP listener check showed gNodeB on loopback port `2000` and srsUE on `2001`. |
| N2 | gNodeB logged `AMF connection established`. AMF logged `[Added] Number of gNBs is now 1` at 19:46:33. |
| UE registration | srsUE logged `Handling Registration Accept` followed by `Sending Registration Complete`. |
| PDU session | srsUE logged `PDU Session Establishment successful. IP: 10.45.0.2`. |
| HTTP over UE user plane | Route to `10.45.0.1` used `dev tun_srsue src 10.45.0.2`. The UE client returned `HTTP/1.0 200 OK` and `5G user-plane acceptance OK`. The server logged `10.45.0.2`, `GET /acceptance HTTP/1.1` and status `200` at 19:48:13. |

## Fault

The gNodeB was stopped and restarted with AMF address `127.0.0.55` while Open5GS continued listening on `127.0.0.5:38412`. The gNodeB exited after reporting `Failed to connect SCTP socket to 127.0.0.55:38412. error="Connection refused"`. The UE namespace had no route to `10.45.0.1`. Comparing the attempted endpoint with the listening endpoint located the failure at the N2 transport stage.

An earlier attempt using AMF port `38413` was caught by this gNodeB release's configuration validator. The address change exercised the actual SCTP connection stage.

## Recovery

| Gate | Observed evidence |
| --- | --- |
| gNodeB and virtual radio | `Available radio types: zmq.` and `==== gNodeB started ===` after restoring `127.0.0.5`. |
| N2 | gNodeB logged `AMF connection established`. AMF logged `[Added] Number of gNBs is now 1` at 19:49:16. |
| UE registration | srsUE logged `Handling Registration Accept` followed by `Sending Registration Complete`. |
| PDU session | srsUE logged `PDU Session Establishment successful. IP: 10.45.0.3`. |
| HTTP over UE user plane | Route to `10.45.0.1` used `dev tun_srsue src 10.45.0.3`. The UE client returned `HTTP/1.0 200 OK` and `5G user-plane acceptance OK`. The server logged `10.45.0.3`, `GET /acceptance HTTP/1.1` and status `200` at 19:49:51. |
