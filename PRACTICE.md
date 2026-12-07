# Hands-on practice guide

Use the [video walkthrough](https://www.youtube.com/watch?v=SrawJvOwUk0) for the order of operations. Use the [lab README](README.md) for the commands and paths on WSL 2. At each gate, predict the result, run the check, and explain what the result proves.

## 1. Prepare the environment with the setup scripts

On a fresh installation, follow the README's setup section to create the Ubuntu instance. From the cloned repository inside Ubuntu, run the setup commands in order:

```bash
sudo bash scripts/probe-linux.sh
sudo bash scripts/install-build-dependencies.sh
sudo bash scripts/build-ran.sh
sudo bash scripts/install-core.sh
```

Read each script once. Identify where the gNodeB and srsUE revisions are pinned, where the ZeroMQ build option is enabled, and which script installs Open5GS. On an existing lab instance you can start with step 2.

## 2. Start Open5GS and check its N2 listener

From the repository, run `sudo bash scripts/core.sh` in its own terminal. If the core is already running, use the existing process. Inspect the following from another shell:

```bash
head -n 6 config/gnb.yaml
sudo ip netns exec ranlab ss -lnpS
```

Which address does the gNodeB bind locally? Which address and port must the AMF listen on? Find both values before moving on. Browse `scripts/prepare-core.py` to see how the core config is generated. Compare PLMN and TAC with `config/gnb.yaml`, then find the DNN in `config/ue.example.conf` and the subscriber generator.

## 3. Start the gNodeB and verify N2

Use the gNodeB startup command in the [acceptance section](README.md#acceptance). Then check the two ends of N2:

```bash
sudo grep 'AMF connection established' /var/lib/ran-lab/logs/gnb.log
sudo grep 'Number of gNBs is now 1' /var/lib/ran-lab/logs/amf.log | tail -1
```

Explain what the AMF listener, SCTP association, and AMF's acceptance of the gNodeB each tell you.

## 4. Start srsUE and verify its PDU session

Use the srsUE startup command in the [acceptance section](README.md#acceptance). Then run:

```bash
sudo grep -E 'Registration Complete|PDU Session Establishment successful' /var/lib/ran-lab/logs/ue.log
sudo ip -n ranlab-ue -4 addr show tun_srsue
```

Explain which message confirms UE registration, which confirms session establishment, and how the assigned IP appears on the Linux TUN interface.

## 5. Prove application traffic crosses the UE tunnel

Start the HTTP server using the [acceptance section](README.md#acceptance). Predict the device and source IP that Linux will choose for `10.45.0.1`, then run:

```bash
sudo ip -n ranlab-ue route get 10.45.0.1
sudo ip netns exec ranlab-ue curl --noproxy 10.45.0.1 \
  --interface tun_srsue -si http://10.45.0.1:8080/acceptance
```

Match the source IP from the route with the client IP in the server log. Explain why the route check and HTTP response are separate pieces of evidence. Examine `do_GET` in `scripts/local-server.py`, then predict what happens if you request `/wrong` through the same tunnel.

## 6. Reproduce and recover from a configuration fault

Follow the [fault and recovery commands](README.md#configuration-fault-and-recovery). Before starting the gNodeB with the temporary config, predict which gate fails first. Compare the attempted AMF address with the actual SCTP listener. Restore the working address and repeat the N2, registration, PDU session, and HTTP checks. Compare your observations with the [acceptance evidence](evidence/acceptance.md).

## 7. Write one small check yourself

Write a Bash script that looks up the route and requests `/acceptance`. Have it print `PASS` and return zero only when the route uses `tun_srsue` and the server returns HTTP 200. Use a variable for the destination, an `if` for each check, and a nonzero exit code for failure. Run it against both `/acceptance` and `/wrong` to exercise the two outcomes.
