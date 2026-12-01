# nmap practice lab

A small network of deliberately weak hosts in Docker, plus an attacker
container with nmap. It started in the
[homelab](https://github.com/lguzm77/homelab) repository and lives here so it
stays apart from that stack. It runs on a laptop or on a Raspberry Pi (every
image is built for `amd64` and `arm64`).

The hosts sit on an internal Docker network, `10.66.66.0/24`. Nothing is
published on the host's ports and the targets cannot reach the internet, so
only the attacker container can see them. Keep it that way: do not add
`ports:` to `docker-compose.yml`.

## Start, scan, stop

From this directory:

```sh
docker compose up -d --build           # build and start the lab
docker compose exec attacker sh        # open a shell with nmap
docker compose down                    # stop and remove it
```

The attacker's working directory, `/scans`, is `./scans` on the host (ignored
by git), so `-oA` output survives a restart.

Skip `10.66.66.1`. It is the Docker bridge gateway, which is the host machine
itself, not a lab target. Add `--exclude 10.66.66.1` to range scans.

## Exercises

Work through these in order. Each one names the nmap feature it practises.
Answers are at the end.

1. **Host discovery.** Find every live host on `10.66.66.0/24` without port
   scanning (`-sn`). How does nmap find them on a local subnet, and why does
   `--disable-arp-ping` change the result's speed?
2. **Default scan.** Run a default TCP scan of each host. Which host looks
   empty? Prove that it is not.
3. **Port states.** Scan `10.66.66.50` and explain why its ports are `open`,
   `closed` or `filtered`. Then run an ACK scan (`-sA`) of ports 22, 80, 443
   and 8080 and explain `unfiltered`.
4. **Versions.** Identify the software and version on every open port (`-sV`).
   Which service runs on a port that is not its default?
5. **UDP.** One host also answers on UDP. Find it (`-sU --top-ports 20`) and
   read its system description with an NSE script.
6. **NSE scripts.** Use `--script` to prove each of these weaknesses:
   - an FTP server that allows anonymous login,
   - an SMB share readable by a guest,
   - a database whose root account has no password,
   - a key-value store with no authentication,
   - a web server that lists a directory it should hide,
   - an SSH server that accepts passwords.
7. **OS detection.** Run `-O` against one host. Why does every lab host give
   roughly the same answer?
8. **Output and timing.** Scan the whole lab with `-T4 -oA /scans/full` and
   open the three files. Compare the run time with `-T2`.

<details>
<summary>Answers</summary>

| Host | IP | What is there |
|---|---|---|
| web | 10.66.66.10 | nginx on 80, and on 8080 with directory listings and a `robots.txt` that names `/admin/` and `/backup/` |
| db | 10.66.66.20 | MariaDB on 3306, `root` with an empty password |
| cache | 10.66.66.21 | Valkey (Redis-compatible) on 6379, no password |
| files | 10.66.66.30 | vsftpd on 21 with anonymous login, Samba on 139/445 with a guest share `public` |
| legacy | 10.66.66.40 | BusyBox telnetd on 23, OpenSSH on 2222 (user `admin`, password `admin`), SNMP on UDP 161 with community `public` |
| firewall | 10.66.66.50 | iptables default deny: SSH on 22 and a web server on 80 are open, 443 is allowed but closed, every other port is filtered |

1. As root on the same subnet, nmap sends ARP requests, which every host
   answers whatever its firewall does. `--disable-arp-ping` falls back to ICMP
   and TCP probes.
2. `cache` looks empty: 6379 is not in nmap's default top 1000 ports.
   `nmap -p- 10.66.66.21` finds it.
3. `open`: a SYN got a SYN/ACK. `closed`: the firewall let the SYN through but
   nothing listens, so the kernel sent a RST. `filtered`: the firewall dropped
   the probe, so no reply came. An ACK scan only tests the firewall:
   `unfiltered` means the ACK reached the host (allowed), `filtered` means it
   was dropped.
4. SSH on `legacy` runs on 2222. `-sV` names it OpenSSH even though nmap's
   port table guesses `EtherNetIP-1`.
5. `nmap -sU -p161 --script snmp-sysdescr,snmp-info 10.66.66.40`
6. In order: `ftp-anon` (port 21 on files), `smb-enum-shares` (445 on files),
   `mysql-empty-password` (3306 on db), `redis-info` (6379 on cache),
   `http-enum` and `http-robots.txt` (8080 on web), `ssh-auth-methods`
   (2222 on legacy).
7. Containers share the host's Linux kernel, and OS fingerprinting reads the
   kernel's TCP/IP stack.
8. `-oA` writes `.nmap` (human), `.gnmap` (grepable) and `.xml`. `-T2` waits
   between probes, so it is much slower.

</details>

## Adding hosts

Most targets share one image, built from `Dockerfile` (stage `target`), and
`targets/start.sh` starts the services for the role given as the container's
command. To add a host, add a role to `start.sh`, its config to `targets/`, and
a service with a fixed `ipv4_address` to `docker-compose.yml`.
