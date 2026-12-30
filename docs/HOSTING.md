# Hosting Fourfold friend fights

## Default public service (1.2.0)

Fourfold 1.2.0 ships with a hosted HTTPS/WSS endpoint, set by `fourfold/friends/endpoint` in project.godot. The default clients use https://fourfold-production-15809cb1.up.railway.app. Players share a six-character code; no address entry, inbound ports or router configuration is required. Nearby Only works over LAN independently of the hosted service.

The hosted reverse proxy is built from the standalone server archive emitted by ops/make_bundle.py. The Dockerfile runs as a non-root user, checks the Godot release and pack digests, and exposes only HTTP/WebSocket ingress. The authoritative Godot directory and room ports remain loopback-only. The service has bounded room allocation, short-lived random tickets, frame/body limits, rate limits and egress limits; these are not a guarantee against abuse. Monitor the hosting allowance and retain an immediate shutdown/rollback path. The Free service may sleep, exhaust its allocation or restart, in which case its in-memory lobbies disappear. Do not place signing keys, local credentials or development artifacts in a server archive. Check the public /health endpoint and both clients before distributing them.

## Optional legacy UDP self-hosting

The following instructions are for the optional direct UDP hub, not the default Railway service. Two players need the same reachable hub. UDP 32845 serves the directory and UDP 32846–32853 serve the eight possible rooms. Use a trusted private network or restrict ingress to authorized test networks; direct UDP does not have the public HTTPS/WSS transport protections. The included systemd unit initially listens on loopback only.

## Choose a host

| Option | Budget | What to check |
|---|---|---|
| Existing authorized Linux VM | No new server fee if it has spare capacity | Prefer a stable public IPv4 address close to both players. Check its traffic allowance. |
| [Oracle Cloud Always Free](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm) | $0 within the eligible allocation | The AMD E2.1.Micro includes 1 GB RAM, a public IP and a small burstable CPU allocation. Availability depends on the home region. Oracle can reclaim idle machines. Start with one room and measure. |
| [DigitalOcean Basic Droplet](https://www.digitalocean.com/pricing/droplets) | US$6 per month for 1 GiB, one shared vCPU and 1,000 GiB transfer, or US$12 for 2 GiB and 2,000 GiB | A practical pilot if free capacity is unavailable. [Outbound overage](https://docs.digitalocean.com/platform/billing/bandwidth/) is US$0.01 per GiB. Confirm regional pricing, taxes, IP charges and optional backups at checkout. |

Eight rooms is a software limit. Measure how many a chosen host can run at the 60 Hz simulation rate before opening a wider test. Check bandwidth during actual 3v3 exchanges, CPU saturation and latency from each player's region. Set a cost alert before enabling a paid service.

## Stage a release

1. Get the owner's approval for the provider, region, budget and intended audience. Use a dedicated Linux VM with systemd. Keep public game ingress closed while staging. Retain a separate administrator access path restricted to the operator.
2. Use [Godot 4.8 stable, Standard](https://godotengine.org/download/archive/4.8-stable/) for the VM architecture. Verify the download against the release checksums. Copy the executable, the matching release's **Fourfold.pck**, and **ops/fourfold-hub.service** to a staging directory. Keep signing keys, development tools and the original reference video off the server. Check the pack against the accompanying SHA256SUMS.txt before use.
3. From that staging directory, with the extracted Linux engine named `godot`, install the files. The service runs without a desktop session under a [dynamically allocated service user](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html). The engine and pack remain root-owned.

```sh
sudo install -d -m 0755 /opt/fourfold
sudo install -m 0755 godot /opt/fourfold/godot
sudo install -m 0644 Fourfold.pck /opt/fourfold/Fourfold.pck
sudo install -m 0644 ops/fourfold-hub.service /etc/systemd/system/fourfold-hub.service
sudo systemd-analyze verify /etc/systemd/system/fourfold-hub.service
sudo systemctl daemon-reload
sudo systemctl start fourfold-hub
sudo journalctl -u fourfold-hub -n 30 --no-pager
sudo ss -lunp 'sport = :32845'
```

Expect `HUB_READY UDP 32845 rooms 32846-32853` and a listener at `127.0.0.1:32845`. If the service fails to load a resource, check that the engine and pack are from the same release. For a source checkout, test from the project directory with [Godot's command-line options](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) instead.

```sh
/opt/fourfold/godot --headless --path . --import
/opt/fourfold/godot --headless --max-fps 60 --path . -- --hub --port=32845 --local
```

Use only one instance on a given range. The second command stays in the foreground until stopped. The `--` separator sends the remaining arguments to Fourfold. Keep `--local` for loopback tests. [Godot's dedicated server guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html) explains headless builds.

## Pilot across two networks

1. Reserve a stable public IPv4 or a DNS A record pointing to it. Use a DNS-only record with a standard DNS provider. [An HTTP proxy cannot forward this UDP game traffic](https://developers.cloudflare.com/dns/proxy-status/limitations/).
2. Allow inbound UDP 32845–32853 from the two test networks in **both** the provider firewall and the VM firewall. Keep other game ingress closed. See [provider firewall rules](https://docs.digitalocean.com/products/networking/firewalls/how-to/configure-rules/). Opening only the directory port lets clients find a room but prevents the fight from connecting.
3. On the approved VM, use `sudo systemctl edit fourfold-hub` to add this override. It removes the loopback restriction. The firewall controls who can reach the hub.

```ini
[Service]
ExecStart=
ExecStart=/opt/fourfold/godot --headless --max-fps 60 --main-pack /opt/fourfold/Fourfold.pck -- --hub --port=32845
```

4. Run `sudo systemctl restart fourfold-hub` and verify the journal again. In the release source edit the existing setting in **project.godot**, replacing the reserved example hostname with the real server address. Export Windows and Android from the same revision. Verify the new PCK, deploy it while rooms are empty and restart the service before distributing test builds.

```ini
[fourfold]
friends/endpoint="fight.example.org:32845"
```

5. Use two separate networks, for example a Windows PC on Wi-Fi and Android on mobile data. Create a private room on one and enter its code on the other. Check both rosters, damage, a defensive escape, a completed round, a rematch and a reconnect. Repeat with a second private room and a quick match to check isolation. A loopback test alone cannot verify this path.
6. After the pilot, use `sudo systemctl enable fourfold-hub` for boot persistence if continuous service is approved. To close access, close the provider and VM game rules, stop the service, and remove the network-facing override before any future local test.

## Operating limits

Codes are short-lived invitations. Anyone with the code and network access may try to join. Keep pilots limited to trusted players, avoid logging codes, and enforce traffic limits at the network edge before broader exposure. Never use player names or invites to carry private information. A restart loses active fights and in-memory rooms. Drain sessions before updates and keep the previous matching clients and pack for rollback. Stopping the service alone can leave paid infrastructure billing.
