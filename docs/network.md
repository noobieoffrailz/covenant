# Network

| Machine | At home | Over Tailscale |
|---|---|---|
| Pie | `192.168.1.240` | `ssh pie` |
| Minion | `192.168.1.233` | `ssh minion` |

- both addresses are fixed in the router (`http://192.168.1.1 → Local Network → Static leases`)
- nothing is open to the internet. Away from home, everything goes through Tailscale
- the rest of the home network can also be reached over Tailscale, through Pie

## DNS

Pi-hole (`192.168.1.240`) is set as the DNS server by hand on every device. The building's router doesn't allow changing its DNS server, and blocks other DHCP servers.

Tailscale also uses Pi-hole for DNS.

## Addresses

Every address points to Pie, where Caddy adds HTTPS and sends it to the right service. The `*.ile.me` certificate renews automatically.

| Address | Service | Runs on |
|---|---|---|
| `immich.ile.me` | Immich | Minion, `2283` |
| `mov.ile.me` | Jellyfin | Minion, `8096` |
| `arcane.ile.me` | Arcane | Minion, `3552` |
| `pihole.ile.me` | Pi-hole | Pie, `8080` |
| `ups.ile.me` | UPS status | Pie, `8081` |

- to add an address, see [pie.md](pie.md)
- only these names are in Pi-hole, not `*.ile.me`. Other subdomains work normally

If a new address works with `dig` but doesn't open on a Mac, clear the DNS cache:

```fish
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
```

## UPS

- the router, Pie and Minion are behind it
- it's connected to Pie with USB
- Pie tells Minion to shut down before the battery runs out
