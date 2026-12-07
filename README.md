# 5G RAN Bring-Up and Acceptance Lab

A single-cell 5G standalone lab on Windows and WSL 2. The software UE uses the prototype 5G SA mode of srsRAN 4G. ZeroMQ carries IQ samples over loopback TCP, so the lab needs no physical radio or SIM.

For a first replay, follow the [hands-on practice guide](PRACTICE.md). It pairs each manual check with the 5G procedure it verifies.

| Folder | Contents |
| --- | --- |
| [`config/`](config) | gNodeB configuration and UE template |
| [`scripts/`](scripts) | Environment setup, pinned builds, core startup, and local test server |
| [`traces/`](traces) | Sanitized output from the manual user-plane replay |
| [`evidence/`](evidence) | Baseline, fault, recovery, and environment checks |
| [`multi-ue-setup/`](multi-ue-setup) | Follow-on exercise plan for a future multi-UE run |

```text
srsUE <===== ZeroMQ IQ over TCP =====> srsRAN Project gNodeB
                                             |       |
                                     N2/NGAP |       | N3/GTP-U
                                        SCTP |       | UDP
                                             v       v
                                            AMF     UPF <-- N4/PFCP --> SMF
                                                     |
                                                  ogstun
                                                     |
                                          HTTP 10.45.0.1:8080

HTTP client runs in ranlab-ue, where the only non-loopback
interface during acceptance is the UE's tun_srsue device.
```

The AMF handles the gNodeB's NG Setup and UE registration. The SMF establishes the PDU session and programs the UPF. The UPF forwards user packets between the gNodeB's GTP-U tunnel and `ogstun`. The two namespaces have no external interfaces or default routes, and the test server binds to the UPF tunnel address.

## Versions

| Component | Version |
| --- | --- |
| Ubuntu on WSL 2 | Ubuntu 22.04.5 LTS, WSL 2.7.3.0 on the reference laptop |
| gNodeB | srsRAN Project `release_23_10_1` at `374200deefd8e1b96fab7328525fd593a808a641` |
| srsUE | srsRAN 4G `release_23_11` at `eea87b1d893ae58e0b08bc381730c502024ae71f` |
| Open5GS | Ubuntu packages `2.8.0~jammy5` |
| MongoDB | Community Server `8.0.38`, mongosh `2.14.3` |

The gNodeB and UE revisions match the examples in the srsRAN walkthrough. Ubuntu build libraries come from the Jammy package archive. MongoDB stores only the generated lab subscriber.

## Setup

Use a dedicated WSL distribution. From PowerShell with WSL already installed, run the following and create an Ubuntu user at first launch if prompted.

```powershell
wsl --install Ubuntu-22.04 --web-download --name RAN-Lab-2204 --no-launch
wsl -l -v
wsl -d RAN-Lab-2204
```

From the repository in Ubuntu, run these setup commands. `probe-linux.sh` creates and removes a temporary network namespace while testing a real TUN interface and SCTP listener. The two build commands install dependencies and compile the pinned source with ZeroMQ enabled. The core installer keeps service units masked so the lab can run the daemons explicitly inside its private namespace.

```bash
sudo bash scripts/probe-linux.sh
sudo bash scripts/install-build-dependencies.sh
sudo bash scripts/build-ran.sh
sudo bash scripts/install-core.sh
```

The core script configures PLMN `001/01` and TAC `7` to match the gNodeB. The lab uses slice SST `1` and creates a local soft-USIM profile with generated authentication material. The running database, UE config, and diagnostic logs live in the root-only directory `/var/lib/ran-lab`.

## Acceptance

Run each foreground process in its own terminal. Open all terminals in the repository inside the lab distribution.

1. Start the core in terminal A with `sudo bash scripts/core.sh`. Check that the AMF listens on `127.0.0.5:38412` with `sudo ip netns exec ranlab ss -lnpS`.
2. Start the gNodeB in terminal B. Check that the cell starts with the ZeroMQ sockets bound and that the AMF log records the addition of the gNodeB.

   ```bash
   sudo ip netns exec ranlab /opt/ran-lab/srsRAN_Project/build/apps/gnb/gnb -c config/gnb.yaml
   ```

   From another terminal, check the two sides of N2 with `sudo grep 'AMF connection established' /var/lib/ran-lab/logs/gnb.log` and `sudo grep 'Number of gNBs is now 1' /var/lib/ran-lab/logs/amf.log | tail -1`.

3. Start srsUE in terminal C. Look for registration and an assigned PDU-session address, then inspect the interface with `sudo ip -n ranlab-ue -4 addr show tun_srsue`.

   ```bash
   sudo ip netns exec ranlab env LD_LIBRARY_PATH=/opt/ran-lab/srsRAN_4G/build/lib/src/phy/rf \
     /opt/ran-lab/srsRAN_4G/build/srsue/src/srsue /var/lib/ran-lab/ue.conf
   ```

   From another terminal, check the NAS messages with `sudo grep -E 'Registration Complete|PDU Session Establishment successful' /var/lib/ran-lab/logs/ue.log`.

4. Start the HTTP server in terminal D. Use terminal E to verify the UE route, then make the HTTP request from that namespace pinned to `tun_srsue`. Check the server log for the UE address and HTTP 200.

   ```bash
   # Terminal D
   sudo ip netns exec ranlab python3 scripts/local-server.py

   # Terminal E
   sudo ip -n ranlab-ue route get 10.45.0.1
   sudo ip netns exec ranlab-ue curl --noproxy 10.45.0.1 --interface tun_srsue \
     --max-time 10 --fail --show-error --include http://10.45.0.1:8080/acceptance
   ```

## Configuration fault and recovery

After a successful baseline, stop srsUE and the gNodeB with Ctrl+C in their terminals. Keep the core and HTTP server running. Make a temporary copy of the gNodeB configuration with the AMF address changed from `127.0.0.5` to `127.0.0.55`. Compare the gNodeB's connection attempt with the actual SCTP listener. The wrong address fails at SCTP, before NG Setup or UE registration.

```bash
fault_config=$(mktemp)
sed -e 's/addr: 127\.0\.0\.5$/addr: 127.0.0.55/' \
    -e 's@logs/gnb.log@logs/gnb-fault.log@' config/gnb.yaml > "$fault_config"
sudo ip netns exec ranlab /opt/ran-lab/srsRAN_Project/build/apps/gnb/gnb -c "$fault_config"
rm -- "$fault_config"
```

Start the gNodeB with `config/gnb.yaml` again, restart srsUE, and repeat the same acceptance checks. Stop srsUE, the gNodeB, the HTTP server, and the core in that order with Ctrl+C.

## Results

The baseline and recovery runs passed all acceptance checks on 2026-12-07. See the [acceptance excerpts](evidence/acceptance.md) and [environment checks](evidence/environment.md).

## Sources

- [srsRAN single-host ZeroMQ walkthrough](https://docs.srsran.com/projects/project/en/latest/tutorials/source/srsUE/source/index.html#zeromq-based-setup)
- [srsRAN Project installation](https://docs.srsran.com/projects/project/en/latest/user_manuals/source/installation.html)
- [Open5GS quickstart](https://open5gs.org/open5gs/docs/guide/01-quickstart/)
- [MongoDB 8.0 on Ubuntu](https://www.mongodb.com/docs/v8.0/tutorial/install-mongodb-on-ubuntu/)
- [Microsoft WSL commands](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)
