## v3.10.18

- New: signed releases (suggested by AvalonOC). The script and the WebUI page are signed with SIGMON by Viktor Jaep. Updates from the menu, the WebUI and amtm are installed only when the signature matches the public key in the installed copy; otherwise they are refused and nothing is changed. The reason is shown and written to the system log.
- New: `ASNmanager.sh verify` checks the signatures of the installed script and WebUI page.
- Security: downloads of ASN Manager from GitHub now check the server certificate. Language packs are checked with SHA-256 sums that are part of the signed script.
- Change: menu option [18] now updates the same way as the WebUI: syntax check, backup, and the old version is restored if the new one does not start.

## v3.10.17

- New: the short command `asn` starts ASN Manager (SSH menu) - no need to type `/jffs/scripts/ASNmanager.sh`. The installer, the update and the menu set it up: an alias in `/jffs/configs/profile.add` (kept across reboots by the firmware) and, when Entware is installed, a link `/opt/bin/asn`. A program or alias that already uses the name `asn` is left alone. `ASNmanager.sh shortcut on|off|status` turns it on or off; the uninstall removes it. The README now also says that amtm is not needed to install, start or update ASN Manager.

## v3.10.16

- WebUI: the kill switch (and "VPN Director follows the failover") was shown as "off" after a reboot although it was on and working (reported by NetNewb124). The page reads both switches from failover.js, which lives in RAM and was written only by the failover round - and that runs only while a failover chain exists. Without a chain the file was missing after every reboot. It is now written with the page data and by the routing check every 5 minutes when it is missing. The kill switch itself was never turned off: the setting is kept on the router and applied at boot

## v3.10.15

- After every reboot the devices on a VPN line had no DNS for about 30 seconds: AdGuard Home already asked the stand-in addresses of the VPN DNS servers (198.18.53.x, "DNS per device"), but their rules were set only when "DNS follows the route" ran for the first time - every lookup ran into a 20 s timeout. The DNS rules and stand-in addresses of the last run are now kept on the router and set in the early step at boot (with the device lines and the kill switch), before dnsmasq and AdGuard Home pass on the first lookups. The system log line "Boot: early step" shows how many were set
- WebUI tab showed another add-on (e.g. the MerlinAU dashboard) after a reboot: when two add-ons mount their page at the same moment, both can take the same free page (userN.asp), and the one that writes last wins. The routing check every 5 minutes now notices when the page of the "ASN Manager" tab is missing or belongs to someone else and mounts it again on a free page (system log: "WebUI tab: its page was missing or taken by another add-on")
- WebUI tab could not be moved or mounted again when another add-on had bind-mounted something onto /tmp/menuTree.js: the menu changes failed with "sed: can't move ... Device or resource busy" and the tab kept pointing to the wrong page. The menu file is now changed by writing its content through instead of replacing the file
- The menu file of the router web interface could be mounted several times on top of each other (one mount per add-on): ASN Manager now takes all of them off before it mounts the shared menu once
- A menu entry "ASN Manager" that pointed to a page of another add-on stayed in the menu next to the right one (the router showed the other add-on). Mounting now removes every "ASN Manager" entry whose page is not an ASN Manager page, and the 5-minute check treats such an entry as a reason to mount again

## v3.10.14

- The menu (also as option 6 in amtm) opened only after about 20 seconds: at every start it mounted the WebUI tab again, wrote all page data and ran the routing check. Now it only checks that the tab is in place and mounts it only when it is missing or out of date; the page data and the routing check come from their own jobs as before. The update notice in the menu loads only the first 2 KB of the script from GitHub instead of all of it (over 500 KB at every redraw of the menu)
- Traffic statistics: an entry could show 0 B on the page although its counting rules counted (reported by AvalonOC on an RT-BE88U). When the counting rules were rebuilt, the page got the counter values of the round before; when they were rebuilt in every round, it kept showing old numbers - for an entry added in between, 0 B. The counters are now read again right after a rebuild. `stats diag` shows how often the counting rules were rebuilt in the last 10 minutes and what changed at the last rebuild (devices, sets, routes ...), to find out why they are rebuilt so often
- WebUI, Traffic: the table was wider than the card when rows were expanded (long device or interface names in the first column), and its right side - packets and share - was cut off. The first column now wraps, and if a table is still too wide (small screens) it can be scrolled sideways instead of being cut off - for every table of the page

## v3.10.13

- Own presets showed up twice when the same presets.txt was on the router and on the USB device (for example after a restore, which copies the presets to the router): a preset with the same category and name is now listed once, the one on the router first

## v3.10.12

- Rules can be switched off without removing them (GitHub issue #8): "Switch off" in the status column of a rule, or several at once with "Switch off selected". A switched-off rule stays in the list (greyed out, with its target, devices and note) but is not applied; "Switch on" brings it back exactly as it was. Works for ASNs, IP ranges and domains; command line `off <ID|ASN|domain|IP range>...` and `on ...`; backups keep switched-off rules as switched off (section [OFF]; older versions ignore it)
- Domain entries with another DNS server (GitHub issue #7): when the devices ask an AdGuard Home or Pi-hole on another device, the router never sees their lookups and the domain entries stayed at 0 learned. New card in Settings > DNS with two ways to fill them anyway:
  - AdGuard Home on another device: with the address and login of its web interface, its query log is read every minute and its answers for the domain entries go into the sets - the addresses the devices really got, for every subdomain. The login stays on the router (root only, not in backups); command line `aghext <http://IP:port> <user> [password] | off | status`
  - Regular lookups: every 5 to 60 minutes the router looks the domain entries up itself (also with "www.") and puts the answers into the sets; command line `domresolve off | 5 | 10 | 15 | 30 | 60`, state `domfeed status`

## v3.10.11

- dnsmasq could not start after a restart (reboot, or any dnsmasq restart) - no DNS and no DHCP, and the start script of AdGuard Home restarted everything again every minute. AdGuard Home held port 53, but its start script had left its lines out of the dnsmasq configuration (its hand-off marker was missing), so dnsmasq wanted port 53 as well and stopped with "Address already in use". The dnsmasq.postconf hook of ASN Manager now adds the same lines as that start script when AdGuard Home itself has port 53 and they are missing: "port=553", the router as DNS server for DHCP ("dhcp-option=lan,6,<router>") and "add-mac". Nothing is changed while AdGuard Home does not run

## v3.10.9

- E-mail on new versions: when GitHub was not reachable at the daily check (for example while dnsmasq and AdGuard Home restarted), the check counted as done for the day and the error stayed on the page until the next day. Now it is tried again every 30 minutes until it works, and the error says when it happened

## v3.10.8

- Fixed: "Suggestions by domain" stayed empty when dnsmasq had not written its lookup log (yet) - the query log of AdGuard Home was then not read either. With DNS per device most lookups go through AdGuard Home only, so it is now always read
- The lookup log lines of dnsmasq (suggestions by domain) were missing after safemode was ended by a reboot - the routing check now puts them back

## v3.10.7

Sums up the changes of 30 October (v3.10.3 to v3.10.7).

- **Fixed: AdGuard Home could stop after domain entries were added or removed** - DNS was down until it was started by hand
  - "unknown ipset": the installer of AdGuard Home copies the ipset= lines of dnsmasq into its own ipset file and can put an older copy back at any dnsmasq start. When ASN Manager had destroyed the set of a removed entry, AdGuard Home stopped at once on every start. Domain sets are now never destroyed, only emptied (gone after the next reboot), the ipset file of AdGuard Home is left alone, and a set it still names is created empty when dnsmasq starts, at boot, after every Apply and in the routing check
  - Too many dnsmasq restarts: one Apply restarted dnsmasq up to three times, while the start script of AdGuard Home needs about a minute after each restart - a second one inside that minute made it fail and start its own recovery. Now an Apply restarts dnsmasq at most once, at the end and in the background, and only when the start script of AdGuard Home is quiet
  - The self-test no longer switches to safemode while the start script of AdGuard Home stops and starts dnsmasq itself
- **Apply is two to three times faster**: started by the user the domain entries are built once instead of twice, the routing check and the restart of dnsmasq / AdGuard Home run in the background, the page data is written once, and the domain entries need far fewer calls. `ASNM_TIME=1 ASNmanager.sh apply` shows the time of each step
- WebUI: while dnsmasq and AdGuard Home restart after an Apply, the page says so and keeps its buttons locked; it checks every 5 seconds and frees them as soon as AdGuard Home answers again. The DNS check shows "restarting" meanwhile instead of "dnsmasq is not running" and checks again right after the restart
- WebUI, Traffic: the rows of the entries are grouped behind one row "Via rules", closed by default - like "No rule (normal way)"
- "Check device": the list of current connections fits a phone screen - the rule of a connection gets its own line, a group of domain entries shows its first domain and how many more

## v3.10.2

- **New: cache for the device clients** (DNS per device): a client of AdGuard Home with its own upstreams - every device on a VPN line - does not use the global cache of AdGuard Home, so these devices had no cache there at all. Each of them can now get its own cache: WebUI: Settings > DNS > "Cache of the device clients" (off, 1, 2, 4, 8 MB), command line: `dnsdevice cache off | <MB>`. 1 MB holds roughly 2,000 to 5,000 answers. Off by default; `dnsfollow status` shows the setting. AdGuard Home takes the setting over its API but builds the cache only when it starts - so it is restarted once when the size changes (DNS stops for a few seconds); the page asks before the change

## v3.10.1

- Fixed: "DNS follows the route" - dnsmasq reads only one `servers-file`, the last one. unbound_manager deletes every `servers-file` line, so with Unbound the one of ASN Manager was gone and the domain entries of VPN lines were looked up through the normal DNS (the entries on WAN went to Unbound and worked). Without Unbound the line of ASN Manager came after the one of the firmware (`/tmp/resolv.dnsmasq`) and dnsmasq lost the normal DNS servers. Now the last line of `/jffs/scripts/dnsmasq.postconf` takes all `servers-file` lines out and adds the one of ASN Manager at the end; it carries the lines of the file it replaces. The routing check keeps the line at the end and restarts dnsmasq once when it did not read the file
- `dnsfollow status` shows whether dnsmasq really reads the servers file (before: only whether ASN Manager wrote it)
- dnscrypt-proxy as the normal DNS (server=127.0.0.1#port) works with all DNS features: the normal DNS goes over WAN, devices on a VPN line ask the DNS of their line through the tunnel

## v3.10.0

- **New: device lines** - a whole device over one line, e.g. a PC over WAN2 or the TV over a VPN (asked for by [KingGLEB](https://github.com/KingGLEB), [#6](https://github.com/Outlooieu/ASNmanager/issues/6)). Your entries still come first: with an entry "google.de -> WAN1" the device reaches google.de over WAN1 and everything else over its device line. The device line takes precedence over the VPN Director rule of the device, and with DNS per device its lookups follow it. If the line fails, its failover chain or kill switch applies; without either, the device takes its normal way.
  - WebUI: Settings > Routing > "Device lines" - tick one or several devices and choose a line, remove with one click. Command line: `devline list | set <IP|network> <line> | del <IP|network> | none`
  - One rule per device at the end of the marking rules (after the entries), the most exact address first (a single device before a network that holds it). Kept in place by the routing check like the excluded devices; out in safe mode, part of the backup (`DEVLINES=`)
  - DNS per device follows an active device line (the AdGuard Home client of the device moves to the line); is the line down, the VPN Director rule counts again
  - When the line of a device changes, its open connections to the internet are closed - it opens them again on the new line at once. The ones to the router (SSH, this page) stay
  - `devices` marks a device line with `*`, `device <IP>`, `explain <name> <device IP>` and `check` show the line and the way it really takes
- Device lines, excluded devices and the kill switch are set at boot as the first step (before the WAN is up): a device on a VPN line no longer reaches the internet over WAN for a few seconds until the rules are built
- Fixed: when the ASN rules were built again (schedule, Apply, after an update) the routing rule and the table of each target were removed and added again - for a few seconds traffic with that mark took the normal way, past the kill switch and past a failover. They stay now and are only added when missing
- WebUI: every device list is grouped, so you see at once what a device is - "LAN / Wi-Fi devices", "Guest Wi-Fi / other network 192.168.2.x" (one group per network outside the LAN) and "WireGuard server peers" (and OpenVPN server clients). The lists of device lines and excluded devices show a small tag (LAN, guest, WG) at each device
- WebUI: excluded devices - tick several devices at once (a network can still be typed in); the device list of excluded devices and device lines opens full width right under the field and closes with a click next to it
- The texts of the new parts are translated in all 17 language packs
- **New: LAN guard** - the router always reaches its own networks (LAN, guest networks, VPN server) through the main table: one routing rule per network at prio 89, before the VPN Director and its kill switch. A VPN client that is down can no longer lock the router out of its LAN when the router itself is in the VPN Director. `languard on | off | status`, on by default
- **New: VPN watcher after WAN events** - with dual WAN in load balance the firmware stops the WireGuard clients when a WAN goes down or comes back, and does not start them again (seen on 388.12_2 and 388.13 alpha1, reported to RMerlin). After a WAN event (`/jffs/scripts/wan-event`) ASN Manager waits 45 s and starts the clients that are switched on but not running, then checks its routes. `vpnwatch on | off | status`, on by default
- Fixed: `explain` (and three other places that read `nslookup`) took a number out of the reverse name behind an address as a second address (`145.111.160.34` from `145.111.160.34.bc.googleusercontent.com`)
- The route of WAN2 (table 216) is set up at once when an entry or a device line needs it, not only with the next routing check

## v3.9.37

- Fixed: the traffic statistics of an entry for several devices (for example one ASN for 192.168.1.10 and 192.168.1.11) doubled with every rebuild of the counting rules - and they are rebuilt whenever the list of devices on the network changes. Such an entry has one counting rule per device but one key, and every rule got the whole old value. After about 60 rebuilds the numbers passed 2^64 and the Traffic page showed values like "5,200,936,960 TB". Now the old value goes to one rule only
- Impossible values (above 1e15 bytes or packets) are never added up, banked, saved or read from the kernel. The ones left by older versions are removed when the counting loop starts (one line in the system log), and the counting rules are built once at the start, so the kernel counters start clean as well
- The counting loop writes its error messages to `/tmp/asnmanager-stats/loop.err` (before: /dev/null). When it ends without being stopped (a shell error, a signal) it writes the time, the exit code and the step it was in to the system log and to `/tmp/asnmanager-stats/loop.end`; `stats diag` shows both. A dead loop is started again by the routing check (every 5 minutes), not only when the page is opened
- AdGuard Home: after every dnsmasq restart of ASN Manager (domain entries, suggestions by domain, DNS follows the route, safe mode) a watcher checks in the background that AdGuard Home comes back. Its installer restarts AdGuard Home after a dnsmasq restart, and when the two service requests collide that start can get lost. If AdGuard Home is not running and its start script has been silent for 90 seconds, ASN Manager removes what was left behind (monitor-start process, hand-off marker, start traps, lock), starts it once and writes it to the system log. Nothing is touched when AdGuard Home was not running before or is not installed
- Thanks to [AvalonOC](https://github.com/AvalonOC) for the detailed reports and the patient testing on an RT-BE88U ([#5](https://github.com/Outlooieu/ASNmanager/issues/5)) - the doubling of the counters and the silent end of the counting loop were found with them

## v3.9.34

- After every update the rules are built again once by themselves (in the background, from the cache) - before only for versions that needed it
- Thanks to [KingGLEB](https://github.com/KingGLEB) ([#4](https://github.com/Outlooieu/ASNmanager/issues/4)): after the WAN2 fix the old rules had to be removed and built again by hand

## v3.9.33

- WebUI: an entry for several devices (e.g. 192.168.1.10,192.168.1.11) was shown as "all devices" - the device list was dropped when the page data was written
- Reported by [AvalonOC](https://github.com/AvalonOC) ([#5](https://github.com/Outlooieu/ASNmanager/issues/5))

## v3.9.32

- **WAN2 (Dual-WAN) fixed** (reported and tested by [KingGLEB](https://github.com/KingGLEB), [#4](https://github.com/Outlooieu/ASNmanager/issues/4)): entries on WAN2 left over WAN1. Their routing table had no route (WAN2 now gets its own table 216 with the gateway of the second WAN), and in load balancing mode a rule of the firmware (fwmark 0x8000/0xf000 -> main) caught the WAN2 mark - it is 0x7200 now. The reverse path filter of the WAN2 interface is set to loose, so the answers are not dropped. The rules are built again once after the update
- The built-in presets of the category "TV & media libraries" are removed - this category is for own presets now (presets.txt)
- `explain` names failover, kill switch and a line that is down instead of "CHECK"; after a VPN restart the routes come back as soon as each tunnel is up (up to 2 minutes)

## v3.9.31

- **Connections on the wrong line are closed**: a connection to an address of an entry that runs over another line than the entry says (opened before the address was learned, e.g. with an answer from the DNS cache of AdGuard Home, or before a rule or failover change) is closed - the device opens it again on the right line. Done by the routing check every 5 minutes and by Apply / Reload all, logged with device and destination. Example: a Mediathek stream that kept running over the VPN instead of WAN
- Apply / Reload all also empties the DNS cache of AdGuard Home (with the saved login)
- After this update the rules are built again once by themselves (in the background, from the cache)

## v3.9.30

- **Excluded devices** (Settings > Routing): devices or networks ASN Manager leaves alone, e.g. the guest network - none of its entries applies to them, they take their normal way. Command `exclude list | set <IP|net>,... | none`, part of the backup
- Settings in four parts (Routing, DNS, General, Backup & presets); Diagnostics tidier (one input row, explanations fold out)
- Theme **Default** in the colours of the router pages replaces "Dark"; Light and Blue stay
- Device names: user names of the WireGuard server clients (device check, device list, AdGuard Home)
- Device list / check: connections per destination; connections over WAN to the network in front of the router (e.g. Fritz!Box) shown apart as "WAN1-lan"
- Minor improvements: optional kill switch per VPN line (`failover killswitch on|off`), the route of a restarted VPN client is back within seconds, the routing check repairs missing rules by itself, `safemode status` shows what the self-test waits for

## v3.9.29

- **Safemode with self-test**: after a reboot, an Apply or a change of the DNS / failover settings ASN Manager watches the router for 2 minutes, counted from when it is fully up (WAN connected, time set, dnsmasq / AdGuard Home running, rules built). If the router itself reaches the internet over WAN but DNS gives no answers, dnsmasq is gone or the LAN is routed wrongly, all rules of ASN Manager are taken out (lists and settings stay). If it is still broken without them, the cause is elsewhere and the rules are put back. An outage of the internet line never counts; at most one rollback per boot
- After a reboot ASN Manager starts normally once more and tests itself again; red banner on the page with "Turn rules on again", e-mail if e-mail notices are on, command `safemode status | on | off | test`
- Device check / device list: a device that gets its own DNS by DHCP - from its DHCP reservation (LAN > DHCP server) or its guest network (YazFi, Guest Network Pro), e.g. 8.8.8.8 - is shown with that DNS ("directly, not via the router", with YazFi Force DNS) and the real resolver behind it - before it wrongly showed the DNS of the router

## v3.9.28

- **Faster restore**: all settings are restored in one go with a single DNS sync at the end (before: one sync per setting - with "DNS per device" and no AdGuard Home login that meant one AdGuard Home restart for each, several minutes in all); the page data is written after the last step only. A restore after a reinstall took about 7 minutes, now about 1.5
- Restore and other multi-step jobs show a progress bar ("Step 3 of 6: Domains & IPs · 42 s") and the time it took at the end

## v3.9.27

- **Backup holds more**: the DNS of the VPN provider per line, the switch "VPN Director follows the failover" and the own presets (also those on a USB device) - restored over SSH and in the WebUI
- Routing check: a domain entry without learned addresses (e.g. after a reinstall) shows its line ("✓ wgc3", the way is checked with a test address) instead of a warning; the list of warnings and errors is shown below the apply buttons, 5 at first and the rest on demand
- Failover: the switch "VPN Director follows the failover" sits below the chains in a box of its own (the chains work without it); "address(es) learned"

## v3.9.26

- DNS card tidier: the AdGuard Home login is a short line under the device switch (the form opens on demand); a VPN line with its provider DNS shows a short "Edit" link; the device switch is renamed "Each device's DNS over its line" and explains what it adds (the traffic already follows the VPN Director - the switch sends the DNS of each device over its line through AdGuard Home and its filters, unlike a DNS set in the VPN client of the router)

## v3.9.25

- **Fix: the WebUI no longer wipes the settings of other add-ons** (issue #3, thanks KingGLEB): the firmware rewrites `/jffs/addons/custom_settings.txt` from what a page submits, and ASN Manager only sent its own command - every click removed the settings other add-ons keep there. The page now sends them back with every command (read with `get_custom_settings()`, refreshed from the router after each job). Settings of other add-ons that were lost need to be set again once
- Uninstall also takes the lines of its domain sets out of the ipset file of AdGuard Home (it could refuse to start afterwards)

## v3.9.24

- **Failover with DNS and VPN Director**: the DNS of a failed line follows its fallback (it never goes over WAN); new switch "VPN Director follows the failover" also moves the devices of the VPN Director and the router itself (e.g. Unbound) to the fallback - LAN, guest networks and the WAN network stay local. Old connections are closed on the switch and on the way back, so devices reconnect through the right line; switching a client off or on in the WebUI is noticed at once
- **AdGuard Home login** (optional): "DNS per device" changes its clients through AdGuard Home itself - no restart. **The same provider DNS on several VPN lines** (stand-in address per line, each line asks its own server)
- **Devices & DNS** (Diagnostics, `devices`): line, open connections per line and the real DNS resolver of every active device; the routing check now lists its warnings and errors with the reason
- Fixes: one dnsmasq restart per change instead of two (faster boot, shorter DNS gap); domain routing runs one at a time (after a WAN reconnect two runs took learned addresses away); addresses of removed domain entries no longer come back from the saved copy; the failover table of the WebUI appears at once

## v3.9.23

- **E-mail on new versions** (Settings → "E-mail on new versions", off by default; suggested by AvalonOC): a notice with the installed version, the new version, the changes since your version (from the changelog) and the link to the full changelog - nothing is installed, updates stay manual. Uses the e-mail settings of amtm (`/jffs/addons/amtm/mail`). Checked once a day from 9:00 with the routing check; at most one e-mail per new version and per day or week, so several releases on one day come as one e-mail. "Send test e-mail" in the WebUI; command line `mail off|daily|weekly|test|check|status`; part of backups (`MAIL_NOTIFY`)

## v3.9.22

- Update check every time the WebUI page is opened (before: when the last check was older than 6 hours); not again within a minute (quick reload). The check only fetches the first 4 KB of the script on GitHub

## v3.9.21

- **DNS per device: domain entries for single devices get their own DNS** - a domain entry only for some devices (e.g. `*.dnsleaktest.com` -> WGC4 for 192.168.1.50) is looked up through its target for exactly those devices: their AdGuard Home client gets `[/domain/]<DNS of the target>`, routed through the target like the other lookups of "DNS fitting the line" (a VPN that is down blocks them). IP address and DNS then fit for these devices, all others are unchanged. Devices that are not in the VPN Director get a client of their own for it. Only for domains whose sets AdGuard Home fills itself (ipset copy of the Merlin installer) - otherwise dnsmasq keeps them, so the entry still learns its addresses
- DNS per device leaves AdGuard Home alone while its start script is busy or stuck (an action holds its lock, more than one monitor runs, or the DNS hand-off marker is left while AdGuard Home does not run): nothing is changed, the status and the system log name the commands to clean up, the next sync tries again. A stop that does not finish no longer leads to a write and a second start
- Turning "DNS per device" off also removes clients "ASNM ..." that were left in AdGuard Home after an earlier error
- DNS per device: VPN Director rules written as `a.b.c.d/32` count as one device (they got no name and could have led to two AdGuard Home clients with the same address); the router's own rule (e.g. for Unbound) gets no client; device names also come from YazDHCP (`.hostnames`)
- Only one DNS sync at a time: the VPN Director hook, the 5-minute check and a manual `dnsfollow sync` no longer restart AdGuard Home twice
- `explain`: the device of a domain entry is shown once ("only for 192.168.1.50")

## v3.9.20

- **DNS follows the route** (Settings, `dnsfollow on|off|sync|status`): names routed to another target than the normal DNS are looked up through that target too - domain entries for all devices and the names learned for ASN entries (lookup log; names seen in two targets are left out, at most 2000). dnsmasq gets `server=/name/<DNS of the target>` in a servers file (re-read with SIGHUP), an `ip rule iif lo to <DNS> lookup <table>` (prio 10500) sends the router's lookup there; a VPN that is down blocks them (prio 10501, no leak over WAN). DNS servers: WAN = the DNS of the WAN settings; a VPN line = the DNS of the VPN provider entered in ASN Manager (`dnsfollow server WGC3 10.2.0.1`, kept in `/jffs/addons/asnmanager/dns_follow.conf`), else a free public one through the tunnel - not the DNS in the VPN client of the router, which would send the lookups of the devices past AdGuard Home and its filters. Works with and without Unbound; off removes everything
- **DNS per device (AdGuard Home)** (Settings, `dnsdevice on|off`): every device also gets the DNS of the target the VPN Director sends it to; devices not in the VPN Director use WAN. AdGuard Home gets one persistent client per device, named like the device ("Phone (ASNM WGC1)" - name from the router client list, static DHCP, DHCP host name or the VPN Director description), so the query log and statistics keep showing the device names; devices not in the VPN Director share "Other devices (ASNM WAN1)". A device that already has its own client in AdGuard Home is left as it is (local names and the domains of ASN Manager still go to dnsmasq, the rest to the DNS server of the target, routed like above); devices of the normal DNS target keep the global upstreams. Other clients in AdGuard Home are kept; a backup of its configuration is made and put back when AdGuard Home does not start again
- **Encrypted DNS for WAN** (Settings, `dnstls on|off`): the lookups that go over WAN are sent as DNS over TLS (port 853) - with Unbound for the names (`unbound-control forward_add +t`, put back after an Unbound restart; forward-zones of the user are left alone), AdGuard Home gets `tls://<name>` for the devices on WAN. Known TLS names for Quad9, Cloudflare, Google, AdGuard DNS, DNS.SB and Control D
- Encrypted DNS without Unbound: the DNS over TLS of the firmware (WAN > DNS Privacy Protocol) is recognised - the status says whether the normal DNS is encrypted (VPN tunnel, firmware DoT, Unbound itself, or not at all with a hint), and its servers are never used as DNS of a VPN target
- DNS card redesigned ("DNS fitting the line"): three switches with a short explanation each, a table "How it runs now" per line (DNS server with provider name and where it comes from, protection, what it is used for) and "How does it work?". VPN lines take the DNS of the VPN provider entered there (`dnsfollow server WGC3 10.2.0.1`) - in the VPN client of the router it would send the lookups past AdGuard Home and its filters
- dnscrypt-proxy behind dnsmasq is recognised (normal DNS "encrypted by dnscrypt-proxy", the way it takes = the way of the router's own traffic; a hint when the firmware DoT is on as well)
- Suggestions by domain also read the query log of AdGuard Home (querylog.json, A answers decoded): devices whose lookups AdGuard Home answers without dnsmasq (DNS per device, other upstreams) get their names again
- **Languages**: the WebUI follows the router language - besides English and German now French, Italian, Spanish, Dutch, Polish, Portuguese (Brazil), Czech, Danish, Finnish, Hungarian, Norwegian, Romanian, Russian, Slovenian, Swedish, Turkish and Ukrainian as language packs (`lang/<code>.js`, only the pack of the router language is downloaded; dates and numbers in the local format; missing texts stay English)
- AdGuard Home with the ipset copy of the Merlin installer: lines of domain sets ASN Manager removed are taken out of its ipset file (AdGuard Home refused to start with "unknown ipset" after a domain entry was removed)
- Fix: a domain entry that is removed or moved to another target no longer leaves its learned addresses in the set of its old target (the traffic kept going there for up to 7 days, e.g. after moving a domain from WGC3 to WGC1); addresses another entry of that target also uses stay

## v3.9.19

- Settings → Backup & restore → **Edit own presets**: list of your own presets with Edit / Delete and "+ New preset" (name, category, ASNs and domains one per line, whole cloud / CDN network). Changes are written to the file the preset comes from - `/jffs/addons/asnmanager/presets.txt` or `ASNmanager/presets.txt` on a USB device; new presets go to the USB device when there is one. Pasted URLs and `AS` prefixes are cleaned up

## v3.9.18

- WebUI on phones: Chrome for Android no longer shows some texts (status message, hints) in a huge font ("font boosting")

## v3.9.17

- Update: the script and the WebUI page are fetched from GitHub without its CDN cache, so an update right after a release no longer installs the previous page

## v3.9.16

- WebUI: "Own presets" moved from its own large card into **Backup & restore** (Settings), with shorter texts; the line format is shown as a tooltip on "Add presets"

## v3.9.15

- Settings → Backup & restore → **Own presets**: "Download own presets" saves all own presets (from /jffs and from a USB device) as one `asnmanager-presets.txt` to share; "Add presets file" takes such a file from someone else - lines with the same category and name replace earlier ones, a checkbox replaces the whole list instead. Added presets are kept in `/jffs/addons/asnmanager/presets.txt`; a presets.txt on a USB device is never changed

## v3.9.14

- Traffic table: the row "Not assigned to an ASN" is called "No rule (normal way)" now - it holds the traffic that matches no ASN, IP or domain entry (it goes the normal way: VPN Director / main route), not only "no ASN"
- A removed IP / domain entry keeps its name in the traffic table ("*.akamaized.net C9 - removed from list" instead of only "C9"): the label is remembered when the entry is removed (`/jffs/addons/asnmanager/removed_entries.txt`)

## v3.9.13

- Smart home & IoT: 17 more presets (30 in total) - VeSync / Levoit, Midea / MSmartHome, TP-Link Tapo / Kasa, Aqara, Govee, Meross, Ecovacs, Dreame, Somfy, Nuki, Withings, Arlo, Blink, Wyze, EZVIZ, Bosch Smart Home, Homematic IP. Every domain answered on a router, except `vesync.eu` and `msmartlife.net` (only their subdomains answer - both are used by devices in the test household) and `immedia-semi.com` (Blink, known to answer only under subdomains, not yet checked)

## v3.9.12

- Own presets (presets.txt) are easy to tell apart: in the WebUI they carry a ★ and "(own)" in the list, the category shows how many own presets it holds ("Streaming (27, ★ 1)"), and the preview says "Your own preset"; in the SSH menu they are marked with *

## v3.9.11

- Service presets are sorted alphabetically within each category - in the WebUI, the SSH menu and `presets`; own presets from `presets.txt` are sorted into their category instead of being listed at the end. The preset numbers for `preset <n>` follow this order

## v3.9.10

- Suggestions by domain: traffic of servers that also answered lookups for other domains (CDNs such as Akamai or Cloudflare) is marked under the domain - "⚠ 1.2 GB via shared servers - also: primevideo.com". The traffic is still counted under the latest lookup, but now it is visible that it may belong to another service

## v3.9.9

- Preset "ZDF Mediathek": the live streams (measured) come from `zdf-hls-15` ... `zdf-hls-19.akamaized.net` (one per channel) and KiKA live from `kika-live.ard-mcdn.de`. Added

## v3.9.8

- Preset "arte": measured while watching - videos come from `arte-cmafhls.akamaized.net` (subtitles `arte-cmafhlssub.akamaized.net`, playlists `manifest-arte.akamaized.net`), the live stream from `artesimulcast.akamaized.net`. Added

## v3.9.7

- Preset "ZDF Mediathek": measured while watching - the ZDF videos come from `zdfvod.akamaized.net`, `zdfvod-pckgr.akamaized.net` and `zdfvod-rwrtr.akamaized.net` (about 85 % of the traffic in the test). Added

## v3.9.6

- Preset "ARD Mediathek": measured on a phone while watching videos and live streams - the ARD now streams through its own multi-CDN domain `ard-mcdn.de` (e.g. `br-vod.ard-mcdn.de`, `tagesschau-live.ard-mcdn.de`, `rbb-live.ard-mcdn.de`, `mdr-live.ard-mcdn.de`) and for the BR through `brvod-pckgr.akamaized.net` / `brvod-rwrtr.akamaized.net`. These are added; without them a large part of the video went past the preset

## v3.9.5

- Two new preset categories:
  - **Smart home & IoT**: Amazon Alexa / Echo, Google Nest, Ring, Philips Hue, tado, Sonos, Shelly, Netatmo, Tuya / Smart Life, eufy, Roborock, SwitchBot, Home Assistant Cloud - such devices often have trouble through a VPN (slow voice commands, failed logins, clouds that block VPN addresses), the usual way is to route them via WAN
  - **Updates & downloads**: Windows Update, Apple software updates, Android / Google Play downloads, Steam, PlayStation, Xbox and Epic game downloads, Debian / Ubuntu - large downloads that need no privacy, via WAN they do not load the tunnel

## v3.9.4

- Service presets checked on a router: every main domain answers, the CDN domains were confirmed through typical subdomains (or public domain databases). Removed what could not be confirmed: `indazn.com` and `dazn-api.com` (DAZN) and `spotifycdn.net` (Spotify)

## v3.9.3

- Service presets: 20 ASNs removed that announce no prefixes at the moment (they would show up as "failed" with 0 subnets): Twitch 46489 / 397153, Blizzard 32163, Ubisoft 8361 / 22634 / 28759, NVIDIA 60977, Meta 149642, OpenAI 401864, Apple 2709 / 1042, Amazon 38895, Google 22859 / 26910 / 36039, Microsoft 8071-8074 / 6584. Twitch, Ubisoft and OpenAI work through their domains

## v3.9.2

- Own presets: a file `presets.txt` in `/jffs/addons/asnmanager/` or in the `ASNmanager` folder of a USB device adds presets of your own (one per line: `category|Name|ASNs and domains|` or `...|wide`). They appear after the built-in ones, in the menu, on the command line and in the WebUI; nothing of it leaves the router
- Country-specific presets (national news sites, banks, public services, regional shops) are no longer built in - they belong in an own presets file. The built-in list has 110 presets in 9 categories

## v3.9.1

- 76 more service presets (135 in total), three new categories:
  - Streaming: Max / HBO Max, Apple TV+ / Apple Music, SoundCloud, Deezer, TIDAL, Audible, Pluto TV, Plex, Vimeo, Dailymotion, ProSieben / Sat.1 / Kabel Eins, Kick
  - TV & media libraries: funk, ServusTV
  - **News** (new): Spiegel, Zeit, FAZ, Süddeutsche, Welt, Bild, n-tv, t-online, heise / golem, BBC, CNN, New York Times
  - Gaming: Rockstar, Activision / Call of Duty, Minecraft, Roblox, GOG, Bethesda, FACEIT, HoYoverse, Wargaming
  - Social: LinkedIn, Pinterest, Bluesky, Tumblr, Threema; Threads added to Meta
  - Tools & work: Microsoft 365 / Outlook, Slack, Notion, Dropbox, Webex, Gemini, Perplexity, DeepL, Canva, Figma, AnyDesk, TeamViewer, Proton
  - Shopping: Zalando, Otto, AliExpress, Temu, Shein, Etsy, IKEA, Lidl, Booking.com, Klarna
  - **Banks (DE)** (new): Sparkasse, ING, DKB, comdirect, Commerzbank, Deutsche Bank, Postbank, Consorsbank, N26, Trade Republic - banks often block VPN addresses, route them via WAN
  - **Services (DE)** (new): ELSTER, Deutsche Bahn, DHL / Deutsche Post, Telekom
  - Tests: browserleaks.com, ipleak.net, dnsleaktest.com

## v3.9.0

- Service presets with **domains** and **categories**: 59 presets in 8 categories - Streaming (Netflix, YouTube, Disney+, Prime Video, Spotify, Twitch, DAZN, Paramount+, Crunchyroll, WOW / Sky, Joyn, RTL+, Zattoo, waipu.tv), TV & media libraries (ARD with the regional broadcasters, ZDF & 3sat, arte, Deutsche Welle, HbbTV, ORF, SRF), Gaming (Steam, Epic / Fortnite, PlayStation, Xbox Live, Nintendo, Riot, Blizzard, EA, Ubisoft, GeForce NOW, Discord), Social & messaging, Tools & work (Zoom, Teams, ChatGPT, Claude, GitHub, Apple), Shopping & payment, Cloud & CDN (whole networks, marked ⚠) and Tests (speed tests, IP check)
- A preset now holds ASNs and / or domains; the domains become domain entries (covering every subdomain). Services without a network of their own (Disney+, Spotify, Prime Video ...) work through their domains
- WebUI: choose the category first, then the service; below, every ASN and domain of the preset is shown, those already on the list are highlighted ("2 of 5 already on the list")
- SSH menu: the presets are listed by category with the number of ASNs and domains; adding and removing a preset handles the domains as well
- The preset numbers for `preset <n>` changed - see `ASNmanager.sh presets`

## v3.8.7

- Fixed: the main source of the ASN subnets did not answer any more (404) - the ipverse repository was renamed in January 2026 (`asn-ip` -> `as-ip-blocks`) and the files are called `ipv4-aggregated.txt` now. Since then every ASN was loaded from the slower fallbacks (RIPEstat, HackerTarget). The new address is used now
- Removed the fallback api.bgpview.io - the service does not exist any more

## v3.8.6

- Service presets corrected: every ASN was checked against its holder in RIPEstat. Wrong ones are gone (e.g. Microsoft in "Google Services", Vultr in "Telegram", Alibaba in "Spotify", foreign networks in PlayStation, Nintendo, Zoom, OpenAI, NVIDIA, EA, Ubisoft, Epic, GitHub, Microsoft) and the right ones added (Sony Interactive 33353, Nintendo 11278, Zoom 30103, OpenAI 401864, NVIDIA 11414 / 20347 / 60977, Ubisoft 8361 / 22634 / 28759, Apple 6185 / 2709 / 1042, more Google, Microsoft, Amazon, Meta, Twitch, Riot, Blizzard and DigitalOcean networks)
- "Disney+ / Hulu" and "Spotify" removed: they have no network of their own (they stream through CDNs / cloud) - use domain entries. Epic Games and EA are marked "own network only" (their game servers run in the cloud)
- Presets that route a large share of the internet (AWS, Google, Microsoft, Cloudflare, Akamai, Fastly, Hetzner / OVH, DigitalOcean / Linode, Oracle Cloud) are marked with ⚠ (SSH menu: "(!)") and ask before they are added
- Note: the preset numbers on the command line (`preset <n>`) changed with this list - see `ASNmanager.sh presets`

## v3.8.5

- The status data is loaded automatically when the page opens: if the data file of the router is older than 2 minutes, the page asks the router to write it again right away (interfaces online, subnets, devices, last apply ...) - no need to click "Reload data" first (suggested by AvalonOC)

## v3.8.4

- The status line under the buttons no longer shows the last output line of a diagnostic tool (e.g. "[INFO] suggestions by domain: on ..." after "Check DNS chain"). For the tools of the Diagnostics tab and the look-up it now says "<tool>: done - see the result below" or "... failed"; the full output is in the output box as before

## v3.8.3

- The routing check line ("68 OK · 0 warnings · 0 errors", "Check now") moved to Diagnostics as well. The status card shows it only when there are warnings or errors

## v3.8.2

- Status card: only problems. The lines "Auto-refresh of subnets" and "DNS / DHCP" moved to the Diagnostics tab (top of the card); in the status card a line appears only when the cron job of the auto-refresh is missing, and a DNS problem shows as before as a banner above the status card. The routing check line stays

## v3.8.1

- Diagnostic bundle anonymised further: the domains of your entries become `domain-01.de`, `domain-02.com` ... (the same placeholder everywhere in the file, the ending is kept), notes and the descriptions of the VPN Director rules are left out, and the tunnel addresses of the VPN clients are masked as well. A checkbox "Domains in clear text" (`ASNmanager.sh diag full`) keeps the domains for the case that a domain rule is the problem. The page says what is masked and what stays readable (local addresses, ASN numbers, router model)

## v3.8.0

- Fixed: "Download" of the diagnostic bundle failed ("request cannot be completed") - the router's web server does not deliver .txt files from the add-on folder. The page now fetches the bundle like its other data files and hands it to the browser as a download (works on phones as well)
- Version 3.8.0: the suggestions by domain, hidden suggestions, the new diagnostics (explain, device, DNS chain, bundle) and the AdGuard Home checks of the 3.7 releases together

## v3.7.9

- Suggestions by domain: the line "... of traffic went to n addresses without a known name" can be opened - it lists the 15 busiest of these addresses with their network (ASN) and the device that used them most, with a hint: a device with a lot of traffic there probably asks its own DNS server (TV sticks with 8.8.8.8, "Private DNS" on Android, "secure DNS" in browsers). The text now also says that this counts since the collection started, so traffic from before the suggestions by domain were turned on is included

## v3.7.8

- A domain entry learns at once: a device that looked the name up before the entry existed keeps the answer in its cache, so dnsmasq saw no new lookup and the entry stayed at "nothing learned" (and the routing check warned) until the cache ran out. When the suggestions by domain are on, the addresses already looked up under the domain (last 2 days) now go into its sets when the rules are applied - e.g. right after "Add" in the domain suggestions

## v3.7.7

- DNS check: the Merlin AdGuard Home installer copies the domain lines of dnsmasq into its own `ipset_file`, so AdGuard Home fills the sets of the domain entries itself - also when it asks Unbound directly. In that case there is no warning any more (the status line says "AdGuard Home fills the domain sets itself"); "Check DNS chain" notes that the suggestions by domain then miss names, and that every change of a domain entry restarts AdGuard Home (DNS pauses for up to a minute)

## v3.7.6

- The DNS check no longer reports "dnsmasq is not running" when it happens to look while dnsmasq is being restarted (by "Apply rules", another add-on or the router): a problem is checked once more 8 seconds later and only reported if it is still there

## v3.7.5

- Fixed: the traffic numbers were saved on the USB device only one hour after the counting loop started - an update, a repair or turning the statistics on starts the loop again, so on a day with several updates nothing was saved ("last change: never"). The first save now happens 5 minutes after the start, then every hour as before
- A save with nothing counted at that moment no longer deletes the saved file on the USB device - only "Disable & reset" does

## v3.7.4

- New in Diagnostics: **Explain** a domain or IP - what DNS answers (asked like a device), which domain entry covers the name, and for every address: its network (ASN), every ASN Manager rule that contains it in the order the router checks them, which one wins (for any device or the device chosen below), and the interface the traffic leaves through (with a warning if that is not the target). Command line: `ASNmanager.sh explain <domain|IP> [device IP]`
- New: **Check device** - the rules for all devices, the rules only for this device, its VPN Director rules, its normal way, and its current connections (top 15 by traffic) with name, traffic, winning rule and interface. `ASNmanager.sh device <IP>`
- New: **Check DNS chain** - port 53 -> dnsmasq -> its servers (is something listening?), AdGuard Home upstream check, cache, number of domain lines, and a learning test: one lookup of a domain entry like a device, then the check whether the answer landed in its set. `ASNmanager.sh dnschain`
- New: **Diagnostic bundle** - one text file with version, entries, settings, DNS chain, routing check, ip rules, routing tables, marking rules, set sizes, VPN Director, statistics state and the last ASN Manager messages of the system log. Public IP addresses, VPN servers, MAC addresses, global IPv6 addresses and keys are masked. Download it in the WebUI, "Report on GitHub" opens a new issue with a short template to attach it to. `ASNmanager.sh diag` (writes /tmp/asnmanager-diag.txt)

## v3.7.3

- "Enter ASNs": the help under the field lists every accepted form with an example - ASN (`AS13335` or `13335`), single IP (`1.2.3.4`), range (`181.209.202.0/24`, /8 to /32) and domain (`googlevideo.com` - covers every subdomain, no `*.` needed); several separated by commas or spaces

## v3.7.2

- The DNS check now notices when AdGuard Home sends the lookups straight to another server (e.g. Unbound on 127.0.0.1:53535) instead of to dnsmasq, or shares them between both ("load balancing"). DNS works then, but dnsmasq sees only some lookups: domain entries learn only some addresses and the suggestions by domain stay empty. The status line shows a warning with the fix (upstream in AdGuard Home: 127.0.0.1:<dnsmasq port> - dnsmasq passes the lookups on to its own server); also in `ASNmanager.sh dns` and once in the system log

## v3.7.1

- New: suggestions can be hidden. Every row has a button with a crossed-out eye next to "Add"; a hidden ASN or domain no longer shows up and is not counted. "Show hidden (n)" above the list shows them again (greyed out) with a button to bring a suggestion back. The choice is kept on the router (`/jffs/addons/asnmanager/sg_hidden.txt`), so it is the same in every browser. Command line: `ASNmanager.sh suggest hide|unhide <ASN|domain>...`, `suggest hidden`
- The target and device fields of the suggestions are a little narrower, so the row fits with the new button

## v3.7.0

- New: suggestions **by domain**. A switch above the suggestions changes between "by ASN" and "by domain". The domain view groups the traffic without a rule by the domain the devices looked up (e.g. `zdf.de`, with the names below it such as `nrodl.zdf.de`), with traffic, devices, target, device choice, note and a one-click "Add" (puts the main domain on the list - it covers every subdomain). Domains and ASNs already on the list are hidden
- How it works: when turned on (off by default; in the domain view or `ASNmanager.sh suggest domains on|off`), dnsmasq writes the lookups it answers into a file in RAM; the counting loop reads it once a minute, keeps "address -> name" for 2 days and empties the file. No flash writes, no look-ups on the internet, very little CPU. Other dnsmasq messages (DHCP ...) are passed on to the system log. If another add-on already has dnsmasq write a lookup log (e.g. Diversion), that file is read instead and dnsmasq is left unchanged
- The setting is part of the backup (SG_DOMAINS); uninstalling removes the dnsmasq lines again
- The note "on the list for ..." in the suggestions is a bit narrower, so the table fits better

## v3.6.8

- Fixed: after a VPN client was stopped and started again (e.g. WGC1 switched off and on), its ASNs went out via WAN until "Apply rules" was clicked. Stopping the client removes the route from ASN Manager's table for that target (211 for WGC1 ...) and nothing put it back. The routing check (every 5 minutes, and "Check now") and the failover round now add the route again as soon as the interface is up, and note it in the system log

## v3.6.7

- Fixed: "Show ASN list" in the red routing banner did nothing when the ASN list was already open. It now opens the group of the affected entry, scrolls to it and highlights the row
- The routing banner names the affected entries (e.g. "AS15169 (Google LLC)"), up to three
- A collapsed group shows a red "n routing error(s)" badge in its header, so a failing entry is no longer hidden behind a green "online" group

## v3.6.6

- WebUI header back to the earlier layout: title and description next to the logo, language and theme switches in the same row (the layout of 3.6.3 put them on a line of their own and cut them off on narrow screens); the switches are a bit narrower so the German labels fit as well
- The link back to the router is called "Network Map" / "Netzwerkübersicht" (the page it opens) instead of "Router"

## v3.6.5

- Fixed: since the ASN names were added, long names (e.g. "Deutsche Welle Anstalt des Oeffentlichen Rechts") made the first column of "Traffic per ASN / target" so wide that the numbers were pushed out of view on a phone. The name now sits on a second line under the ASN number and is cut with "..." when it is too long (the full name shows on hover)
- ASN names are cleaned up further: a leading RIPE handle is dropped ("DPAG-AS DHL AG" -> "DHL AG", "AS12638 Telefonica ..." -> "Telefonica ...", "netcup-AS netcup GmbH" -> "netcup GmbH")

## v3.6.4

- DNS / DHCP check: dnsmasq is found on any port, not only 53 and 553 (e.g. Pi-hole in front with dnsmasq on 5353 showed "dnsmasq is not running"). The real port is shown ("dnsmasq OK (port 5353, behind Pi-hole)")
- If another DNS server replaces dnsmasq completely and DHCP still answers (e.g. Pi-hole with its own DHCP), the check shows a yellow notice instead of an error: the devices are fine, only the domain entries learn nothing unless that server fills the ipset sets
- Program names are shown as people know them: AdGuard Home, Pi-hole, Unbound ... With Diversion nothing changes - it works inside dnsmasq ("dnsmasq OK")

## v3.6.3

Review of the whole tool:
- SSH menu [7] "Build & apply routing rules" works like the WebUI now: [1] apply from the saved subnets (fast, also when the list has only IP / domain entries - before it refused with "ASN list is empty"), [2] reload all subnets
- SSH menu [6] -> [3] "Clear ALL" asks you to type DELETE and also removes the notes (before it cleared everything at once without asking)
- `list` (command line) shows the ASN names and the notes; `custom list` shows the notes
- WebUI: the header no longer squeezes title and description into a narrow column; the ASN name sits under the ASN number (it was cut at hyphens), the device name under its IP; the note field in "Edit" has a label
- WebUI: the "Subnets" tile counts the subnets of the ASNs only (it disagreed with the list summary because IP ranges were added); dates follow the language of the page
- WebUI: "Remove all" is shown in red as intended; the suggestions table fits again (narrower dropdowns, no wrapped traffic numbers); the schedule hint no longer runs out of its card; the backup text names IP / domain entries and notes; "Via ASN rules" is now "Via rules" (it includes IP / domain entries)
- Unused code removed; README updated (menu, features, IP / domain entries, AdGuard Home, command line)

## v3.6.2

- Suggestions: every row has a note field; the note is saved with the ASN when you click "Add" (Enter in the field adds too). The target dropdown is narrower so the row still fits

## v3.6.1

- WebUI: the sentence form of "Enter ASNs" is laid out as a tidy grid - the words "Route / via / Note" in one column, the fields aligned next to them, target and devices side by side; each hint sits right under its field. On a phone the words become labels above the fields

## v3.6.0

- WebUI: new layout of "Enter ASNs" - it reads like a sentence: "Route [entries] via [target] for [devices]", with the note and the Add button in one line below. Enter in the entries or note field adds right away. Known devices are picked from the list; typing IP addresses is behind the link "type IP addresses" below the sentence. On narrow screens the parts wrap

## v3.5.3

- ASN list: a note is shown as "Note: ..." so it can not be mistaken for a name

## v3.5.2

- "Add ASNs, IPs or domains" has a field for a note: it is saved with the entries right away (with several entries in one go, under each of them). Command line: `add WGC3 '*.zdf.de' --src 192.168.5.41 --note "ZDF Mediathek"`

## v3.5.1

- Fixed: ASN names that were looked up in the background only showed up after "Reload data". The page data is now written again as soon as new names arrive (up to 12 per routing check). `names` also refreshes the page data and lists every ASN with its name, or says that none was found

## v3.5.0

- **Names of the ASNs**: the list shows who an ASN belongs to ("AS14061 DigitalOcean, LLC", hover for the full RIPE name), the traffic statistics too. The names are looked up once per ASN (RIPEstat, at most 8 per routing check; a new ASN right after adding it; known names from the suggestions and from "Find by domain / IP" are taken over) and kept in `/jffs/addons/asnmanager/asn_names.txt`. Command line: `names` looks up all missing names now
- **Notes per entry**: "Edit" has a field for a short note (up to 60 characters, e.g. "ZDF Mediathek"); it is shown under the entry. ASNs keep their note by number, IP / domain entries by their value, so notes survive a restore; they are part of backups (`[NOTES]`) and go when the entry is removed. Command line: `note <ASN|C1> [text]`
- **DNS / DHCP check**: the overview shows whether dnsmasq runs, who answers DNS on port 53 (e.g. "dnsmasq OK (port 553, behind AdGuardHome)") and whether DHCP answers. Checked every 5 minutes with the routing check and on every refresh; if dnsmasq is down, nothing answers on port 53 or DHCP is silent, a red notice with the fix appears at the top and the change is written to the syslog. Command line: `dns`
- "Remove all" asks you to type DELETE / LÖSCHEN and says how many ASNs, IP ranges and domains would go; the button moved to the right and is less prominent

## v3.4.1

- WebUI: the "ASNs" status tile also shows the other entries below the number of ASNs ("+ 1 IP · 4 Domains")

## v3.4.0

- **Fixed: traffic could leave through the wrong target.** The marks of the targets overlapped: the routing rule of WGC1 (`0x6100/0x6100`) also matched the mark of WGC3 (`0x6300`), WGC2 matched it as well, WAN1 matched WAN2 (`0x8500`), OVPN1/OVPN2 matched OVPN3 and others. Whenever such a pair was in use, traffic meant for one target could go through another. Every target now has one exact value in the mark field `0xff00`; marks are set and the routing rules match with this mask (checked with test packets: the old WGC1 form matched every WGC3 packet, the new one none)
- **Fixed: custom entries now really win over ASNs.** An address in a domain or IP entry and in an ASN of another target got both marks, and the target with the lower routing priority won - WAN1 always. Now a marking rule only marks a packet that has no target yet, so the first matching rule wins; custom entries are above the ASN rules. Example: ZDF on WGC3 for one device while Akamai (AS20940) stays on WAN1 for everyone else
- IP / CIDR entries mark through their own set `ASNC_<id>` (no longer the combined set of their target), so a range wins over an ASN that contains it; removing or changing a range no longer needs a rebuild
- Overlapping ASNs of two targets keep the old precedence (WAN2, WAN1, OVPN1-5, WGC1-5): the rules are built in that order
- The routing rules of the old form are removed by the first rebuild after the update ("Apply rules" rebuilds once, even when nothing else changed); failover rules (including "Block") use the new form as well

## v3.3.1

- Suggestions: "+N more" in the "Used by" column can be clicked - it shows every device with the traffic it caused to this ASN, one per line; "show less" folds the list again. Hovering over the column lists all devices too

## v3.3.0

- New: learned domain addresses expire **7 days after their last lookup**. Every time a device looks the name up again, dnsmasq adds the address anew and the time starts again, so addresses in use stay; servers a service no longer uses drop out. Existing sets are rebuilt with their addresses kept (no gap in the routing)
- New: learned domain addresses **survive a router restart**. They are saved on the USB device (hourly, only when they changed), on the flash every 6 hours and at shutdown (`services-stop`, only while there are domain entries); at boot they are put back with their remaining time before the devices look anything up. Routing is right again from the first second, also for VPN targets. Command line: `custom save`
- `custom learned` shows for each address when it expires

## v3.2.6

- Fewer dnsmasq restarts: a restart is only done when the `ipset=` lines in `dnsmasq.conf.add` change (dnsmasq reads them only at start). When just a domain set is new (new entry with the same lines, or the sets after a reboot), the DNS cache is emptied with SIGHUP instead - dnsmasq keeps running, DNS does not drop out. With the cache off (`cache-size=0`, e.g. when AdGuard Home answers in front of dnsmasq) nothing is done at all. Each restart also sets off the start-up of other DNS add-ons (AdGuard Home moves dnsmasq to port 553), which is now avoided where possible

## v3.2.5

- "Apply rules" is much faster: the rules are rebuilt from the saved subnets and only ASNs that are not cached yet are downloaded. If the ASN list has not changed since the last build and no IP range was removed or changed, only the IP / domain entries are applied (a few seconds, the ASN rules stay as they are). No confirmation needed any more
- New button "Reload all subnets" (command line `apply full` or `reload`): downloads the subnets of every ASN again and rebuilds everything - what "Apply rules" did until now. The daily schedule keeps doing this anyway
- Command line: `apply` works like the button, `apply full` / `reload` like before; the menu entry still downloads everything

## v3.2.4

- WebUI: no empty strip and no extra line between the sections of the ASN list any more; the header bar of each section separates them

## v3.2.3

- WebUI: the three sections of the ASN list stand out more - a header bar with an icon, a larger title and the number of entries as a badge (grey when empty), and a dividing line between the sections

## v3.2.2

- Fixed: the routing test (menu [12], `test <IP|domain>`, WebUI) only looked at the ASN sets, so an address of an IP / CIDR or domain entry was shown as "DEFAULT ROUTE" although it is routed. It now checks the custom entries first and names the entry (e.g. "custom entry C3: 181.209.202.0/24")

## v3.2.1

- WebUI: the ASN list has three sections - **ASNs**, **IP / CIDR ranges** and **Domains** - each with the columns entry, source device, subnets (for domains: learned addresses), state and routing, grouped by target. IP and domain entries no longer get lost between the ASNs; the sections are shown even when empty, with a hint how to add entries
- Domains: the "learned" number is its own column; a click shows the learned addresses. Every section has its own "select all" box; each target group opens and closes per section

## v3.2.0

- `stats diag`: the counting loop was reported as a "hanging" run once it had been running for more than 15 minutes. It is meant to run all the time and is now listed as the counting loop; the clean-up of hanging runs already left it alone

## v3.1.9

- Fixed: dnsmasq adds an address to the domain set only when it fetches the answer from its upstream server, not when it answers from its cache. Names the devices had looked up before the domain entry was made were therefore learned only after their cache entry expired - until then such connections bypassed the rule (for a VPN target: past the VPN). Now dnsmasq is restarted once (about 2 seconds without DNS, the cache is emptied) when a domain set is created: a new domain entry, or the sets after a reboot. Applying the rules again does not restart it
- New: IP / CIDR and domain entries have their own rows in "Traffic per ASN / target" (before, they were counted under "Not assigned to an ASN"). Every entry gets a small set of its own (`ASNC_<id>`) that is used only for counting; the dnsmasq lines are written per domain (`ipset=/domain/<group set>,ASNC_<id>`), so the "learned" number belongs to exactly this domain
- New: click "N learned" in the list to see the learned addresses (the first 200); command line `ASNmanager.sh custom learned [ID]`, and `custom list` shows the numbers. The number on the page refreshes every 30 seconds (from the statistics loop while counting runs)
- The "learned" number is read from the entry's own set (the group set of the target is the fallback), no longer through a helper file in RAM
- IDs of custom entries are never given out twice (the statistics keep their numbers under the ID)

## v3.1.8

- Fixed: a domain entry could show "none learned" (and count as a warning) although the list already said "4 learned": the routing check only runs every 5 minutes. The page now treats such an outdated "none learned" as "being checked" and starts a new check (once a minute at most); if really nothing was learned the warning stays
- The hint for "none learned" names the cases that are not covered (other DNS server, DoH, AdGuard Home answering without dnsmasq)

## v3.1.7

- Fixed: the routing check (cron, every 5 minutes) could run for 15 minutes and more, so several runs piled up. On a real router most of the hanging runs were found inside `nvram get wan0_ifname`: the check asked for the WAN interface for every ASN (about 340 calls per run, each one a process of its own). The WAN values from nvram are now read once per run (routing check, failover run, applying the rules; in the counting loop once a minute): 130 -> 14 nvram calls for the routing check and 230 -> 38 for applying the rules in a lab with 60 ASNs
- The routing check never runs twice at the same time (a second start while the first one works does nothing) and is stopped after 4 minutes; a lock left behind by a killed run is ignored
- `stats diag` and the clean-up of hanging runs ignore processes that are already gone (they showed up as "running 786000 s")

## v3.1.6

- `stats diag`: a finished process that its parent has not collected yet and the menu open in an SSH window were reported as "hanging"; now they are shown as what they are, and only real runs are counted

## v3.1.5

- Fixed: hanging processes piled up on the router (dozens of "check run" and "stats loop" processes, constant CPU load, statistics buttons without answer). Cause: BusyBox `nslookup` has no time limit and can wait for ever (the routing check resolves the names of the VPN servers, the suggestions look up addresses). Now every name lookup is limited to 6 seconds and every `curl` has a maximum time (public IP, update check, WebUI page)
- New: the routing check (cron, every 5 minutes) first stops runs of the periodic jobs that are older than 15 minutes, together with what they wait for, and writes it to the syslog ("hanging run ... killed"); `rescue` now also stops the helper processes of old counting loops (never the loop itself)
- `stats diag` lists every ASN Manager process with its running time and warns about hanging ones

## v3.1.4

- Fixed: after an update the notice "A new version is available ... (installed: vOLD)" stayed, because the stored check result is only renewed every 6 hours. The update now writes the result itself, and the page ignores a check result that names another installed version and checks again
- New: `stats diag` - one command that shows where the traffic statistics hang (counting loop, lock and its owner, age of stats.js, running rebuild, service-event hook, processes, how long one export takes)
- The page no longer depends on the router clock matching the PC clock when it waits for the statistics to answer (it also accepts a changed time stamp); the timeout message now says to run `stats diag`

## v3.1.3

- Fixed: after "Update now" in the WebUI the header kept showing the old version (and "Data refreshed" the old time) although the update was installed. The script that is still running at the end of the update is the OLD one and wrote the page data with its own version number. Now the new script writes the data after an update; in addition the page notices data from an older script and asks for fresh data once per session (so it also works when the update is done by an older version)

## v3.1.2

- WebUI: the device picker with checkboxes (several devices, "All devices") is now also used in the service presets and when editing a row of the list; while a row is edited the list frame no longer clips the picker

## v3.1.1

- WebUI: "Add ASNs, IPs or domains" has a device picker with checkboxes like the suggestions - several devices can be ticked, "All devices" clears the choice; the chosen IPs appear in the source field, which can still be typed by hand (the picker follows)

## v3.1.0

- **Custom entries: single IPs, CIDR ranges and domains** (`/8` to `/32` for ranges). Typed in the same field as ASNs ("Add ASNs, IPs or domains", SSH menu [2], `add`), mixed in one go; target interface and source devices as for ASNs; they get an ID (`C1` ...) for edit / remove, which also work by value (`remove googlevideo.com`). Stored in `/jffs/scripts/custom_list.txt`, shown in the list with an "IP" / "Domain" tag, part of backups (new `[CUSTOM]` section; the restore dialog counts them as part of the ASN list), the routing check and `list`; `custom list|apply|early|purge` on the command line
- **IP / CIDR** entries join the combined marking set of their target (or get their own set in the "one rule per ASN" mode) and survive every refresh and re-apply
- **Domains** (`*.googlevideo.com` = the domain and all subdomains): dnsmasq fills an ipset with the addresses it resolves (`ipset=` lines in a marked block of `/jffs/configs/dnsmasq.conf.add`, dnsmasq is restarted only when the block changes); one set per target and device group that is NOT rebuilt by "apply", so learned addresses stay; set up early at boot. Works only for devices that use the router as DNS server (not with DoH / fixed DNS), IPv4 only
- WebUI: link "← Router" in the header; input checks for ASN / IP-CIDR / domain with a note when a domain is typed; the list shows the type and, for domains, how many addresses were learned; the routing check shows "none learned" for a domain without answers yet
- Removing every entry removes the dnsmasq block, the domain sets and their rules; uninstall removes them too
- Not included: separate traffic statistics per custom entry (their traffic counts as "not assigned")

## v3.0.0

- **Much less CPU per packet.** Marking rules: all ASNs of the same target (and the same source devices) now share ONE ipset and ONE rule instead of one set and one rule per ASN. With 60 ASNs the router checks 4 rules instead of 68 for every forwarded packet; routing results are identical (checked per interface with real traffic, source-device rules, overlapping prefixes of two ASNs, failover, routing check). The per-ASN sets stay (statistics, routing check, route test). Setting "Marking rules": *combined* (default) or *one rule per ASN* (the old way, as a way back); command line `rulemode combined|single`
- **Traffic statistics per interface and device only** (new option, default stays "per ASN"): about 24 counting rules instead of 500; the traffic card shows one row "All traffic" with the breakdown by interface and device. Command line `stats mode asn|iface`; the counters of each mode are kept apart, so switching back and forth loses nothing
- Settings tab: new card "Performance" for both options (switching the marking rules asks first and rebuilds the rules from the saved lists); both settings are part of backups and of the restore dialog
- Rebuilding the rules sets up the routing rule and route of a target once per target instead of once per ASN
- Routing check, failover hint, ipset status, cleanup and uninstall know the combined sets
- Lab measurement (60 ASNs, packets per second per CPU core): before 96,000; combined sets + statistics per ASN 175,000; combined sets + statistics per interface 250,000; without ASN rules 329,000

## v2.9.4

- Fixed: the backup download in the WebUI failed with "The backup could not be prepared". The router's web server does not deliver every file type: the backup was written as `backup.txt`, now `backup.js` like all other data files
- If the router still does not deliver the full backup, the page now saves a basic backup itself (ASN list, schedule, failover chains, statistics settings) after 15 seconds and says why, instead of an error

## v2.9.3

- SSH menu tidied up and put in a sensible order: the entries are grouped by what you do - **ASNs** (list, add, find, presets, edit, remove), **Rules & automation** (apply, schedule, failover), **Check & diagnose** (routing check, ipset status, route test, traceroute, interface IPs, speed test) and **ASN Manager** (WebUI tab, backup, update, rescue, uninstall); shorter, consistent wording
- **The numbers changed.** Old -> new: [1] -> [1], [2] -> [2], [3] -> [3], [4] -> [4], [5] remove -> [6], [6] apply -> [7], [7] ipset -> [11], [8] test routing -> [12], [9] interface IPs -> [14], [10] traceroute -> [13], [11] update -> [18], [12] schedule -> [8], [13] backup -> [17], [14] uninstall -> [20], [15] WebUI tab -> [16], [16] edit -> [5], [17] routing check -> [10], [18] failover -> [9], [19] job & rescue -> [19], [20] speed test -> [15]; exit is `e` (`0` still works)
- Messages that name a menu number ("Run option [7] to apply the rules" ...) follow the new numbers; invalid input only redraws the menu

## v2.9.2

- Settings tab: new card "Display" with the unit for data rates (Mbit/s or MB/s); it applies to the whole page - live throughput, interface table, speed test results, summaries and the status message after a speed test; the switch in the traffic card is replaced by a link to the setting
- The page always starts on the ASNs tab (the last tab is no longer remembered)

## v2.9.1

- Backup contains everything: ASN list (with source devices), auto-refresh schedule, failover chains and settings (traffic statistics on / off, USB saving, WebUI tab location); the WebUI download is created by the router and is the same file as the one from the SSH menu (the SSH menu only saved the ASN list before, and restoring did not bring back the schedule)
- Restore asks what to restore: tick boxes in the WebUI, one question per part in the SSH menu; ASN list: replace or merge; old backups (list only, list + schedule, plain lists) still work and parts a backup does not contain are left alone
- New: command line `backup [dir|show]` and `restore <file> [--only asn,schedule,failover,settings] [--merge]`
- A setting restored from a backup reports what it did; invalid values are skipped

## v2.9.0

- New: **speed test per target interface** (manual): download, upload and ping through exactly one interface (temporary routing rule, fails instead of measuring another interface), result per interface in the "Target interfaces" table; WebUI button "Test" (asks first, the test takes about 30 seconds), SSH menu [20], command line `speedtest <TARGET|all>`
- Rescue and uninstall also remove the temporary rules of a speed test

## v2.8.2

- Fixed: traffic statistics did not count after a rule rebuild had been aborted. A progress file in /tmp that a killed worker leaves behind made the statistics believe a rebuild was still running: "Enable" waited up to 4 minutes, the counting rules were never created, and the loop did not try again. Now only a really running worker counts, enabling does not wait for it (counting starts when the rebuild is finished) and "in sync" is only noted after a successful set-up
- Fixed: a lock of the statistics left by a killed job is recognised at once (owner process gone) instead of after 40 seconds
- New: a stopped counting process is started again when the page asks for data; the traffic card shows a notice with a **Repair** button if the counting is not running properly; command line `stats repair` (keeps the numbers, cleans temporary files, sets up the counting again); `rescue` also removes the lock of the statistics
- WebUI: the tabs are now clearly separate tab buttons (own border, folder look, blue base line, active tab filled)
- WebUI: removed "Hide details" from the traffic card

## v2.8.1

- Fixed: suggestions showed "N destination address(es) are still being looked up" forever - only the 100 busiest destinations were ever looked up; now all are, busiest first
- Fixed: an ASN on the list for some devices was hidden completely, so traffic of other devices to it (e.g. the TV box) was never suggested; such ASNs are now suggested for the other devices, marked "on the list for ...", and "Add" extends the device list of the existing rule
- Faster look-ups: one ip-api batch request resolves up to 100 networks per minute (single look-ups with fallbacks only for what the batch could not answer)
- The look-up lock expires after 10 minutes (an interrupted run could stop all look-ups)
- The notice shows the traffic still waiting for a look-up and whether look-ups currently fail

## v2.8.0

- WebUI: new layout - the overview (status, routing check, "Apply rules", notices) stays at the top, everything else is in tabs ordered by use: ASNs, Traffic, Targets & failover, Diagnostics, Settings; counters in the tabs (ASNs, statistics on, active failovers), the last tab is remembered
- WebUI: "Add ASNs", "Find ASN for a domain or IP" and "Service presets" are one card with three sub-tabs, directly below the ASN list; taking an ASN from the search switches to "Enter ASNs"
- WebUI: the traffic card opens by itself in its tab; the routing-check notice links to the ASN list
- SSH menu: [16] Edit ASN (target / source devices), [17] Routing check & tunnel protection, [18] Failover chains (show, set incl. Block, remove, check now), [19] Job status & rescue; existing option numbers stay the same
- Rescue no longer stops an interactive menu open in another SSH window
- Tunnel protection: a new or changed VPN client server is protected right away (only the name resolution is cached for an hour)

## v2.7.2

- Fixed: ASN Manager could hang for many minutes after changing failover chains. With "Block" active, the router's own traffic (connectivity check, subnet downloads, GitHub update) was blocked as well, so "Apply rules" waited up to 4.5 minutes for the internet and every other action was refused meanwhile
  - "Block" now stops the devices only; the router's own traffic for these ASNs uses WAN
  - saving a failover chain no longer starts "Apply rules" (it only says when rules are missing)
  - "Apply rules" started from the WebUI or the menu waits at most about 30 s for the internet (the long wait stays for the boot)
  - failover runs from cron, WebUI and "Apply rules" no longer run at the same time
- New: `rescue` on the command line - stops stuck jobs, removes locks, restarts failover and statistics

## v2.7.1

- Fixed: "Another ASN Manager job is still running" without a visible job - the page now shows a job that is still running when it is opened (started in another tab, on another device or before a reload) and follows it; a refused action follows the running job and names it
- Job lock: a job counts as running only if its process is still ASN Manager and younger than 60 minutes (a lock left by a killed job is cleared even if its process id was reused); the message names the running job and its start time
- New: `job` / `job clear` on the command line

## v2.7.0 - amtm ready

- The file on GitHub is now the script itself (no installer wrapper): the installed file is byte for byte the hosted one, so amtm's version and MD5 checks match. New install command: `curl ... -o /jffs/scripts/ASNmanager.sh && ... ASNmanager.sh install` (the old `sh -c "$(curl ...)"` one-liner cannot work any more since v2.6.0: the script is larger than the 128 KiB limit for a single command argument). Older installations update normally via menu option [11] or the WebUI.
- `version=x.y.z` line (no quotes) at the top for amtm; `SCRIPT_VERSION` stays for older updaters
- Main menu: exit with `e` (0 still works)
- New: `amtmupdate check` (exit code 0 = amtm may update) and `amtmupdate` (update without questions, two lines of output, exit code 0 / 1)
- New: `install` command; a copy of the script started from another folder puts itself into /jffs/scripts and installs from there
- Uninstall: asks whether the .conf backups in /jffs and on USB devices should be deleted too; also removes all files in RAM and empty ASNmanager folders on USB devices
- Fixed: started without a terminal (e.g. by an automated install), the script ended at once while trying to read from /dev/tty

## v2.6.3

- New: **tunnel protection** - the server address of every VPN client always goes via WAN (routing rule with priority over all ASN rules and a failover "Block"), so a tunnel can never be routed into itself; shown in the routing check, command line `guard`
- Fixed: suggestions listed traffic of the router itself as a device when the router sits behind another router (private WAN address, e.g. behind a FritzBox) - all addresses of the router are now left out, also in data collected before

## v2.6.2

- "Auto-refresh schedule" and "Backup & restore" moved to the bottom of the page
- Fixed: on phones some lines (e.g. the routing check summary) were shown in a much larger font - Chrome's automatic text enlargement is now switched off for the page

## v2.6.1

- Wording: "USB stick" is now "USB device" everywhere
- Traffic statistics: saving to the USB device can be turned off ("Turn saving off" / "Turn saving on" in the traffic card, command line `stats saving on|off`); when off, nothing is written to or read from the USB device and the numbers are kept in RAM only

## v2.6.0

- New: **failover** - a chain of up to two fallbacks per target (e.g. WGC1 -> WGC2 -> WAN1, or "Block" as kill switch); checked every 30 s with a ping through the interface (down after 2 failed checks, back after 2 good ones); the routing rule of the target is pointed at the first working member, its ASNs return automatically; switches are logged to syslog
- Failover section in the "Target interfaces" card with state per member, badge in the ASN list group header, routing check shows "↪ wgc2" / "blocked" instead of an error
- Marking rules of a target with a failover chain are created even while it is offline
- Command line: `failover set | clear | show | once`

## v2.5.0

- New: **one rule for several devices** - the source of a rule can be a comma separated list of IPs (up to 32): "Add ASNs", edit, suggestions, backup / restore and command line; one marking rule and separate traffic counting per device; the device picker adds to the list instead of replacing it
- Suggestions: tick several devices per ASN ("All devices" or any selection), devices that use the ASN are listed first
- Suggestions: filter bar - number of ASNs (10 / 20 / 50 / 100), device (shows its own traffic and preselects it), search for ASN or name, counter "x of y"
- Traffic card: "Traffic per ASN / target" and the suggestions are collapsible sections, collapsed by default, with a counter in the header
- The suggestion list keeps the chosen target and devices while new data arrives and does not redraw while a list is open
- Backup restore sends entries separated by ";" (comma separated device lists inside an entry); the old format with "," between entries is still understood

## v2.4.1

- Suggestions: new "Device" column next to "Target" - add the rule for all devices (default), for one of the devices that use this ASN, or for any other known device (LAN / Wi-Fi, WireGuard and OpenVPN server peers)

## v2.4.0

- New: **suggestions from the traffic without a rule** - the traffic card lists the ASNs that receive the most traffic without a rule (bytes, devices that use them) with a target selection and "Add"; based on the connection table (sampled every minute, byte counters switched on while counting runs), destination addresses looked up via ip-api.com (max. 10 per minute, cached per /24), RAM only
- Fixed: enabling, disabling and resetting the statistics now change the state only inside the lock - an "enable" arriving while a "disable" was still running could leave the counting off

## v2.3.0

- New: **routing check** - a "Routing" column in the ASN list shows for every ASN whether a sample address really leaves through the target interface (kernel decision with the rule's fwmark), plus checks for loaded subnets, active rule and interface state; summary line with "Check now" in the status card, red banner on errors; traffic seen on the target interface since the previous check in the tooltip (with statistics on); runs every 5 minutes, after "Apply rules" and on demand; command line `check`
- New: **live throughput** per ASN, interface and device in the traffic table, as a total under the summary tiles and per interface in the "Target interfaces" table; switch between Mbit/s and MB/s (remembered in the browser)
- The page keeps the statistics up to date while the traffic card is closed (needed for the live column of the interfaces)
- Traffic table made more compact so the new column fits

## v2.2.1

- The update status ("Up to date (v2.2.1) - checked ..." / "v2.x.y available" / "GitHub not reachable") and the "Check for updates" link moved from the status card into the page header, below the version and "Data refreshed"

## v2.2.0

- New: **update from the WebUI** - the status card shows the installed version and checks GitHub (on opening the page at most every 6 hours, or on demand); a banner offers "Update now" with a link to the changelog; the page reloads after the update
- The update is safe: syntax check before replacing, previous script kept as `ASNmanager.sh.bak`, atomic replacement, automatic rollback if the new version does not start, matching page and statistics loop are updated
- Command line: `update check` and `update install`
- Uninstall also removes `ASNmanager.sh.bak`

## v2.1.4

- Traffic card: clearer that it can be opened - bigger framed arrow, hover highlight, a dashed bar "Show details" under the header with a one-line summary (total traffic, number of ASNs), a "Hide details" link at the bottom, keyboard support (Tab, Enter, Space)

## v2.1.3

- Traffic card: the share column shows the percentage next to the bar (share of the total, in expanded rows share of the row above)
- Traffic card: in "Not assigned to an ASN" every interface can be clicked to show the devices connected through it
- Traffic card: clearer that rows can be expanded - framed arrow, device counter per row, hint line above the table, "expand all / collapse all", stronger hover

## v2.1.2

- New: orbit animation around the logo in the page header (two dashed paths with glowing dots, follows the selected theme, stops when "reduce motion" is set in the operating system)

## v2.1.1

- Traffic statistics: the numbers are now saved on the **USB stick** (folder `ASNmanager`, next to the `.conf` backups, file `asn_manager_traffic_stats.txt`) instead of the router's flash (`/jffs`)
  - written at most hourly, only if something changed, on disable and on shutdown
  - without a stick the numbers stay in RAM only; the card shows a warning
  - a stick that is mounted after the boot is picked up automatically (saved numbers are merged, never overwritten)
  - nothing is written to the leftover mount-point directory of an unplugged stick
  - "counting is on" is now remembered by the hook line in `services-start` (no state file on flash)
  - numbers and state of v2.1.0 (`/jffs/addons/asnmanager/stats`) are taken over once and the old folder is removed
  - uninstall removes the statistics file on the stick, the `.conf` backups stay

## v2.1.0

- New: **traffic statistics** per ASN and per client (card "Traffic per ASN" in the WebUI, collapsed and off by default)
  - total bar, download / upload / packets / share per ASN, "not assigned" row split by WAN / VPN interface
  - click an ASN for the traffic per client, with the network of each client (LAN / Wi-Fi, guest 2.4 / 5 GHz, WireGuard / OpenVPN server)
  - buttons: Disable, Disable & reset, Enable
  - counting in own firewall chains, routing rules are not touched; no load while disabled
  - numbers survive Apply / daily refresh, ASN changes, firewall restarts and reboots (saved hourly, only when changed, plus on disable and shutdown)
  - command line: `stats enable | disable | reset | show | unknown | probe`
- Menu option [14] (uninstall) also removes the statistics (rules, saved numbers, hooks)

## v2.0.0

- New modern WebUI design: cards, status tiles, modern input fields, badges and a live progress bar
- Theme switch: Dark, Light, Blue (remembered in the browser)
- Language switch: router default / English
- The tab now appears in the VPN menu (after "Instant Guard") by default; move it to Addons via menu option [15] or `webui location addons`
- Source device picker now also lists WireGuard server peers and connected OpenVPN server clients
- Round country flags (circle-flags, MIT) for the external IPs, fallback to rectangular flags or the country code
- ASN lookup result shown in a full-width table with "Add to form"
- Fix: the WebUI no longer removes other menu entries with the same tab name
- Fix: country code and name were swapped for external IPs

## v1.3.0

- New WebUI page in the router web interface (Addons tab), enabled by default, can be disabled via menu option [15]
- Live progress while applying rules, failed ASNs highlighted with "retry failed"
- Edit target / source IP of existing entries, source device picker from the DHCP client list
- Backup download / restore in the WebUI (same format as the menu backup)
- Domain/IP ASN lookup: ignores 0.0.0.0 answers from ad blockers, retries with public DNS, falls back to ipinfo.io / RIPEstat
- Command line interface (`ASNmanager.sh help`)
- "Apply" with an empty list now removes all ASN routing rules
- Service presets defined once (menu + WebUI)
- Fix: updater copied the installer wrapper line into the installed script
- Fix: hook scripts created without `#!/bin/sh`
- Uninstall also removes WebUI files, folders, hooks and temporary files
