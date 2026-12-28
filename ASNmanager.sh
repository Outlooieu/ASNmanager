#!/bin/sh
version=3.10.18
# ASN Manager for Asuswrt-Merlin

# Interactive menu only: CLI / WebUI calls (with arguments) must never grab the TTY
# (only if a terminal exists - without one, e.g. in an automated install, a failing "exec <" would end the shell)
[ $# -eq 0 ] && ! [ -t 0 ] && ( exec < /dev/tty ) 2>/dev/null && exec < /dev/tty

# cron, service-event and the WebUI start the script with a short PATH: the tools in /usr/sbin and /opt (conntrack,
# ip, ...) must be found there as well
case ":$PATH:" in *:/usr/sbin:*) ;; *) PATH="/sbin:/bin:/usr/sbin:/usr/bin:$PATH" ;; esac
case ":$PATH:" in *:/opt/sbin:*) ;; *) PATH="$PATH:/opt/sbin:/opt/bin" ;; esac
export PATH

SCRIPT_VERSION="3.10.18"
SCRIPT_PATH="/jffs/scripts/ASNmanager.sh"
ASN_FILE="/jffs/scripts/asn_list.txt"
WORKER_SCRIPT="/jffs/scripts/asn-bypass-worker.sh"
STATS_FILE="/tmp/asn_counts.txt"
SCHEDULE_FILE="/jffs/scripts/asn_schedule.txt"
SERVICES_START="/jffs/scripts/services-start"
GITHUB_USER="Outlooieu"
GITHUB_REPO="ASNmanager"

[ ! -f "$ASN_FILE" ] && touch "$ASN_FILE"

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
MAGENTA='\033[0;35m'
NC='\033[0m'
[ -t 1 ] || { CYAN=''; GREEN=''; YELLOW=''; RED=''; MAGENTA=''; NC=''; }

# Service presets: one line per preset -> "category|Name|entries|wide" (single source for menu + WebUI)
# Entries are ASNs and / or domains (a domain covers every subdomain). The ASN holders were checked with RIPEstat
# (as-overview) in 10/2026; ASNs that announce no prefixes (ipverse removes them after 90 days) are left out. "wide" = a large share of the internet goes through these networks (cloud, CDN, hosting) -
# routing them moves far more than the one service, the menu and the page ask first.
# Categories: stream, tvde, news, gaming, social, work, shop, bank, services, smarthome, updates, cloud, test
PRESET_DATA='stream|Netflix|2906 40027 netflix.com nflxvideo.net nflximg.net nflxext.com nflxso.net|
stream|YouTube|43515 36040 youtube.com googlevideo.com ytimg.com youtu.be youtube-nocookie.com ggpht.com|
stream|Disney+|disneyplus.com disney-plus.net bamgrid.com dssott.com disneystreaming.com|
stream|Amazon Prime Video|primevideo.com aiv-cdn.net aiv-delivery.net amazonvideo.com pv-cdn.net|
stream|Spotify|spotify.com scdn.co spotifycdn.com|
stream|Twitch|twitch.tv ttvnw.net jtvnw.net|
stream|DAZN|dazn.com|
stream|Paramount+|paramountplus.com|
stream|Crunchyroll|crunchyroll.com|
stream|WOW / Sky|sky.de sky.com wowtv.de|
stream|Joyn|joyn.de|
stream|RTL+|rtl.de|
stream|Zattoo|zattoo.com|
stream|waipu.tv|waipu.tv|
stream|Max / HBO Max|max.com hbomax.com|
stream|Apple TV+ / Apple Music|tv.apple.com music.apple.com|
stream|SoundCloud|soundcloud.com sndcdn.com|
stream|Deezer|deezer.com dzcdn.net|
stream|TIDAL|tidal.com tidalhifi.com|
stream|Audible|audible.de audible.com|
stream|Pluto TV|pluto.tv|
stream|Plex|plex.tv plex.direct|
stream|Vimeo|vimeo.com vimeocdn.com|
stream|Dailymotion|dailymotion.com dmcdn.net|
stream|ProSieben / Sat.1 / Kabel Eins|prosieben.de sat1.de kabeleins.de sixx.de|
stream|Kick|kick.com|
news|BBC|bbc.co.uk bbc.com bbci.co.uk|
news|CNN|cnn.com|
news|New York Times|nytimes.com nyt.com|
gaming|Steam / Valve|32590 steampowered.com steamcommunity.com steamstatic.com steamcontent.com steamserver.net|
gaming|Epic Games / Fortnite|4356 epicgames.com epicgames.dev unrealengine.com fortnite.com|
gaming|PlayStation Network|33353 playstation.com playstation.net sonyentertainmentnetwork.com|
gaming|Xbox Live|xbox.com xboxlive.com|
gaming|Nintendo|11278 nintendo.com nintendo.net nintendo.de|
gaming|Riot Games / LoL / Valorant|6507 62830 riotgames.com leagueoflegends.com|
gaming|Blizzard / Battle.net|57976 blizzard.com battle.net|
gaming|EA / Electronic Arts|33572 ea.com|
gaming|Ubisoft|ubisoft.com ubi.com|
gaming|NVIDIA GeForce NOW|11414 20347 geforcenow.com nvidia.com|
gaming|Discord|discord.com discord.gg discordapp.com discordapp.net discord.media|
gaming|Rockstar Games|rockstargames.com|
gaming|Activision / Call of Duty|activision.com callofduty.com|
gaming|Minecraft / Mojang|minecraft.net mojang.com|
gaming|Roblox|roblox.com rbxcdn.com|
gaming|GOG|gog.com|
gaming|Bethesda|bethesda.net|
gaming|FACEIT|faceit.com|
gaming|HoYoverse (Genshin)|hoyoverse.com mihoyo.com|
gaming|Wargaming (World of Tanks)|wargaming.net|
social|Meta / Facebook / Instagram / WhatsApp|32934 63293 54115 facebook.com fbcdn.net instagram.com cdninstagram.com whatsapp.com whatsapp.net threads.net|
social|TikTok|138699 396986 tiktok.com tiktokcdn.com tiktokv.com|
social|Telegram|62041 59930 44907 211157 telegram.org t.me|
social|X / Twitter|x.com twitter.com twimg.com|
social|Snapchat|snapchat.com sc-cdn.net|
social|Reddit|reddit.com redd.it redditmedia.com redditstatic.com|
social|Signal|signal.org|
social|Tinder|tinder.com gotinder.com|
social|LinkedIn|linkedin.com licdn.com|
social|Pinterest|pinterest.com pinimg.com|
social|Bluesky|bsky.app bsky.social|
social|Tumblr|tumblr.com|
social|Threema|threema.ch|
work|Zoom|30103 zoom.us zoom.com|
work|Microsoft Teams|teams.microsoft.com teams.live.com|
work|OpenAI / ChatGPT|openai.com chatgpt.com oaiusercontent.com|
work|Claude / Anthropic|claude.ai anthropic.com|
work|GitHub|36459 github.com githubusercontent.com github.io githubassets.com|
work|Apple / iCloud|714 6185|
work|Microsoft 365 / Outlook|office.com office.net office365.com microsoftonline.com sharepoint.com onedrive.com outlook.com|
work|Slack|slack.com slack-edge.com|
work|Notion|notion.so notion.com|
work|Dropbox|dropbox.com dropboxusercontent.com dropboxstatic.com|
work|Webex|webex.com|
work|Google Gemini|gemini.google.com|
work|Perplexity|perplexity.ai|
work|DeepL|deepl.com|
work|Canva|canva.com|
work|Figma|figma.com|
work|AnyDesk|anydesk.com|
work|TeamViewer|teamviewer.com|
work|Proton (Mail, VPN, Drive)|proton.me protonmail.com|
shop|Amazon shop|amazon.de amazon.com media-amazon.com ssl-images-amazon.com|
shop|eBay|ebay.de ebay.com ebaystatic.com ebayimg.com|
shop|PayPal|paypal.com paypalobjects.com|
shop|Zalando|zalando.de ztat.net|
shop|AliExpress|aliexpress.com alicdn.com|
shop|Temu|temu.com kwcdn.com|
shop|Shein|shein.com ltwebstatic.com|
shop|Etsy|etsy.com etsystatic.com|
shop|IKEA|ikea.com|
shop|Booking.com|booking.com bstatic.com|
shop|Klarna|klarna.com|
smarthome|Amazon Alexa / Echo|amazonalexa.com alexa.amazon.com alexa.amazon.de|
smarthome|Google Nest|nest.com|
smarthome|Ring|ring.com|
smarthome|Philips Hue|meethue.com|
smarthome|tado|tado.com|
smarthome|Sonos|sonos.com|
smarthome|Shelly|shelly.cloud|
smarthome|Netatmo|netatmo.com netatmo.net|
smarthome|Tuya / Smart Life|tuya.com tuyaeu.com tuyaus.com|
smarthome|eufy|eufylife.com|
smarthome|Roborock|roborock.com|
smarthome|SwitchBot|switch-bot.com|
smarthome|Home Assistant Cloud (Nabu Casa)|nabucasa.com|
smarthome|VeSync / Levoit|vesync.com vesync.eu|
smarthome|Midea / MSmartHome|msmartlife.net|
smarthome|TP-Link Tapo / Kasa|tplinkcloud.com|
smarthome|Aqara|aqara.com|
smarthome|Govee|govee.com|
smarthome|Meross|meross.com|
smarthome|Ecovacs|ecovacs.com|
smarthome|Dreame|dreame.tech|
smarthome|Somfy|somfy.com|
smarthome|Nuki|nuki.io|
smarthome|Withings|withings.net|
smarthome|Arlo|arlo.com|
smarthome|Blink|immedia-semi.com|
smarthome|Wyze|wyze.com|
smarthome|EZVIZ|ezvizlife.com|
smarthome|Bosch Smart Home|bosch-smarthome.com|
smarthome|Homematic IP|homematic.com|
updates|Windows Update|windowsupdate.com update.microsoft.com delivery.mp.microsoft.com|
updates|Apple software updates|updates.cdn-apple.com swcdn.apple.com mesu.apple.com swdist.apple.com|
updates|Android / Google Play downloads|dl.google.com play.googleapis.com gvt1.com|
updates|Steam game downloads|steamcontent.com steampipe.akamaized.net|
updates|PlayStation downloads|dl.playstation.net|
updates|Xbox downloads|assets1.xboxlive.com assets2.xboxlive.com dlassets.xboxlive.com|
updates|Epic Games downloads|download.epicgames.com epicgames-download1.akamaized.net|
updates|Linux (Debian / Ubuntu)|deb.debian.org security.debian.org archive.ubuntu.com security.ubuntu.com|
cloud|Amazon AWS|16509 14618 7224 8987|wide
cloud|Google (all networks)|15169 19527 36384 36492 41264 139070 396982 16550|wide
cloud|Microsoft / Azure|8075 8068 8069 8070 3598|wide
cloud|Cloudflare|13335 209242|wide
cloud|Akamai CDN|20940 16625|wide
cloud|Fastly CDN|54113|wide
cloud|Hetzner & OVH|24940 16276|wide
cloud|DigitalOcean & Linode|14061 46652 63949|wide
cloud|Oracle Cloud|31898|wide
test|Speed tests & IP check|speedtest.net ookla.com fast.com whatismyip.com wieistmeineip.de ipify.org browserleaks.com ipleak.net dnsleaktest.com|'
# own presets: a file "presets.txt" (same format, one preset per line) in /jffs/addons/asnmanager or in the folder
# ASNmanager of a USB device - its presets are added after the built-in ones (they are never uploaded anywhere)
# all presets (built-in and own) sorted by category and then alphabetically by name - the number of a preset is its
# place in this order (menu, "preset <n>" and the WebUI use the same order)
preset_all() {
    { echo "$PRESET_DATA"
      for pa_f in /jffs/addons/asnmanager/presets.txt /tmp/mnt/*/ASNmanager/presets.txt; do
          # own presets get a 5th field "own" (shown with a star)
          [ -f "$pa_f" ] && tr -d '\r' < "$pa_f" | grep -E '^[a-z]+\|[^|]+\|[^|]+\|(wide)?$' | sed "s#\$#|own|$pa_f#"
      done; } | tr -d '\r' | awk -F'|' '{ k = ($5 == "own") ? "own|" $1 "|" $2 : $0 } !s[k]++' |      # the same own preset in two files (router and USB device): once, the router file first
    awk -F'|' 'BEGIN { n = split("stream tvde news gaming social work shop bank services smarthome updates cloud test", c, " "); for (i = 1; i <= n; i++) o[c[i]] = i }
        { printf "%02d\t%s\t%s\n", ($1 in o) ? o[$1] : 99, tolower($2), $0 }' | sort -t "$(printf '\t')" -k1,1 -k2,2 | cut -f3-
}
PRESET_COUNT=$(preset_all | grep -c .)

print_presets() {
    # grouped by category, numbered in the order of PRESET_DATA (the number is what "preset <n>" takes)
    preset_all | awk -F'|' '
        BEGIN { split("stream:Streaming,tvde:TV & media libraries (DE / AT / CH),news:News,gaming:Gaming,social:Social & messaging,work:Tools & work,shop:Shopping & payment,bank:Banks (DE),services:Services (DE),smarthome:Smart home & IoT,updates:Updates & downloads,cloud:Cloud & CDN (whole networks),test:Tests & IP check", c, ","); for (i in c) { split(c[i], kv, ":"); lbl[kv[1]] = kv[2] } }
        {
            if ($1 != last) { printf "%s -- %s --\n", (NR > 1 ? "\n" : ""), ($1 in lbl ? lbl[$1] : $1); last = $1 }
            n = split($3, e, " "); na = 0; nd = 0; for (i = 1; i <= n; i++) if (e[i] ~ /^[0-9]+$/) na++; else nd++
            info = (na ? na " ASN" (na > 1 ? "s" : "") : "") (na && nd ? ", " : "") (nd ? nd " domain" (nd > 1 ? "s" : "") : "")
            printf " [%d]%s %s%s%s  (%s)\n", NR, (NR < 10 ? " " : ""), ($5 == "own" ? "* " : ""), $2, ($4 == "wide" ? " (!)" : ""), info }'
    echo ""
    echo " (!) = a large share of the internet runs through these networks - routing them moves far more than this one service"
    preset_all | grep -q '|own|' && echo " *   = your own preset (presets.txt)"
}

preset_wide() { [ "$(preset_all | sed -n "${1}p" | cut -d'|' -f4)" = "wide" ]; }
# the entries of a preset: ASNs and domains, separated by spaces
preset_asns() {
    case "$1" in ''|*[!0-9]*) return 1 ;; esac
    preset_all | sed -n "${1}p" | cut -d'|' -f3
}

ensure_script() {
    # Merlin hook scripts need a shebang and the exec bit
    [ -s "$1" ] || echo '#!/bin/sh' > "$1"
    chmod +x "$1"
}

get_ifname() {
    case "$1" in
        WAN|WAN1) if [ -n "$NV_OK" ]; then echo "$NV_W0"; else echo "$(nvram get wan0_ifname 2>/dev/null)"; fi ;;
        WAN2)     if [ -n "$NV_OK" ]; then echo "$NV_W1"; else echo "$(nvram get wan1_ifname 2>/dev/null)"; fi ;;
        OVPN1)    echo "tun11" ;; OVPN2) echo "tun12" ;; OVPN3) echo "tun13" ;; OVPN4) echo "tun14" ;; OVPN5) echo "tun15" ;;
        WGC1)     echo "wgc1" ;; WGC2) echo "wgc2" ;; WGC3) echo "wgc3" ;; WGC4) echo "wgc4" ;; WGC5) echo "wgc5" ;;
        *)        echo "" ;;
    esac
}

check_iface_up() {
    case "$1" in
        WAN|WAN1)
            if [ -n "$NV_OK" ]; then wan_unit=$NV_W0; else wan_unit=$(nvram get wan0_ifname 2>/dev/null); fi
            [ -n "$wan_unit" ] && ip addr show dev "$wan_unit" 2>/dev/null | grep -q "inet " && return 0
            if [ -n "$NV_OK" ]; then wan_ip=$NV_I0; else wan_ip=$(nvram get wan0_ipaddr 2>/dev/null); fi
            [ -n "$wan_ip" ] && [ "$wan_ip" != "0.0.0.0" ] && return 0
            return 1
            ;;
        WAN2)
            if [ -n "$NV_OK" ]; then wan_unit=$NV_W1; else wan_unit=$(nvram get wan1_ifname 2>/dev/null); fi
            [ -n "$wan_unit" ] && ip addr show dev "$wan_unit" 2>/dev/null | grep -q "inet " && return 0
            if [ -n "$NV_OK" ]; then wan_ip=$NV_I1; else wan_ip=$(nvram get wan1_ipaddr 2>/dev/null); fi
            [ -n "$wan_ip" ] && [ "$wan_ip" != "0.0.0.0" ] && return 0
            return 1
            ;;
        *)
            dev=$(get_ifname "$1")
            [ -n "$dev" ] && ip addr show dev "$dev" 2>/dev/null | grep -q "inet " && return 0
            return 1
            ;;
    esac
}

# Every target owns one exact value in the mark field 0xff00 (marks are set and matched with this mask, so 0x6300
# (WGC3) does not also match the rule of 0x6100 (WGC1) as with the old "value/value" form). A marking rule only
# marks a packet that has no target yet: the first matching rule wins - custom entries (IP / domain) sit above the
# ASN rules, and the ASN rules are built so that the old precedence of overlapping ASNs stays (lowest prio first).
MARK_MASK=0xff00
mark_old_rules_del() { while ip rule del fwmark "$1/$1" 2>/dev/null; do :; done; }   # the form before v3.4.0

get_target_info() {
    case "$1" in
        WAN|WAN1) echo "254 0x8000 9990" ;;
        WAN2)     echo "216 0x7200 9890" ;;
        OVPN1)    echo "111 0x1000 9991" ;; OVPN2) echo "112 0x2000 9992" ;; OVPN3) echo "113 0x3000 9993" ;; OVPN4) echo "114 0x4000 9994" ;; OVPN5) echo "115 0x5000 9995" ;;
        WGC1)     echo "211 0x6100 9996" ;; WGC2) echo "212 0x6200 9997" ;; WGC3) echo "213 0x6300 9998" ;; WGC4) echo "214 0x6400 9999" ;; WGC5) echo "215 0x6500 10000" ;;
        *)        echo "" ;;
    esac
}

load_schedule() {
    INTERVAL=""
    TIME_VAL=""
    if [ -f "$SCHEDULE_FILE" ]; then
        INTERVAL=$(grep "^INTERVAL=" "$SCHEDULE_FILE" | cut -d'=' -f2)
        TIME_VAL=$(grep "^TIME=" "$SCHEDULE_FILE" | cut -d'=' -f2)
    fi
    [ -z "$INTERVAL" ] && INTERVAL=1
    [ -z "$TIME_VAL" ] && TIME_VAL="04:30"

    RAW_H=$(echo "$TIME_VAL" | cut -d':' -f1)
    RAW_M=$(echo "$TIME_VAL" | cut -d':' -f2)
    HOUR=$(echo "$RAW_H" | sed 's/^0\+\([0-9]\)/\1/')
    MIN=$(echo "$RAW_M" | sed 's/^0\+\([0-9]\)/\1/')
    [ -z "$HOUR" ] && HOUR=0
    [ -z "$MIN" ] && MIN=0
}

apply_schedule() {
    load_schedule
    cru d ASN_Worker 2>/dev/null
    
    # Add cron job to fetch updates via internet
    cru a ASN_Worker "$MIN $HOUR */$INTERVAL * * $WORKER_SCRIPT force"
    
    ensure_script "$SERVICES_START"
    sed -i '/cru [ad] ASN_Worker/d' "$SERVICES_START"
    sed -i '/asn-bypass-worker.sh/d' "$SERVICES_START" 2>/dev/null
    
    # Register the cron job again on boot
    echo "cru a ASN_Worker \"$MIN $HOUR */$INTERVAL * * $WORKER_SCRIPT force\"" >> "$SERVICES_START"
    
    # Let the worker load from cache on every router boot in the background
    echo "$WORKER_SCRIPT boot >/dev/null 2>&1 &" >> "$SERVICES_START"
    sm_hook_sync
}

configure_schedule() {
    clear
    load_schedule
    echo -e "${YELLOW}--- ASN IP Ranges Auto-Refresh Schedule ---${NC}"
    echo -e "Current Schedule: Re-fetching ASN IP subnets every ${GREEN}${INTERVAL}${NC} day(s) at ${GREEN}${TIME_VAL}${NC} (24h format)"
    echo ""
    echo -n "Enter IP subnet refresh interval in days [1-30] (Default: ${INTERVAL}, 0 to Cancel): "
    read -r user_int
    if [ "$user_int" = "0" ]; then
        echo -e "${YELLOW}Cancelled.${NC}"
        sleep 1
        return
    fi
    [ -z "$user_int" ] && user_int=$INTERVAL

    case "$user_int" in
        ''|*[!0-9]*) echo -e "${RED}Invalid interval! Must be a number.${NC}"; sleep 1; return ;;
    esac

    echo -n "Enter refresh execution time HH:MM (24-hour format, e.g. 04:30, Default: ${TIME_VAL}): "
    read -r user_time
    [ -z "$user_time" ] && user_time=$TIME_VAL

    if ! echo "$user_time" | grep -qE '^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$'; then
        echo -e "${RED}Invalid time format! Use HH:MM in 24-hour format (e.g., 04:30).${NC}"
        sleep 1; return
    fi

    echo "INTERVAL=$user_int" > "$SCHEDULE_FILE"
    echo "TIME=$user_time" >> "$SCHEDULE_FILE"

    apply_schedule
    echo -e "\n${GREEN}ASN IP subnet auto-refresh set to run every ${user_int} day(s) at ${user_time}!${NC}"
    sleep 2
}

iface_ips_report() {
    echo -e "${YELLOW}--- Active Interface Public IP & Country Info ---${NC}\n"

    print_ip_info() {
        iface_label="$1"
        dev_name="$2"
        color_code="$3"
        if [ -n "$dev_name" ]; then
            pub_ip=$(curl -s -k --interface "$dev_name" --connect-timeout 3 -m 8 https://api.ipify.org 2>/dev/null)
        else
            pub_ip=$(curl -s -k --connect-timeout 3 -m 8 https://api.ipify.org 2>/dev/null)
        fi
        if [ -n "$pub_ip" ]; then
            geo_json=$(curl -s -k --connect-timeout 3 -m 8 "http://ip-api.com/json/$pub_ip?fields=status,country,countryCode" 2>/dev/null)
            country=$(echo "$geo_json" | grep -oE '"country":"[^"]+' | cut -d'"' -f4)
            ccode=$(echo "$geo_json" | grep -oE '"countryCode":"[^"]+' | cut -d'"' -f4)
            [ -z "$country" ] && country="Unknown"
            echo -e " ${color_code}[ONLINE]${NC} ${iface_label}"
            echo -e "   IP:     ${CYAN}${pub_ip}${NC}"
            echo -e "   Country: ${GREEN}${country} (${ccode:-??})${NC}\n"
        else
            echo -e " ${RED}[OFFLINE]${NC} ${iface_label}\n"
        fi
    }

    wan1_dev=$(nvram get wan0_ifname 2>/dev/null)
    [ -n "$wan1_dev" ] && ip addr show dev "$wan1_dev" 2>/dev/null | grep -q "inet " && print_ip_info "WAN / WAN1 (${wan1_dev})" "$wan1_dev" "$GREEN" || echo -e " ${RED}[OFFLINE]${NC} WAN / WAN1\n"
    wan2_dev=$(nvram get wan1_ifname 2>/dev/null)
    [ -n "$wan2_dev" ] && ip addr show dev "$wan2_dev" 2>/dev/null | grep -q "inet " && print_ip_info "WAN2 (${wan2_dev})" "$wan2_dev" "$GREEN"

    i=1
    while [ $i -le 5 ]; do
        dev="tun$((10 + i))"
        ip addr show dev "$dev" 2>/dev/null | grep -q "inet " && print_ip_info "OpenVPN Client $i (${dev})" "$dev" "$YELLOW"
        i=$((i + 1))
    done
    i=1
    while [ $i -le 5 ]; do
        dev="wgc$i"
        ip addr show dev "$dev" 2>/dev/null | grep -q "inet " && print_ip_info "WireGuard Client $i (${dev})" "$dev" "$MAGENTA"
        i=$((i + 1))
    done
}

show_interface_ips() {
    clear
    iface_ips_report
    echo -n "Press Enter to return..."
    read -r _
}

RULES_SINGLE="/jffs/addons/asnmanager/rules.single"      # exists = one set + one rule per ASN (the old way), otherwise combined sets
rules_mode() { [ -f "$RULES_SINGLE" ] && echo single || echo combined; }
rules_set_mode() {
    case "$1" in
        combined) rm -f "$RULES_SINGLE" ;;
        single)   mkdir -p "$ADDON_DIR"; : > "$RULES_SINGLE" ;;
        *)        echo "rules mode: $(rules_mode)   (usage: rulemode combined | single)"; return 0 ;;
    esac
    echo "Marking rules: $(rules_mode). Apply the rules once to switch."
    [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
    return 0
}

# =====================================================================
#  Nothing may block for ever: time limit for commands, and a clean-up of runaway runs
# =====================================================================
# run_to SECONDS command ... : like the command, but it is killed after SECONDS (BusyBox nslookup has no time limit)
run_to() {
    rt_s=$1; shift
    "$@" &
    rt_p=$!
    ( sleep "$rt_s"; kill "$rt_p" 2>/dev/null; sleep 1; kill -9 "$rt_p" 2>/dev/null ) >/dev/null 2>&1 &
    rt_w=$!
    wait "$rt_p" 2>/dev/null; rt_r=$?
    kill "$rt_w" 2>/dev/null
    return $rt_r
}
nsl() { run_to 6 nslookup "$@"; }
# IPv4 addresses of an nslookup answer: only the address field of the "Address" lines after "Name:". Busybox prints
# "Address 1: 34.160.111.145 145.111.160.34.bc.googleusercontent.com" - the reverse name behind it is no address (v3.10.0)
nsl_v4() { awk '/^Name:/ { f = 1; next } f && /^Address/ { a = ($2 ~ /:$/) ? $3 : $2; if (a ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) print a }'; }

# nvram is read ONCE per run: every "nvram get" is a process of its own and takes long on a busy router, the routing check used to ask for the
# WAN interface for every ASN (hundreds of calls per run). get_ifname / check_iface_up use these values when they are set.
nv_refresh() {
    NV_W0=$(nvram get wan0_ifname 2>/dev/null); NV_W1=$(nvram get wan1_ifname 2>/dev/null)
    NV_I0=$(nvram get wan0_ipaddr 2>/dev/null);  NV_I1=$(nvram get wan1_ipaddr 2>/dev/null)
    NV_OK=1
}

# seconds since a process was started
proc_age() {
    [ -r "/proc/$1/stat" ] || { echo 0; return; }
    pa_st=$(awk '{ print $22 }' "/proc/$1/stat" 2>/dev/null); pa_up=$(awk '{ print int($1) }' /proc/uptime 2>/dev/null)
    case "$pa_st$pa_up" in ''|*[!0-9]*) echo 0; return ;; esac
    echo $(( pa_up - pa_st / 100 ))
}
proc_kids() { for pk_d in /proc/[0-9]*; do [ "$(awk '{ print $4 }' "$pk_d/stat" 2>/dev/null)" = "$1" ] && echo "${pk_d#/proc/}"; done; }

# the cron run of the routing check: not while the previous one still works, and never longer than 4 minutes
rc_run_once() {
    sm_on && return 0
    RC_HEAL=1
    rr_d=/tmp/asnmanager-check.lock
    if ! mkdir "$rr_d" 2>/dev/null; then
        rr_o=$(cat "$rr_d/pid" 2>/dev/null)
        if [ -n "$rr_o" ] && [ -d "/proc/$rr_o" ] && [ "$(proc_age "$rr_o")" -lt 600 ]; then return 0; fi
        rm -rf "$rr_d"; mkdir "$rr_d" 2>/dev/null || return 0
    fi
    echo $$ > "$rr_d/pid"
    run_to "${RC_LIMIT:-240}" rc_check
    rm -rf "$rr_d"
}

# periodic runs (routing check, failover, helpers of the counting loop) that run longer than REAP_AGE (15 minutes) hang: kill them and what they wait for
proc_reap() {
    pr_loop=$(cat "$TS_RT/loop.pid" 2>/dev/null); pr_max=${REAP_AGE:-900}
    for pr_p in $(ps w 2>/dev/null | grep -E 'ASNmanager\.sh (check run|failover run|stats loop|stats export)' | grep -v grep | awk '{ print $1 }'); do
        [ "$pr_p" = "$$" ] && continue
        [ "$pr_p" = "$pr_loop" ] && continue                         # the counting loop itself keeps running
        [ -d "/proc/$pr_p" ] || continue                             # gone in the meantime
        [ "$(proc_age "$pr_p")" -gt "$pr_max" ] || continue
        for pr_k in $(proc_kids "$pr_p"); do
            logger -t ASNmanager "hanging run: child $pr_k ($(tr '\0' ' ' 2>/dev/null < /proc/$pr_k/cmdline | cut -c1-70)) of $pr_p killed"
            kill -9 "$pr_k" 2>/dev/null
        done
        logger -t ASNmanager "hanging run: process $pr_p ($(tr '\0' ' ' 2>/dev/null < /proc/$pr_p/cmdline | cut -c1-70)) older than ${pr_max}s killed"
        kill -9 "$pr_p" 2>/dev/null
    done
    return 0
}

# =====================================================================
#  Custom entries: single IPs / CIDR ranges and domains
#  File /jffs/scripts/custom_list.txt, one entry per line:  C<n>:TARGET:SOURCES:ip|dom:VALUE
#  IP / CIDR: part of the marking set of its target (like the subnets of an ASN).
#  Domain: dnsmasq fills an ipset (one per target / source group) with the addresses it resolves for the domain
#  and all its subdomains; that set is NOT rebuilt by "apply", so what was learned stays.
#  Learned addresses expire after CU_TIMEOUT (7 days) unless they are looked up again (dnsmasq adds them anew,
#  which starts the time again), and they are saved (USB device, else /jffs at most every 6 h, and at shutdown)
#  and put back at boot, so routing is right again before the devices look the names up.
#  Every entry also has its own set ASNC_<id> (IP: the range, domain: the addresses learned for just this domain).
#  It does not route anything - it is used for the traffic statistics and the "learned" numbers per entry.
# =====================================================================
CUSTOM_FILE="/jffs/scripts/custom_list.txt"
DNSMASQ_ADD="/jffs/configs/dnsmasq.conf.add"
CU_BEGIN="# ASNmanager domains begin"
CU_END="# ASNmanager domains end"
CU_GROUPS="/tmp/asnmanager-domgroups.txt"      # RAM: "target|sources <TAB> ipset <TAB> domains"
CU_STATUS="/tmp/asnmanager-custom.status"      # RAM: "id <TAB> ok|down"

cu_is_cidr() {
    cic_ip=${1%%/*}; cic_p=32
    case "$1" in */*) cic_p=${1#*/} ;; esac
    is_valid_ip "$cic_ip" || return 1
    case "$cic_p" in ''|*[!0-9]*) return 1 ;; esac
    [ "$cic_p" -ge 8 ] && [ "$cic_p" -le 32 ]          # /0 ... /7 would send half the internet
}
cu_norm_domain() {
    cnd=$(echo "$1" | tr 'A-Z' 'a-z' | sed -E 's/^\*\.//; s/^\.//; s/\.$//')
    echo "$cnd" | grep -qE '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]{0,61}$' && echo "$cnd"
}
# what is this token?  prints "asn 15169" | "ip 1.2.3.0/24" | "dom example.com"
cu_kind() {
    if cuk=$(norm_asn "$1"); then echo "asn $cuk"; return 0; fi
    if cu_is_cidr "$1"; then cuk="$1"; case "$cuk" in */*) ;; *) cuk="$cuk/32" ;; esac; echo "ip $cuk"; return 0; fi
    if cuk=$(cu_norm_domain "$1") && [ -n "$cuk" ]; then echo "dom $cuk"; return 0; fi
    return 1
}
cu_has() { grep -q "^$1:" "$CUSTOM_FILE" 2>/dev/null; }
# ids are never given out twice (the traffic statistics keep their numbers under the id): high-water mark in .seq
cu_next_id() {
    cnx=$({ sed -n 's/^C\([0-9][0-9]*\):.*/\1/p' "$CUSTOM_FILE"; sed -n 's/^C|C\([0-9][0-9]*\):.*/\1/p' "$OFF_FILE"; } 2>/dev/null | sort -n | tail -n 1)
    cnq=$(cat "$CUSTOM_FILE.seq" 2>/dev/null); case "$cnq" in ''|*[!0-9]*) cnq=0 ;; esac
    [ "${cnx:-0}" -gt "$cnq" ] && cnq=${cnx:-0}
    cnq=$((cnq + 1)); echo "$cnq" > "$CUSTOM_FILE.seq"
    echo "C$cnq"
}
# cu_save KIND TARGET SOURCES VALUE -> prints the id; the same kind + value is replaced
cu_save() {
    [ -f "$CUSTOM_FILE" ] || : > "$CUSTOM_FILE"
    awk -F: -v k="$1" -v v="$4" '!($4 == k && $5 == v)' "$CUSTOM_FILE" > "$CUSTOM_FILE.new" && mv -f "$CUSTOM_FILE.new" "$CUSTOM_FILE"
    # added again while a switched-off copy is kept: the new one counts
    [ -s "$OFF_FILE" ] && awk -F: -v k="$1" -v v="$4" '!($1 ~ /^C\|/ && $4 == k && $5 == v)' "$OFF_FILE" > "$OFF_FILE.new" && mv -f "$OFF_FILE.new" "$OFF_FILE"
    cus_id=$(cu_next_id)
    echo "${cus_id}:$2:$3:$1:$4" >> "$CUSTOM_FILE"
    echo "$cus_id"
}
# text for an id, e.g. "ip 1.2.3.0/24" / "domain *.example.com"
cu_label() {
    awk -F: -v id="$1" '$1 == id { printf "%s", ($4 == "dom" ? "domain *." $5 : "ip " $5) }' "$CUSTOM_FILE" 2>/dev/null
}

cu_list() {
    [ -s "$CUSTOM_FILE" ] || { echo "No custom entries (IP/CIDR or domains)."; return 0; }
    while IFS=: read -r cl_id cl_d cl_s cl_k cl_v; do
        [ -n "$cl_id" ] || continue
        cl_x=""; [ "$cl_k" = "dom" ] && cl_x="  ($(cu_learned "$cl_id" "$cl_d" "$cl_s") learned)"
        cl_nt=$(note_of "$cl_k:$cl_v"); [ -n "$cl_nt" ] && cl_x="$cl_x  # $cl_nt"
        [ "$cl_k" = "dom" ] && cl_v="*.${cl_v}"
        printf "%-5s %-6s -> %-6s %s\n" "$cl_id" "$cl_k" "$cl_d" "$cl_v${cl_s:+  [Src: $cl_s]}$cl_x"
    done < "$CUSTOM_FILE"
}
cu_print_section() {
    [ -s "$CUSTOM_FILE" ] || return 0
    echo -e "${YELLOW}--- Custom entries (IP/CIDR, domains) ---${NC}"
    echo -e "${CYAN}ID    TYPE   -> TARGET  VALUE${NC}"
    echo "--------------------------------------------------------"
    cu_list
    echo ""
}

# CLI: custom list | apply | early | purge
cli_custom() {
    case "$1" in
        apply)  cu_apply ;;
        early)  cu_apply_dom ;;
        purge)  cu_purge ;;
        learned) cu_learned_report "$2" ;;
        save)   cu_learned_save force ;;
        list|"") cu_list ;;
        *)      echo "Usage: custom list | learned [ID] | save | apply | early | purge" ;;
    esac
}

# import <replace|merge> <DEST:SRC:KIND:VALUE>[;...]   (used by restore / WebUI)
cli_cimport() {
    cim_mode="$1"; [ $# -gt 0 ] && shift
    case "$cim_mode" in replace|merge) ;; *) echo "Mode must be replace or merge"; return 1 ;; esac
    [ "$cim_mode" = "replace" ] && : > "$CUSTOM_FILE"
    cim_n=0; cim_bad=0; cim_added=""
    for cim_e in $(echo "$*" | tr ';' ' '); do
        cim_d=$(echo "$cim_e" | cut -d: -f1); cim_s=$(echo "$cim_e" | cut -d: -f2); cim_k=$(echo "$cim_e" | cut -d: -f3); cim_v=$(echo "$cim_e" | cut -d: -f4)
        cim_d=$(norm_dest "$cim_d") || { cim_bad=$((cim_bad + 1)); continue; }
        cim_s=$(norm_src "$cim_s"); is_valid_src "$cim_s" || { cim_bad=$((cim_bad + 1)); continue; }
        case "$cim_k" in
            ip)  cu_is_cidr "$cim_v" || { cim_bad=$((cim_bad + 1)); continue; }; case "$cim_v" in */*) ;; *) cim_v="$cim_v/32" ;; esac ;;
            dom) cim_v=$(cu_norm_domain "$cim_v") || { cim_bad=$((cim_bad + 1)); continue; } ;;
            *)   cim_bad=$((cim_bad + 1)); continue ;;
        esac
        cim_id=$(cu_save "$cim_k" "$cim_d" "$cim_s" "$cim_v")
        cim_n=$((cim_n + 1)); cim_added="$cim_added $cim_id"
    done
    mark_pending $cim_added
    cim_skip=""; [ $cim_bad -gt 0 ] && cim_skip=", $cim_bad invalid entries skipped"
    echo "Imported $cim_n custom entry(ies) (${cim_mode})${cim_skip}. Apply rules to activate."
}

# ---------------- applying: routing rule + table of a target, marking rules, sets ----------------
# Each VPN target has its own table (211 = WGC1, ...) with one route "default dev <vpn interface>". When the VPN
# client is stopped, the kernel removes that route; after the restart the table stays empty and the marked traffic
# falls through to the main table (WAN). Put the route back for every target that has a rule and is up again.
rt_heal() {
    rh_rules=$(ip rule show 2>/dev/null)
    for rh_t in OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
        rh_i=$(get_target_info "$rh_t"); rh_tab=${rh_i%% *}; rh_m=$(echo "$rh_i" | cut -d' ' -f2)
        echo "$rh_rules" | grep -q "fwmark ${rh_m}/${MARK_MASK} " || continue
        check_iface_up "$rh_t" >/dev/null 2>&1 || continue
        rh_dev=$(get_ifname "$rh_t"); [ -n "$rh_dev" ] || continue
        ip route show table "$rh_tab" 2>/dev/null | grep -q '^default' && continue
        ip route add default dev "$rh_dev" table "$rh_tab" 2>/dev/null &&
            logger -t ASNmanager "Routing: route of $rh_t (table $rh_tab, $rh_dev) was missing - VPN client restarted? Added again"
    done
    rt_wan2_table "$rh_rules"
    ks_sync
    ex_sync
    dl_sync
    lg_sync
    vw_hook_sync
}

# WAN2 (Dual-WAN): an own table with the gateway of the second WAN (the main table only knows the first one), and its
# reverse path filter loose - the answers come in on that interface while the main route points to WAN1
# Only when a routing rule uses the mark of WAN2 (an entry or a device line) and WAN2 is up. $1 = ip rule list (optional)
rt_wan2_table() {
    w2_rules=${1:-$(ip rule show 2>/dev/null)}
    w2_i=$(get_target_info WAN2); w2_tab=${w2_i%% *}; w2_m=$(echo "$w2_i" | cut -d' ' -f2)
    if echo "$w2_rules" | grep -q "fwmark ${w2_m}/${MARK_MASK} " && check_iface_up WAN2 >/dev/null 2>&1; then
        w2_dev=$(nvram get wan1_gw_ifname 2>/dev/null); [ -n "$w2_dev" ] || w2_dev=$(nvram get wan1_ifname 2>/dev/null)
        w2_gw=$(nvram get wan1_gateway 2>/dev/null)
        case "$w2_gw" in ''|0.0.0.0) w2_want="default dev $w2_dev" ;; *) w2_want="default via $w2_gw dev $w2_dev" ;; esac
        if [ -n "$w2_dev" ] && ! ip route show table "$w2_tab" 2>/dev/null | grep -q "^$w2_want"; then
            ip route flush table "$w2_tab" 2>/dev/null
            ip route add $w2_want table "$w2_tab" 2>/dev/null && logger -t ASNmanager "Routing: WAN2 table $w2_tab set to: $w2_want"
        fi
        w2_rp=/proc/sys/net/ipv4/conf/$w2_dev/rp_filter
        if [ -n "$w2_dev" ] && [ "$(cat "$w2_rp" 2>/dev/null)" = "1" ]; then
            echo 2 > "$w2_rp" 2>/dev/null && logger -t ASNmanager "Routing: reverse path filter of $w2_dev (WAN2) set to loose - answers of the WAN2 entries come in there"
        fi
    fi
    return 0
}

cu_usable() {
    check_iface_up "$1" >/dev/null 2>&1 && return 0
    grep -q "^${1}=" "$FO_CONF" 2>/dev/null && return 0
    case "$1" in OVPN*|WGC*) [ -f "$ADDON_DIR/killswitch" ] ;; *) return 1 ;; esac      # kill switch: the rules block it
}
cu_fw() { cf=$(get_target_info "$1" | cut -d' ' -f2); echo "${cf}/${MARK_MASK}"; }

# Excluded devices / networks (e.g. a guest network): ASN Manager leaves them alone - none of its entries applies to them,
# they take their normal way (VPN Director / WAN). One rule per address at the very top of mangle PREROUTING gives
# their packets the mark 0x0f00 (no target uses it); every marking rule of ASN Manager only marks packets without a
# mark in its field, so none of them matches any more. Kept at the top after every build (rules are inserted at 1).
EX_FILE="/jffs/addons/asnmanager/exclude"      # (ADDON_DIR is set further down in the script)
EX_MARK=0x0f00
ex_list() { grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(/[0-9]+)?$' "$EX_FILE" 2>/dev/null; }
ex_has() { ex_list | awk -v i="$1" '
    function n(s,  a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
    { split($0, p, "/"); l = (p[2] == "") ? 32 : p[2]; z = 2 ^ (32 - l); if (int(n(p[1]) / z) == int(n(i) / z)) { print; f = 1; exit } }
    END { exit !f }'; }
ex_sync() {
    ex_n=$(ex_list | grep -c .)
    ex_cur=$(iptables -t mangle -S PREROUTING 2>/dev/null | grep -c -- "--set-xmark 0xf00/0xff00")
    if [ "$ex_n" -eq 0 ] || sm_on; then
        [ "$ex_cur" -eq 0 ] && return 0
        ex_clear; return 0
    fi
    # already in place: exactly these rules, all at the top
    if [ "$ex_cur" -eq "$ex_n" ] && [ "$(iptables -t mangle -S PREROUTING 2>/dev/null | sed -n "2,$((ex_n + 1))p" | grep -c -- "--set-xmark 0xf00/0xff00")" -eq "$ex_n" ]; then return 0; fi
    ex_clear
    ex_list | while read -r ex_a; do
        iptables -t mangle -I PREROUTING 1 -s "$ex_a" -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$EX_MARK/$MARK_MASK" 2>/dev/null
    done
    return 0
}
ex_clear() {
    iptables -t mangle -S PREROUTING 2>/dev/null | grep -- "--set-xmark 0xf00/0xff00" | sed 's/^-A /-D /' | while read -r ex_r; do iptables -t mangle $ex_r 2>/dev/null; done
}
# $1 = "ip,cidr,..." or "none"
ex_set() {
    ex_new=""; ex_bad=""
    for ex_a in $(echo "$1" | tr ',;' '  '); do
        [ "$ex_a" = "none" ] && continue
        if cu_is_cidr "$ex_a" || { is_valid_ip "${ex_a%%/*}" && [ "${ex_a#*/}" = "$ex_a" ]; }; then
            case " $ex_new " in *" $ex_a "*) ;; *) ex_new="$ex_new $ex_a" ;; esac
        else ex_bad="$ex_bad $ex_a"; fi
    done
    [ -n "$ex_bad" ] && echo "Not an IP address / network (skipped):$ex_bad"
    mkdir -p "$ADDON_DIR"
    if [ -n "$ex_new" ]; then
        for ex_a in $ex_new; do echo "$ex_a"; done > "$EX_FILE" || { echo "Could not write $EX_FILE - nothing changed."; return 1; }
    else rm -f "$EX_FILE"; fi
    ex_sync
    if [ -n "$ex_new" ]; then echo "Excluded devices / networks:$ex_new - ASN Manager leaves them alone."
    else echo "No excluded devices."; fi
    return 0
}
# ---------- device lines (v3.10.0) ----------
# The whole traffic of a device that no entry catches leaves via one chosen line (e.g. a PC via WAN2, a TV via a VPN).
# One rule per device at the END of mangle PREROUTING: the entries (IP / domain / ASN) sit above it and still win, an
# excluded device (top) is not touched. It sets the mark of the line, so the routing rule of the line, its failover chain
# and the kill switch apply to it like to an entry. Its routing rule comes before the VPN Director: it wins over its rule.
# DNS per device follows an active device line (its lookups take the way of its traffic).
# (shell variables are global: every function here uses its own prefix - dlm_ dls_ dly_ dlc_ dlk_ dlx_ dlv_ dlj_)
DL_FILE="/jffs/addons/asnmanager/devlines"      # "<IP|network> <TARGET>" per line
dl_list() { awk 'NF == 2 && $1 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(\/[0-9]+)?$/ && $2 ~ /^(WAN1|WAN2|OVPN[1-5]|WGC[1-5])$/' "$DL_FILE" 2>/dev/null; }
# device IP -> "<line address> <TARGET>" of the most exact line that holds it (a single device before a network)
dl_of() {
    dl_list | awk -v i="$1" '
        function n(s,  a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
        { split($1, p, "/"); l = (p[2] == "") ? 32 : p[2] + 0; z = 2 ^ (32 - l); if (int(n(p[1]) / z) == int(n(i) / z) && l > bl) { bl = l; b = $0 } }
        END { if (b != "") print b }'
}
dl_target_of() { dl_of "$1" | awk '{ print $2 }'; }
# the mark of the device line of a device, only while its rule is in place (empty = no line / not active)
dl_mark_of() {
    dlm_l=$(dl_of "$1"); [ -n "$dlm_l" ] || return 0
    dlm_a=${dlm_l%% *}; case "$dlm_a" in */*) ;; *) dlm_a="$dlm_a/32" ;; esac
    dl_rules_now | awk -v a="$dlm_a" '{ for (i = 1; i <= NF; i++) { if ($i == "-s") s = $(i + 1); if ($i == "--set-xmark") m = $(i + 1) } if (s == a) { sub(/\/.*/, "", m); print m; exit } }'
}
# the device-line rules in mangle PREROUTING (iptables -S form): a source, no set, the mark of a target
dl_rules_now() {
    iptables -t mangle -S PREROUTING 2>/dev/null | awk '/ -s / && / --mark 0x0\/0xff00 / && / --set-xmark 0x[0-9a-f]+00\/0xff00/ && !/match-set/ && !/--set-xmark 0xf00\//'
}
# state: active (rule in place) | down (line down, no failover / kill switch: normal way) | excluded | off (safemode)
dl_state() {
    sm_on && { echo off; return 0; }
    ex_has "${1%%/*}" >/dev/null && { echo excluded; return 0; }
    dls_a=$1; case "$dls_a" in */*) ;; *) dls_a="$dls_a/32" ;; esac
    dl_rules_now | grep -q -- "-s $dls_a " && { echo active; return 0; }
    echo down
}
# VPN Director: the line of the first enabled rule that holds the device (empty = none)
dl_vd_of() {
    cat /jffs/openvpn/vpndirector_rulelist 2>/dev/null | tr '<' '\n' | awk -F'>' -v ip="$1" '
        function n(s,  a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
        function inc(c,  p, len, sz, b) { split(c, p, "/"); len = (p[2] == "" ? 32 : p[2]); sz = 2 ^ (32 - len); b = int(n(p[1]) / sz) * sz; return n(ip) >= b && n(ip) < b + sz }
        NF >= 5 && $1 == "1" && $3 != "" && inc($3) { print toupper($5); exit }'
}
dl_sync() {
    dly_w=/tmp/asnmanager-dl.want; dly_chg=""
    if sm_on; then : > "$dly_w"
    else
        # the most exact address first (the first rule that matches wins)
        dl_list | awk '{ split($1, p, "/"); print ((p[2] == "") ? 32 : p[2]), $0 }' | sort -k1,1nr | cut -d' ' -f2- | while read -r dly_a dly_t; do
            ex_has "${dly_a%%/*}" >/dev/null && continue        # excluded: ASN Manager leaves it alone
            cu_usable "$dly_t" || continue                      # line down, no failover / kill switch: normal way
            dly_m=$(get_target_info "$dly_t" | cut -d' ' -f2); [ -n "$dly_m" ] || continue
            case "$dly_a" in */*) ;; *) dly_a="$dly_a/32" ;; esac
            echo "-A PREROUTING -s $dly_a -m mark --mark 0x0/0xff00 -j MARK --set-xmark $dly_m/0xff00"
        done > "$dly_w"
    fi
    dly_cur=$(dl_rules_now); dly_n=$(grep -c . "$dly_w")
    # in place: exactly these rules, in this order, at the end of the chain
    if [ "$dly_cur" = "$(cat "$dly_w")" ] && { [ "$dly_n" -eq 0 ] || [ "$(iptables -t mangle -S PREROUTING 2>/dev/null | tail -n "$dly_n")" = "$(cat "$dly_w")" ]; }; then
        :
    else
        [ "$dly_cur" = "$(cat "$dly_w")" ] || dly_chg=1
        dl_clear
        while read -r dly_r; do iptables -t mangle $dly_r 2>/dev/null; done < "$dly_w"
    fi
    # routing rule (and route) of every line in use - like for an entry
    for dly_m in $(sed -n 's/.* --set-xmark \(0x[0-9a-f]*\)\/0xff00$/\1/p' "$dly_w" | sort -u); do
        dly_tt=$(dg_target_of_mark "$dly_m")
        cu_route "$dly_tt"
        [ "$dly_tt" = "WAN2" ] && rt_wan2_table
    done
    rm -f "$dly_w"
    # the lines changed: DNS per device follows them
    if [ -n "$dly_chg" ] && dnsd_on && [ -z "$DL_NODNS" ]; then DL_NODNS=1; dnsf_sync >/dev/null 2>&1; DL_NODNS=""; DL_DNS_DONE=1; fi
    return 0
}
dl_clear() {
    dl_rules_now | sed 's/^-A /-D /' | while read -r dlc_r; do iptables -t mangle $dlc_r 2>/dev/null; done
}
# open connections of a device to the internet: closed, so it opens them again on its new line at once. The ones to the
# router and the LAN (SSH, this page) stay.
dl_ct_close() {
    dlk_ct=""; for dlk_x in /usr/sbin/conntrack /sbin/conntrack /usr/bin/conntrack /opt/sbin/conntrack; do [ -x "$dlk_x" ] && { dlk_ct=$dlk_x; break; }; done
    [ -n "$dlk_ct" ] && [ -r "${DL_CT:-/proc/net/nf_conntrack}" ] || return 0
    case "$1" in */*) return 0 ;; esac                  # a whole network: its devices switch with their next connections
    dlk_c=0
    for dlk_d in $(awk -v ip="$1" '{ s = ""; d = ""
            for (i = 1; i <= NF; i++) { if ($i ~ /^src=/ && s == "") s = substr($i, 5); else if ($i ~ /^dst=/ && d == "") d = substr($i, 5) }
            if (s == ip && d !~ /^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|127\.|169\.254\.|22[4-9]\.|2[3-5][0-9]\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.)/) print d }' \
            "${DL_CT:-/proc/net/nf_conntrack}" 2>/dev/null | sort -u | head -n 300); do
        dlk_r=$("$dlk_ct" -D -s "$1" -d "$dlk_d" 2>&1 | sed -n 's/.* \([0-9][0-9]*\) flow entries have been deleted.*/\1/p')
        dlk_c=$((dlk_c + ${dlk_r:-0}))
    done
    [ "$dlk_c" -gt 0 ] && echo "   $1: $dlk_c open connection(s) to the internet closed - the device opens them again on its new line (the ones to the router stay)."
    return 0
}
# $1 = "IP=TARGET,network=TARGET,..." or "none"
dl_set() {
    dlx_new=/tmp/asnmanager-dl.new; : > "$dlx_new"; dlx_bad=""
    for dlx_p in $(echo "$1" | tr ',; ' '   '); do
        [ "$dlx_p" = "none" ] && continue
        dlx_a=${dlx_p%%=*}; dlx_t=${dlx_p#*=}
        if [ "$dlx_p" != "$dlx_a" ] && { is_valid_ip "$dlx_a" || cu_is_cidr "$dlx_a"; } && dlx_t=$(norm_dest "$dlx_t"); then
            echo "$dlx_a $dlx_t" >> "$dlx_new"
        else dlx_bad="$dlx_bad $dlx_p"; fi
    done
    if [ -n "$dlx_bad" ]; then
        echo "Not \"device=line\":$dlx_bad   (lines: $VALID_DESTS) - nothing changed."
        rm -f "$dlx_new"; return 1
    fi
    # one line per device - the last one given wins
    awk '{ a[$1] = $2; if (!($1 in o)) { o[$1] = ++n; k[n] = $1 } } END { for (i = 1; i <= n; i++) print k[i], a[k[i]] }' "$dlx_new" > "$dlx_new.u"
    dlx_old=/tmp/asnmanager-dl.old; dl_list > "$dlx_old"
    mkdir -p "$ADDON_DIR"
    if [ -s "$dlx_new.u" ]; then cp "$dlx_new.u" "$DL_FILE" || { echo "Could not write $DL_FILE - nothing changed."; rm -f "$dlx_new" "$dlx_new.u" "$dlx_old"; return 1; }
    else rm -f "$DL_FILE"; fi
    nv_refresh
    DL_DNS_DONE=""
    dl_sync
    if [ -s "$DL_FILE" ]; then
        echo "Device lines - the traffic of these devices that no entry catches leaves via:"
        dl_list | while read -r dlx_a dlx_t; do
            dlx_s=$(dl_state "$dlx_a"); dlx_nm=$(dg_devname "${dlx_a%%/*}")
            case "$dlx_s" in
                active)   dlx_x="" ;;
                excluded) dlx_x="   [excluded - ASN Manager leaves it alone]" ;;
                off)      dlx_x="   [safemode - rules are out]" ;;
                *)        dlx_x="   [$dlx_t is down - normal way until it is up; a fallback: failover set $dlx_t <line>]" ;;
            esac
            echo "   $dlx_a${dlx_nm:+ ($dlx_nm)} -> $dlx_t$dlx_x"
            dlx_vd=$(dl_vd_of "${dlx_a%%/*}")
            [ -n "$dlx_vd" ] && [ "$dlx_vd" != "$dlx_t" ] && echo "      it is in the VPN Director (-> $dlx_vd): the device line wins; its VPN Director rule applies again when the line is removed."
        done
    else echo "No device lines - every device takes its normal way (VPN Director / WAN)."; fi
    [ -n "$DL_DNS_DONE" ] && echo "DNS per device follows the device lines (AdGuard Home clients updated)."
    # devices whose line changed: their open connections to the internet are closed
    dl_list > "$dlx_new"
    awk 'FILENAME == ARGV[1] { o[$1] = $2; next } { n[$1] = $2 } END { for (a in o) if (o[a] != n[a]) print a; for (a in n) if (!(a in o)) print a }' "$dlx_old" "$dlx_new" | sort -u |
        while read -r dlx_c; do dl_ct_close "$dlx_c"; done
    rm -f "$dlx_new" "$dlx_new.u" "$dlx_old"
    return 0
}
# devline list | set <IP|network> <TARGET> | del <IP|network> | none
cli_devline() {
    case "$1" in
        ""|list)
            if dl_list | grep -q .; then
                nv_refresh
                dl_list | while read -r dlv_a dlv_t; do
                    dlv_s=$(dl_state "$dlv_a"); dlv_n=$(dg_devname "${dlv_a%%/*}")
                    printf '%-18s %-20s -> %-6s [%s]\n' "$dlv_a" "$(echo "${dlv_n:--}" | cut -c1-20)" "$dlv_t" "$dlv_s"
                done
            else echo "No device lines."; fi ;;
        set)
            [ -n "$2" ] && [ -n "$3" ] || { echo "Usage: devline set <IP|network> <TARGET>"; return 1; }
            dl_set "$(dl_list | awk -v a="$2" '$1 != a { printf "%s=%s,", $1, $2 }')$2=$3" ;;
        del|remove)
            [ -n "$2" ] || { echo "Usage: devline del <IP|network>"; return 1; }
            dl_list | awk -v a="$2" '$1 == a { f = 1 } END { exit !f }' || { echo "No device line for $2."; return 1; }
            dlv_l=$(dl_list | awk -v a="$2" '$1 != a { printf "%s%s=%s", (n++ ? "," : ""), $1, $2 }')
            dl_set "${dlv_l:-none}" ;;
        none|clear) dl_set none ;;
        *) echo "Usage: devline list | set <IP|network> <TARGET> | del <IP|network> | none"; return 1 ;;
    esac
}
dl_json() {
    dl_list | while read -r dlj_a dlj_t; do printf '{"a":"%s","t":"%s","s":"%s"}\n' "$dlj_a" "$dlj_t" "$(dl_state "$dlj_a")"; done | awk '{ printf "%s%s", (NR > 1 ? "," : ""), $0 }'
}

# ---------- LAN guard (v3.10.0) ----------
# The router always reaches its own networks (LAN, guest networks, VPN server) through the main table: one routing rule
# per network at prio 89, before the marks of ASN Manager, the VPN Director and its kill switch. A VPN client that is
# down (kill switch) or the router in the VPN Director can then never lock the router out of its LAN. Only added, never
# removed (rules the user set the same way stay as they are). "languard off" stops adding them.
LG_PRIO=89
LG_OFF="/jffs/addons/asnmanager/languard_off"
lg_on() { [ ! -f "$LG_OFF" ]; }
lg_nets() {
    ip -4 route show table main 2>/dev/null | awk '$1 ~ /^[0-9.]+\/[0-9]+$/ && $2 == "dev" && $3 ~ /^(br[0-9]+|wl[0-9]+\.[0-9]+|wgs[0-9]+|tun2[0-9])$/ && / scope link/ && $1 !~ /^(22[4-9]|23[0-9]|169\.254)\./ { print $1 }' | sort -u      # (no multicast / link-local route)
}
lg_sync() {
    lg_on || return 0
    lg_have=$(ip rule show 2>/dev/null | awk -v p="${LG_PRIO}:" '$1 == p')
    # 3.10.0 test 2 also took the multicast route of the LAN (239.0.0.0/8) - that rule of ASN Manager goes again
    for lg_m in $(echo "$lg_have" | sed -n 's/.* to \(2[23][0-9]\.[0-9.]*\/[0-9]*\) lookup main.*/\1/p'); do ip rule del to "$lg_m" lookup main prio "$LG_PRIO" 2>/dev/null; done
    for lg_n in $(lg_nets); do
        echo "$lg_have" | grep -q "to $lg_n lookup main" || ip rule add to "$lg_n" lookup main prio "$LG_PRIO" 2>/dev/null
    done
    return 0
}
cli_languard() {
    case "$1" in
        on)  rm -f "$LG_OFF"; lg_sync; echo "LAN guard: on - the router always reaches its own networks (rules at prio $LG_PRIO): $(lg_nets | tr '\n' ' ')" ;;
        off) mkdir -p "$ADDON_DIR"; : > "$LG_OFF"; echo "LAN guard: off - no new rules are added (the ones in place stay until the next reboot)." ;;
        ""|status) echo "LAN guard: $(lg_on && echo on || echo off)   networks: $(lg_nets | tr '\n' ' ')"
             echo "rules at prio $LG_PRIO: $(ip rule show 2>/dev/null | awk -v p="${LG_PRIO}:" '$1 == p' | grep -c .)" ;;
        *)   echo "Usage: languard on | off | status"; return 1 ;;
    esac
}

# ---------- VPN watcher after WAN events (v3.10.0) ----------
# The firmware (388.12_2 and 388.13 alpha1, dual WAN load balance) stops the WireGuard clients when a WAN restarts and
# does not start them again - with the kill switch every device in the VPN Director stays offline. After a WAN event
# (wan-event: connected / disconnected / stopped) ASN Manager waits 45 s, starts the clients that are switched on but not
# running (service restart_wgc), then checks its routes, device lines and the LAN guard. One watcher per burst of events.
VW_HOOK="ASNmanager-WANwatch"
VW_OFF="/jffs/addons/asnmanager/vpnwatch_off"
WAN_EVENT="/jffs/scripts/wan-event"
vw_on() { [ ! -f "$VW_OFF" ]; }
vw_hook_sync() {
    [ -f "$SCRIPT_PATH" ] || return 0
    grep -q "# ${VW_HOOK}\$" "$WAN_EVENT" 2>/dev/null && return 0
    ensure_script "$WAN_EVENT"
    echo "$SCRIPT_PATH wanwatch \"\$1\" \"\$2\" </dev/null >/dev/null 2>&1 & # ${VW_HOOK}" >> "$WAN_EVENT"
}
vw_hook_del() { [ -f "$WAN_EVENT" ] && sed -i "/# ${VW_HOOK}\$/d" "$WAN_EVENT"; return 0; }
cli_wanwatch() {
    case "$2" in connected|disconnected|stopped) ;; *) return 0 ;; esac
    sm_on && return 0
    vw_l=/tmp/asnmanager-wanwatch.lock
    if [ -d "$vw_l" ] && [ $(( $(date +%s) - $(date -r "$vw_l" +%s 2>/dev/null || echo 0) )) -gt 300 ]; then rmdir "$vw_l" 2>/dev/null; fi
    mkdir "$vw_l" 2>/dev/null || return 0                # a watcher of the same burst is already waiting
    sleep "${VW_WAIT:-45}"
    nv_refresh
    if vw_on; then
        vw_miss=""
        for vw_n in 1 2 3 4 5; do
            [ "$(nvram get "wgc${vw_n}_enable" 2>/dev/null)" = "1" ] || continue
            ip link show "wgc$vw_n" >/dev/null 2>&1 || vw_miss="$vw_miss wgc$vw_n"
        done
        if [ -n "$vw_miss" ] && { check_iface_up WAN1 >/dev/null 2>&1 || check_iface_up WAN2 >/dev/null 2>&1; }; then
            logger -t ASNmanager "WAN event (unit $1 $2): WireGuard client(s)$vw_miss switched on but not running - started again (service restart_wgc)"
            service restart_wgc >/dev/null 2>&1
            sleep 20; nv_refresh
        fi
    fi
    rt_heal
    rmdir "$vw_l" 2>/dev/null
    return 0
}
cli_vpnwatch() {
    case "$1" in
        on)  rm -f "$VW_OFF"; vw_hook_sync; echo "VPN watcher: on - after a WAN event WireGuard clients that are switched on but not running are started again." ;;
        off) mkdir -p "$ADDON_DIR"; : > "$VW_OFF"; echo "VPN watcher: off - after a WAN event only the routes are checked." ;;
        ""|status) echo "VPN watcher: $(vw_on && echo on || echo off)   hook in $WAN_EVENT: $(grep -q "# ${VW_HOOK}\$" "$WAN_EVENT" 2>/dev/null && echo yes || echo no)" ;;
        *)   echo "Usage: vpnwatch on | off | status"; return 1 ;;
    esac
}
cu_route() {
    cr_info=$(get_target_info "$1"); [ -n "$cr_info" ] || return 1
    cr_table=$(echo "$cr_info" | cut -d' ' -f1); cr_mark=$(echo "$cr_info" | cut -d' ' -f2); cr_prio=$(echo "$cr_info" | cut -d' ' -f3)
    cr_fw="${cr_mark}/${MARK_MASK}"
    mark_old_rules_del "$cr_mark"
    ip rule show 2>/dev/null | grep -q "fwmark ${cr_fw} " || ip rule add from 0/0 fwmark "$cr_fw" table "$cr_table" prio "$cr_prio" 2>/dev/null
    case "$1" in
        OVPN*|WGC*)
            cr_dev=$(get_ifname "$1")
            [ -n "$cr_dev" ] && { ip route show table "$cr_table" 2>/dev/null | grep -q '^default' || ip route add default dev "$cr_dev" table "$cr_table" 2>/dev/null; } ;;
    esac
    return 0
}
cu_rules_del() {          # every marking rule that uses the set $1
    for cr_t in PREROUTING OUTPUT; do
        iptables -t mangle -S "$cr_t" 2>/dev/null | grep -- "match-set $1 " | sed 's/^-A /-D /' | while read -r cr_r; do iptables -t mangle $cr_r 2>/dev/null; done
    done
}
cu_rules_add() {          # SET TARGET SOURCES
    cu_rules_del "$1"
    cra_fw=$(cu_fw "$2")
    if [ -n "$3" ]; then
        iptables -t mangle -I PREROUTING 1 -s "$3" -m set --match-set "$1" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$cra_fw"
    else
        iptables -t mangle -I PREROUTING 1 -m set --match-set "$1" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$cra_fw"
        iptables -t mangle -I OUTPUT 1 -m set --match-set "$1" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$cra_fw"
    fi
}

cu_apply_ip() {
    [ -s "$CUSTOM_FILE" ] || return 0
    # every IP entry marks through its own set ASNC_<id> (not the combined set of its target): its rule sits above
    # the ASN rules, so a range wins over an ASN that contains it
    while IFS=: read -r cid cdest csrc ckind cval; do
        [ "$ckind" = "ip" ] || continue
        case "$cid" in C[0-9]*) ;; *) continue ;; esac
        ipset create "ASNC_$cid" hash:net family inet hashsize 64 maxelem 1024 2>/dev/null
        ipset flush "ASNC_$cid" 2>/dev/null; ipset add -exist "ASNC_$cid" "$cval" 2>/dev/null
        if ! cu_usable "$cdest"; then cu_rules_del "ASNC_$cid"; printf '%s\tdown\n' "$cid" >> "$CU_STATUS"; continue; fi
        cu_route "$cdest"
        cu_rules_add "ASNC_$cid" "$cdest" "$csrc"
        printf '%s\tok\n' "$cid" >> "$CU_STATUS"
    done < "$CUSTOM_FILE"
}

# dnsmasq keeps a DNS cache?  (cache-size=0 = off, e.g. when AdGuard Home answers in front of it)
cu_dnsmasq_cache_on() { ! grep -qE '^cache-size=0[[:space:]]*$' /etc/dnsmasq.conf 2>/dev/null; }

# dnsmasq.conf.add with one of our blocks put in (at its old place, so the other blocks do not move - a moved block
# looked like a change to the next writer and restarted dnsmasq a second time) or taken out ($3 empty / no file)
# dm_block <begin> <end> <file with the lines> : prints the new dnsmasq.conf.add
dm_block() {
    awk -v b="$1" -v e="$2" -v f="$3" '
        BEGIN { if (f != "") while ((getline l < f) > 0) add = add l "\n" }
        $0 == b { skip = 1; if (add != "" && !done) printf "%s\n%s%s\n", b, add, e; done = 1; next }
        skip { if ($0 == e) skip = 0; next }
        { print }
        END { if (add != "" && !done) printf "%s\n%s%s\n", b, add, e }' "${DNSMASQ_ADD}" 2>/dev/null
    [ -f "$DNSMASQ_ADD" ] || { [ -n "$3" ] && [ -s "$3" ] && { echo "$1"; cat "$3"; echo "$2"; }; }
    return 0
}

# writes (or removes) our block in dnsmasq.conf.add; dnsmasq is restarted only when the block changed.
# $2 = force: a domain set was just created. dnsmasq adds an address only when it fetches the answer from its
# upstream, not when it answers from its cache - so the cache is emptied with SIGHUP (no restart, DNS keeps
# running); with the cache off there is nothing to do. A restart is avoided where it can be: it also sets off the
# start-up of other DNS add-ons (AdGuard Home moves dnsmasq to another port, Unbound ...).
cu_dnsmasq_write() {
    cdw_new=/tmp/asnmanager-dnsmasq.new
    if [ -s "$1" ]; then dm_block "$CU_BEGIN" "$CU_END" "$1"; else dm_block "$CU_BEGIN" "$CU_END" ""; fi > "$cdw_new"
    if [ -f "$DNSMASQ_ADD" ]; then cdw_cur="$DNSMASQ_ADD"; else cdw_cur=/dev/null; fi
    if cmp -s "$cdw_new" "$cdw_cur"; then
        rm -f "$cdw_new"
        [ "$2" = "force" ] || return 0
        if ! pidof dnsmasq >/dev/null 2>&1; then
            logger -t ASNmanager "Domain routing: new domain set - dnsmasq is not running, nothing to empty"
        elif cu_dnsmasq_cache_on; then
            killall -HUP dnsmasq 2>/dev/null
            logger -t ASNmanager "Domain routing: new domain set, dnsmasq cache emptied (SIGHUP, no restart)"
        fi
        return 0
    fi
    if [ -s "$cdw_new" ]; then mkdir -p "$(dirname "$DNSMASQ_ADD")" && cp "$cdw_new" "$DNSMASQ_ADD"; else rm -f "$DNSMASQ_ADD"; fi
    rm -f "$cdw_new"
    dnsmasq_restart
    logger -t ASNmanager "Domain routing: dnsmasq configuration changed, dnsmasq restarted"
}

CU_TIMEOUT=${CU_TIMEOUT:-604800}               # learned addresses: 7 days after their last lookup
CU_SAVE_FILE="asn_manager_domains.txt"         # saved learned addresses (USB device, next to the statistics)
CU_HOOK="ASNmanager-Domains"

# a domain set (hash:ip with expiry). Prints "new" when it was just created. An old set without expiry
# (before v3.3.0) is rebuilt with its addresses kept: filled copy, swapped in (works while rules use the set)
cu_set_make() {
    # CU_SETS / CU_TSETS (all sets / sets with expiry, read once per run by cu_apply_dom_run): no ipset call per entry
    if [ -n "$CU_SETS" ]; then
        case " $CU_SETS " in
            *" $1 "*) case " $CU_TSETS " in *" $1 "*) return 0 ;; esac ;;
            *) ipset create "$1" hash:ip family inet hashsize 1024 maxelem 262144 timeout "$CU_TIMEOUT" 2>/dev/null
               CU_SETS="$CU_SETS $1"; CU_TSETS="$CU_TSETS $1"; echo new; return 0 ;;
        esac
    fi
    if ! ipset list -n 2>/dev/null | grep -qx "$1"; then
        ipset create "$1" hash:ip family inet hashsize 1024 maxelem 262144 timeout "$CU_TIMEOUT" 2>/dev/null
        echo new; return 0
    fi
    ipset list -t "$1" 2>/dev/null | grep -q '^Header:.*timeout' && return 0
    csm_t="${1}_m"
    ipset destroy "$csm_t" 2>/dev/null
    ipset create "$csm_t" hash:ip family inet hashsize 1024 maxelem 262144 timeout "$CU_TIMEOUT" 2>/dev/null || return 0
    ipset list "$1" 2>/dev/null | awk '/^Members:/ { f = 1; next } f && $1 ~ /^[0-9.]+$/ { print $1 }' | \
        while read -r csm_ip; do ipset add -exist "$csm_t" "$csm_ip" 2>/dev/null; done
    ipset swap "$csm_t" "$1" 2>/dev/null
    ipset destroy "$csm_t" 2>/dev/null
    return 0
}

# where the learned addresses are kept: the USB device of the statistics (hourly) and the flash (/jffs, every
# 6 hours and at shutdown - at boot the USB device is often not mounted yet)
cu_save_usb() { csp_d=$(ts_store_dir 2>/dev/null) && [ -n "$csp_d" ] && mkdir -p "$csp_d" 2>/dev/null && echo "$csp_d/$CU_SAVE_FILE"; }
cu_save_jffs() { mkdir -p "$ADDON_DIR" 2>/dev/null && echo "$ADDON_DIR/domains.saved"; }

# save [force]: "SET IP SECONDS_LEFT" of every domain set, only when the addresses changed; force = shutdown
cu_learned_save() {
    ipset list -n 2>/dev/null | grep -qE '^ASN[DC]_' || return 0
    cls_tmp=/tmp/asnmanager-domains.save
    for cls_s in $(ipset list -n 2>/dev/null | grep -E '^ASN[DC]_' | grep -v '_m$'); do
        ipset list "$cls_s" 2>/dev/null | awk -v s="$cls_s" '/^Members:/ { f = 1; next }
            f && $1 ~ /^[0-9.]+$/ { t = 0; for (i = 2; i < NF; i++) if ($i == "timeout") t = $(i + 1); print s, $1, t }'
    done > "$cls_tmp"
    [ -s "$cls_tmp" ] || { rm -f "$cls_tmp"; return 0; }
    for cls_f in $(cu_save_usb) $(cu_save_jffs); do
        if [ "$1" != "force" ] && [ -f "$cls_f" ]; then
            cls_age=$(( $(date +%s) - $(date -r "$cls_f" +%s 2>/dev/null || echo 0) ))
            cls_min=3600; case "$cls_f" in /jffs/*) cls_min=21600 ;; esac
            [ "$cls_age" -lt "$cls_min" ] && continue
            [ "$(cut -d' ' -f1,2 "$cls_tmp" | sort)" = "$(cut -d' ' -f1,2 "$cls_f" 2>/dev/null | sort)" ] && continue
        fi
        cp -f "$cls_tmp" "$cls_f.new" 2>/dev/null && mv -f "$cls_f.new" "$cls_f"
    done
    rm -f "$cls_tmp"
}

# put the saved addresses back into the sets that were just created ($@); the remaining time counts on
cu_learned_restore() {
    [ $# -gt 0 ] || return 0
    clr_f=""
    for clr_c in $(cu_save_usb) $(cu_save_jffs); do      # the newer of the two copies
        [ -s "$clr_c" ] || continue
        if [ -z "$clr_f" ] || [ "$(date -r "$clr_c" +%s 2>/dev/null || echo 0)" -gt "$(date -r "$clr_f" +%s 2>/dev/null || echo 0)" ]; then clr_f=$clr_c; fi
    done
    [ -n "$clr_f" ] || return 0
    clr_n=0
    for clr_s in "$@"; do
        awk -v s="$clr_s" -v max="$CU_TIMEOUT" '$1 == s && $2 ~ /^[0-9.]+$/ { t = $3 + 0; if (t <= 0 || t > max) t = max; print $2, t }' "$clr_f" | \
            while read -r clr_ip clr_t; do ipset add -exist "$clr_s" "$clr_ip" timeout "$clr_t" 2>/dev/null; done
        clr_n=$((clr_n + 1))
    done
    logger -t ASNmanager "Domain routing: saved addresses put back into $clr_n new set(s)"
}

# shutdown hook (services-stop): save the learned addresses; only while there are domain entries
cu_hook_sync() {
    if [ -n "$1" ]; then
        ensure_script /jffs/scripts/services-stop
        grep -q "# ${CU_HOOK}\$" /jffs/scripts/services-stop 2>/dev/null || \
            echo "$SCRIPT_PATH custom save >/dev/null 2>&1 # ${CU_HOOK}" >> /jffs/scripts/services-stop
    elif [ -f /jffs/scripts/services-stop ]; then
        sed -i "/# ${CU_HOOK}\$/d" /jffs/scripts/services-stop
    fi
    return 0
}

# one at a time: two runs at once (e.g. the nightly WAN reconnect starts firewall and VPN clients again while the
# check runs) shared their work files - one saw half a list and took the addresses of many entries out of their sets
CU_LOCK=/tmp/asnmanager-cu.lock
# ASNM_TIME=1 ASNmanager.sh apply: how long each step of an Apply takes
tmark() {
    [ -n "$ASNM_TIME" ] || return 0
    tm_n=$(cut -d' ' -f1 /proc/uptime); [ -n "$TM_LAST" ] || TM_LAST=$tm_n
    if [ -n "$ASNM_TIME_LOG" ]; then echo "$tm_n   . $1" >> /tmp/asnmanager-time.log; TM_LAST=$tm_n; return 0; fi
    awk -v a="$tm_n" -v b="$TM_LAST" -v l="$1" 'BEGIN { printf "[time] %6.2f s  %s\n", a - b, l }'
    TM_LAST=$tm_n
}
cu_apply_dom() {
    sm_on && return 0
    cl_i=0
    while ! mkdir "$CU_LOCK" 2>/dev/null; do
        if [ -n "$(find "$CU_LOCK" -maxdepth 0 -mmin +5 2>/dev/null)" ]; then rm -rf "$CU_LOCK"; continue; fi
        cl_i=$((cl_i + 1)); [ $cl_i -ge 120 ] && { logger -t ASNmanager "Domain routing: another run did not finish - skipped"; return 1; }
        sleep 1
    done
    cu_apply_dom_run "$@"; cl_rc=$?
    rmdir "$CU_LOCK" 2>/dev/null
    ex_sync
    dl_sync
    tmark "excluded devices, device lines"
    return $cl_rc
}
cu_apply_dom_run() {
    tmark "domain entries: start"
    CU_SETS=$(ipset list -n 2>/dev/null | tr '\n' ' ')
    CU_TSETS=$(ipset list -t 2>/dev/null | awk '/^Name:/ { n = $2 } /^Header:.*timeout/ { print n }' | tr '\n' ' ')
    [ -n "$CU_SETS" ] || CU_SETS=" "
    cad_hk=""
    : > "$CU_GROUPS.raw.$$"; : > /tmp/asnmanager-dnsmasq.$$; : > /tmp/asnmanager-seed.$$; cad_new=""; cad_fresh=""
    if [ -s "$CUSTOM_FILE" ]; then
        while IFS=: read -r cid cdest csrc ckind cval; do
            [ "$ckind" = "dom" ] || continue
            case "$cid" in C[0-9]*) ;; *) continue ;; esac
            cad_key="${cdest}|${csrc}"
            case "$cad_hk" in
                *"<$cad_key>="*) cad_h=${cad_hk#*"<$cad_key>="}; cad_h=${cad_h%%;*} ;;
                *) cad_h=$(echo "$cad_key" | md5sum | cut -c1-6); cad_hk="$cad_hk<$cad_key>=$cad_h;" ;;
            esac
            cad_set="ASND_${cdest}_${cad_h}"
            printf '%s\t%s\t%s\n' "$cad_key" "$cad_set" "$cval" >> "$CU_GROUPS.raw.$$"
            # one line per domain: the group set routes, the entry's own set counts what was learned for this domain
            [ "$(cu_set_make "ASNC_$cid")" = "new" ] && { cad_new=force; cad_fresh="$cad_fresh ASNC_$cid"; }
            echo "ipset=/$cval/$cad_set,ASNC_$cid" >> /tmp/asnmanager-dnsmasq.$$
            printf '%s\t%s\t%s\n' "$cid" "$cad_set" "$cval" >> /tmp/asnmanager-seed.$$
        done < "$CUSTOM_FILE"
    fi
    tmark "domain entries: one set per entry"
    awk -F'\t' '{ if ($1 in l) l[$1] = l[$1] " " $3; else { l[$1] = $3; s[$1] = $2 } } END { for (k in l) printf "%s\t%s\t%s\n", k, s[k], l[k] }' "$CU_GROUPS.raw.$$" > "$CU_GROUPS.new.$$"
    mv -f "$CU_GROUPS.new.$$" "$CU_GROUPS"; rm -f "$CU_GROUPS.raw.$$"
    # marking rules of every domain set go (they are added again below); sets of groups that no longer exist are destroyed
    for cad_s in $(ipset list -n 2>/dev/null | grep '^ASND_'); do
        cu_rules_del "$cad_s"
        cut -f2 "$CU_GROUPS" | grep -qx "$cad_s" || asnm_set_drop "$cad_s"
    done
    while IFS="$(printf '\t')" read -r cad_key cad_set cad_list; do
        [ -n "$cad_set" ] || continue
        cad_t=${cad_key%%|*}; cad_src=${cad_key#*|}
        [ "$(cu_set_make "$cad_set")" = "new" ] && { cad_new=force; cad_fresh="$cad_fresh $cad_set"; }
        if cu_usable "$cad_t"; then cu_route "$cad_t"; cu_rules_add "$cad_set" "$cad_t" "$cad_src"; fi
    done < "$CU_GROUPS"
    tmark "domain entries: group sets and marking rules"
    cu_learned_restore $cad_fresh
    cu_seed_known /tmp/asnmanager-seed.$$
    tmark "domain entries: learned addresses restored / seeded"
    cu_group_cleanup /tmp/asnmanager-seed.$$
    cu_group_prune /tmp/asnmanager-seed.$$
    tmark "domain entries: cleanup of old groups"
    cp -f /tmp/asnmanager-seed.$$ "$CU_IDMAP" 2>/dev/null; rm -f /tmp/asnmanager-seed.$$
    cu_dnsmasq_write /tmp/asnmanager-dnsmasq.$$ "$cad_new"
    rm -f /tmp/asnmanager-dnsmasq.$$
    tmark "domain entries: dnsmasq lines (restart when changed)"
    cu_cset_cleanup
    agh_ipset_prune
    cu_hook_sync "$(cut -f2 "$CU_GROUPS" 2>/dev/null)"
    CU_SETS=""; CU_TSETS=""
    tmark "domain entries: set cleanup, AdGuard Home ipset file, hook"
}

# A device asked for the name before the entry existed: its answer is cached on the device (and in AdGuard Home),
# so dnsmasq sees no new lookup for a while and the entry learns nothing. The suggestions by domain already know
# which addresses were looked up under which name (last 2 days): those go into the sets right away.
cu_seed_known() {         # file "id <TAB> group set <TAB> domain" [names: "address <TAB> name[,name...]", default the suggestions]
    cu_seed_lines "$1" "${2:-$TS_RT/sg_dns.txt}" | ipset -q restore -exist
    return 0
}
# the ipset lines for cu_seed_known: "add <set> <address>" (each address once per entry)
cu_seed_lines() {
    [ -s "$1" ] && [ -s "$2" ] || return 0
    # every name is checked against the domains by its suffixes (a.b.example.com, b.example.com, example.com, com),
    # the matches go into the sets with one ipset call
    awk -F'\t' 'FILENAME == ARGV[1] { n++; id[n] = $1; gs[n] = $2; if ($3 in ix) ix[$3] = ix[$3] " " n; else ix[$3] = n; next }
        $1 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ {
            m = split($2, nm, ",")
            for (j = 1; j <= m; j++) {
                x = nm[j]
                while (x != "") {
                    if (x in ix) {
                        k = split(ix[x], l, " ")
                        for (q = 1; q <= k; q++) { i = l[q]; if (!((i "|" $1) in done)) { done[i "|" $1] = 1; print "add ASNC_" id[i], $1; print "add " gs[i], $1 } }
                    }
                    p = index(x, "."); if (p == 0) break; x = substr(x, p + 1)
                }
            }
        }' "$1" "$2" 2>/dev/null | sort -u
}

# =====================================================================
#  Domain entries with another DNS server (GitHub issue #7)
#  The domain sets are filled by dnsmasq (or AdGuard Home on the router) - when the devices ask a DNS server on
#  another device, the router never sees their lookups. Two ways to fill the sets anyway (cron, every minute):
#  - external AdGuard Home: its query log is read through its API, the answers for the domain entries go into
#    the sets (the addresses the devices really got, every subdomain)
#  - lookups on a schedule: the router looks the domain entries up itself (and "www.")
# =====================================================================
DF_EXT="/jffs/addons/asnmanager/aghext.conf"          # line 1 address of its web interface, line 2 base64 of user:password (root only)
DF_RES="/jffs/addons/asnmanager/domresolve"           # minutes between the lookups (missing = off)
DF_RT="/tmp/asnmanager-df"               # RAM: ext.st, res.st, res.last, lock
DF_HOOK="ASNmanager-DomFeed"
DF_LIMIT=${DF_LIMIT:-500}                # query log lines per minute
df_ext_on() { [ -s "$DF_EXT" ]; }
df_ext_url() { sed -n 1p "$DF_EXT" 2>/dev/null; }
df_res_min() { drm_v=$(cat "$DF_RES" 2>/dev/null); case "$drm_v" in 5|10|15|30|60) echo "$drm_v" ;; *) echo 0 ;; esac; }
df_cron_sync() {
    ensure_script "$SERVICES_START" 2>/dev/null
    if df_ext_on || [ "$(df_res_min)" -gt 0 ]; then
        cru a ASN_DomFeed "* * * * * $SCRIPT_PATH domfeed run" 2>/dev/null
        grep -q "# ${DF_HOOK}\$" "$SERVICES_START" 2>/dev/null || echo "$SCRIPT_PATH domfeed cron >/dev/null 2>&1 # ${DF_HOOK}" >> "$SERVICES_START"
    else
        cru d ASN_DomFeed 2>/dev/null
        [ -f "$SERVICES_START" ] && sed -i "/# ${DF_HOOK}\$/d" "$SERVICES_START"
        rm -rf "$DF_RT"
    fi
    return 0
}
# df_api <path> <output file> [conf file]: GET on the external AdGuard Home, the HTTP code in DF_HTTP
df_api() {
    da_c=${3:-$DF_EXT}
    da_u=$(sed -n 1p "$da_c" 2>/dev/null); da_b=$(sed -n 2p "$da_c" 2>/dev/null)
    [ -n "$da_u" ] && [ -n "$da_b" ] || { DF_HTTP=nologin; return 2; }
    DF_HTTP=$(printf 'header = "Authorization: Basic %s"\n' "$da_b" | curl -sk --connect-timeout 5 -m 25 -K - -o "$2" -w '%{http_code}' "$da_u$1" 2>/dev/null)
    case "$DF_HTTP" in 2??) return 0 ;; esac
    return 1
}
df_api_why() {
    case "$DF_HTTP" in
        401|403) echo "AdGuard Home refused the login (user name or password wrong)" ;;
        000|"")  echo "no answer from $(df_ext_url 2>/dev/null)" ;;
        nologin) echo "no login saved" ;;
        *)       echo "AdGuard Home answered HTTP $DF_HTTP" ;;
    esac
}
# aghext <address> <user> <password> | <address> <base64 of user:password> | off | status
aghext_set() {
    case "$1" in
        off|"") rm -f "$DF_EXT" "$DF_RT/ext.st"; df_cron_sync; echo "External AdGuard Home removed."; return 0 ;;
        status) df_status; return 0 ;;
    esac
    ae_u=$(printf '%s' "$1" | sed 's#/*$##')
    echo "$ae_u" | grep -qE '^https?://[A-Za-z0-9._:-]+(\[[0-9A-Fa-f:]+\](:[0-9]+)?)?(/[A-Za-z0-9._~/-]*)?$' || { echo "Not saved: the address must look like http://192.168.1.5:3000"; return 1; }
    if [ $# -ge 3 ]; then ae_b=$(printf '%s:%s' "$2" "$3" | { base64 2>/dev/null || openssl base64 -A 2>/dev/null; } | tr -d '\n')
    else ae_b=$2; fi
    case "$ae_b" in ''|*[!A-Za-z0-9+/=]*) echo "Not saved: user name and password missing or invalid."; return 1 ;; esac
    mkdir -p "$ADDON_DIR" "$DF_RT"
    ( umask 077; printf '%s\n%s\n' "$ae_u" "$ae_b" > "$DF_EXT.new" ); chmod 600 "$DF_EXT.new"
    if ! df_api /control/status "$DF_RT/status.json" "$DF_EXT.new"; then
        rm -f "$DF_EXT.new" "$DF_RT/status.json"
        echo "Not saved: $(DF_EXT=/dev/null; df_api_why | sed "s#no answer from #no answer from $ae_u#")."
        return 1
    fi
    rm -f "$DF_RT/status.json"
    mv -f "$DF_EXT.new" "$DF_EXT"
    df_cron_sync
    echo "External AdGuard Home saved ($ae_u) - its query log is read every minute."
    df_lock && { df_ext_fetch; df_unlock; }
    df_status | sed -n 1p
    return 0
}
# domresolve off | 5 | 10 | 15 | 30 | 60
df_res_set() {
    case "$1" in
        off|0) rm -f "$DF_RES" "$DF_RT/res.st" "$DF_RT/res.last"; df_cron_sync; echo "Regular lookups of the domain entries: off."; return 0 ;;
        5|10|15|30|60) mkdir -p "$ADDON_DIR"; echo "$1" > "$DF_RES"; rm -f "$DF_RT/res.last"; df_cron_sync
                       echo "Regular lookups of the domain entries: every $1 minutes (the first within a minute)."; return 0 ;;
        *) echo "Usage: domresolve off | 5 | 10 | 15 | 30 | 60   (minutes; now: $(df_res_min | sed 's/^0$/off/'))"; return 1 ;;
    esac
}
df_lock() {
    mkdir -p "$DF_RT"
    if ! mkdir "$DF_RT/lock" 2>/dev/null; then
        dl_t=$(date -r "$DF_RT/lock" +%s 2>/dev/null); case "$dl_t" in ''|*[!0-9]*) dl_t=0 ;; esac
        [ $(( $(date +%s) - dl_t )) -lt 600 ] && return 1          # the last run is still at work
        rm -rf "$DF_RT/lock"; mkdir "$DF_RT/lock" 2>/dev/null || return 1
    fi
    return 0
}
df_unlock() { rm -rf "$DF_RT/lock"; }
# "address <TAB> name" lines of a file into the sets of the matching domain entries; prints the number of addresses
df_seed() {
    [ -s "$CU_IDMAP" ] || { echo 0; return 0; }
    cu_seed_lines "$CU_IDMAP" "$1" > "$DF_RT/seed.txt"
    ipset -q restore -exist < "$DF_RT/seed.txt"
    grep -c '^add ASNC_' "$DF_RT/seed.txt"
    rm -f "$DF_RT/seed.txt"
}
# the newest lines of the query log of the external AdGuard Home (answers with IPv4 addresses)
df_ext_fetch() {
    df_ext_on || return 0
    if [ ! -s "$CU_IDMAP" ]; then echo "ok|$(date +%s)|0" > "$DF_RT/ext.st"; return 0; fi
    if ! df_api "/control/querylog?limit=$DF_LIMIT" "$DF_RT/ql.json"; then
        echo "err|$(date +%s)|$(df_api_why)" > "$DF_RT/ext.st"; rm -f "$DF_RT/ql.json"; return 1
    fi
    # one record per line: every record has one "time" (its keys come in alphabetical order: answer ... question ... time)
    awk '{ gsub(/"time":"/, "\n"); print }' "$DF_RT/ql.json" | awk '
        {
            if (!match($0, /"question":\{[^}]*\}/)) next
            qs = substr($0, RSTART, RLENGTH); if (qs !~ /"type":"A"/) next
            if (!match(qs, /"name":"[^"]*"/)) next
            q = tolower(substr(qs, RSTART + 8, RLENGTH - 9)); sub(/\.$/, "", q)
            if (q !~ /^[a-z0-9_.-]+\.[a-z0-9-]+$/) next
            if (!match($0, /"answer":\[[^]]*\]/)) next
            a = substr($0, RSTART, RLENGTH)
            while (match(a, /\{[^}]*\}/)) {
                o = substr(a, RSTART, RLENGTH); a = substr(a, RSTART + RLENGTH)
                if (o ~ /"type":"A"/ && match(o, /"value":"[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+"/)) print substr(o, RSTART + 9, RLENGTH - 10) "\t" q
            }
        }' | sort -u > "$DF_RT/ql.txt"
    rm -f "$DF_RT/ql.json"
    de_n=$(df_seed "$DF_RT/ql.txt")
    # the addresses found per run add up for the page (the count of the last hour)
    de_now=$(date +%s)
    { awk -F'|' -v t="$de_now" '$1 >= t - 3600' "$DF_RT/ext.hist" 2>/dev/null; echo "$de_now|${de_n:-0}"; } > "$DF_RT/ext.hist.new" && mv -f "$DF_RT/ext.hist.new" "$DF_RT/ext.hist"
    echo "ok|$de_now|$(awk -F'|' '{ s += $2 } END { print s + 0 }' "$DF_RT/ext.hist")" > "$DF_RT/ext.st"
    rm -f "$DF_RT/ql.txt"
    return 0
}
# the router looks the domain entries up itself (each domain and "www." in front)
df_resolve() {
    [ -s "$CU_IDMAP" ] || { echo "$(date +%s)|0|0" > "$DF_RT/res.st"; return 0; }
    : > "$DF_RT/res.txt"; dr_d=0
    for dr_n in $(cut -f3 "$CU_IDMAP" | sort -u | head -n 400); do
        dr_d=$((dr_d + 1))
        for dr_q in "$dr_n" "www.$dr_n"; do
            nslookup "$dr_q" 127.0.0.1 2>/dev/null | awk -v n="$dr_q" '/^Name:/ { f = 1; next } f && /^Address/ { for (i = 2; i <= NF; i++) if ($i ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) print $i "\t" n }'
        done >> "$DF_RT/res.txt"
    done
    dr_c=$(df_seed "$DF_RT/res.txt")
    echo "$(date +%s)|$dr_d|${dr_c:-0}" > "$DF_RT/res.st"
    rm -f "$DF_RT/res.txt"
}
# cron, every minute
df_run() {
    df_ext_on || [ "$(df_res_min)" -gt 0 ] || { df_cron_sync; return 0; }
    sm_on && return 0                     # safemode: no rules, nothing to fill
    df_lock || return 0
    df_ext_on && df_ext_fetch
    drn_m=$(df_res_min)
    if [ "$drn_m" -gt 0 ]; then
        drn_l=$(cat "$DF_RT/res.last" 2>/dev/null); case "$drn_l" in ''|*[!0-9]*) drn_l=0 ;; esac
        drn_now=$(date +%s)
        if [ $((drn_now - drn_l)) -ge $((drn_m * 60 - 20)) ]; then echo "$drn_now" > "$DF_RT/res.last"; df_resolve; fi
    fi
    df_unlock
    return 0
}
df_status() {
    if df_ext_on; then
        IFS='|' read -r dst_s dst_t dst_x < "$DF_RT/ext.st" 2>/dev/null
        case "$dst_s" in
            ok)  echo "External AdGuard Home $(df_ext_url): read $(date -d "@$dst_t" '+%H:%M' 2>/dev/null), $dst_x address(es) for domain entries in the last hour" ;;
            err) echo "External AdGuard Home $(df_ext_url): last read failed at $(date -d "@$dst_t" '+%H:%M' 2>/dev/null) - $dst_x" ;;
            *)   echo "External AdGuard Home $(df_ext_url): not read yet" ;;
        esac
    else echo "External AdGuard Home: not set up"; fi
    if [ "$(df_res_min)" -gt 0 ]; then
        IFS='|' read -r drs_t drs_d drs_n < "$DF_RT/res.st" 2>/dev/null
        if [ -n "$drs_t" ]; then echo "Lookups every $(df_res_min) min: last $(date -d "@$drs_t" '+%H:%M' 2>/dev/null), $drs_d domain(s), $drs_n address(es)"
        else echo "Lookups every $(df_res_min) min: not run yet"; fi
    else echo "Regular lookups of the domain entries: off"; fi
}
# for data.js: "df":{...}
df_json() {
    dj_s=""; dj_t=0; dj_x=""; dj_rt=0; dj_rd=0; dj_rn=0
    df_ext_on && [ -s "$DF_RT/ext.st" ] && IFS='|' read -r dj_s dj_t dj_x < "$DF_RT/ext.st"
    [ -s "$DF_RT/res.st" ] && IFS='|' read -r dj_rt dj_rd dj_rn < "$DF_RT/res.st"
    printf '"df":{"ext":"%s","st":"%s","ts":%s,"x":"%s","res":%s,"rts":%s,"rd":%s,"rn":%s},' \
        "$(df_ext_url | tr -d '"\\')" "$dj_s" "${dj_t:-0}" "$(printf '%s' "$dj_x" | tr -d '"\\' | cut -c1-200)" "$(df_res_min)" "${dj_rt:-0}" "${dj_rd:-0}" "${dj_rn:-0}"
}

# A domain entry that was removed or moved to another target leaves its learned addresses in the set of its old
# group (shared with the other domains of that target) - the traffic would keep going there for up to 7 days.
# Its own set ASNC_<id> still knows them: they leave the old group set unless another entry of that group has them too.
CU_IDMAP=/tmp/asnmanager-cu.idmap         # "id <TAB> group set <TAB> domain" of the last apply
cu_group_cleanup() {
    [ -s "$CU_IDMAP" ] || return 0
    awk -F'\t' 'FILENAME == ARGV[1] { now[$1] = $2; next } !($1 in now) || now[$1] != $2 { print $1, $2 }' "$1" "$CU_IDMAP" |
    while read -r cgc_id cgc_old; do
        ipset list -n 2>/dev/null | grep -qx "$cgc_old" || continue
        for cgc_ip in $(ipset list "ASNC_$cgc_id" 2>/dev/null | awk '/^Members:/ { f = 1; next } f && $1 ~ /^[0-9.]+$/ { print $1 }'); do
            cgc_keep=0
            for cgc_o in $(awk -F'\t' -v g="$cgc_old" -v me="$cgc_id" '$2 == g && $1 != me { print $1 }' "$1"); do
                ipset -q test "ASNC_$cgc_o" "$cgc_ip" && { cgc_keep=1; break; }
            done
            [ $cgc_keep -eq 1 ] || ipset -q del "$cgc_old" "$cgc_ip"
        done
        logger -t ASNmanager "Domain routing: addresses of entry $cgc_id removed from $cgc_old (entry removed or moved)"
    done
    return 0
}

# per-entry sets of entries that no longer exist (a set the statistics still use is removed by its next sync)
# AdGuard Home copies the dnsmasq ipset= lines into its own file (Merlin AdGuardHome installer): a line that names a
# set ASN Manager just destroyed makes AdGuard Home stop at its next start ("unknown ipset"). Such lines are removed.
agh_ipset_prune() {
    return 0      # off: sets are no longer destroyed (asnm_set_drop), and the installer restores its own copy anyway
    for aip_y in $DNS_AGH_YAML; do [ -r "$aip_y" ] && break; aip_y=""; done
    [ -n "$aip_y" ] || return 0
    aip_f=$(sed -n 's/^ *ipset_file: *//p' "$aip_y" | tr -d "\"' " | head -n 1)
    [ -n "$aip_f" ] && [ -s "$aip_f" ] || return 0
    aip_sets=$(ipset list -n 2>/dev/null | tr '\n' ' ')
    awk -v have=" $aip_sets" '
        { n = split($0, p, "/"); if (n < 2) { print; next }
          m = split(p[n], s, ","); bad = 0
          for (i = 1; i <= m; i++) if (s[i] ~ /^ASN[CD]_/ && index(have " ", " " s[i] " ") == 0) bad = 1
          if (!bad) print }' "$aip_f" > "$aip_f.asnm" 2>/dev/null || { rm -f "$aip_f.asnm"; return 0; }
    if cmp -s "$aip_f" "$aip_f.asnm"; then rm -f "$aip_f.asnm"; return 0; fi
    cat "$aip_f.asnm" > "$aip_f"; rm -f "$aip_f.asnm"
    logger -t ASNmanager "AdGuard Home: lines of removed domain sets taken out of $aip_f (it would not start with them)"
}

# a group set may only hold addresses that one of its entries learned (each entry fills its own ASNC_<id> as well):
# addresses of a removed or moved domain - also those put back from the saved copy - are taken out
cu_group_prune() {
    [ -s "$1" ] || return 0
    for cgp_s in $(cut -f2 "$1" | sort -u); do
        ipset list -n 2>/dev/null | grep -qx "$cgp_s" || continue
        for cgp_id in $(awk -F'\t' -v s="$cgp_s" '$2 == s { print $1 }' "$1"); do
            ipset list "ASNC_$cgp_id" 2>/dev/null | awk '/^Members:/ { f = 1; next } f && $1 ~ /^[0-9.]+$/ { print $1 }'
        done > /tmp/asnmanager-gp.ok
        ipset list "$cgp_s" 2>/dev/null | awk '/^Members:/ { f = 1; next } f && $1 ~ /^[0-9.]+$/ { print $1 }' > /tmp/asnmanager-gp.all
        awk 'FILENAME == ARGV[1] { ok[$1] = 1; next } !($1 in ok)' /tmp/asnmanager-gp.ok /tmp/asnmanager-gp.all > /tmp/asnmanager-gp.del
        while read -r cgp_ip; do ipset -q del "$cgp_s" "$cgp_ip"; done < /tmp/asnmanager-gp.del
        [ -s /tmp/asnmanager-gp.del ] && logger -t ASNmanager "Domain routing: $(wc -l < /tmp/asnmanager-gp.del) address(es) in $cgp_s belonged to no domain entry any more - removed"
    done
    rm -f /tmp/asnmanager-gp.ok /tmp/asnmanager-gp.all /tmp/asnmanager-gp.del
    return 0
}
cu_cset_cleanup() {
    for ccc_s in $(ipset list -n 2>/dev/null | grep '^ASNC_'); do
        cu_has "${ccc_s#ASNC_}" || { cu_rules_del "$ccc_s"; asnm_set_drop "$ccc_s"; }
    done
    return 0
}

# number of addresses learned for a domain entry: its own set; an older group set as fallback
cu_learned() {            # ID TARGET SOURCES
    cl_c=$(ipset list -t "ASNC_$1" 2>/dev/null | sed -n 's/^Number of entries: //p')
    if [ -z "$cl_c" ]; then
        cl_set=$(awk -F'\t' -v k="${2}|${3}" '$1 == k { print $2; exit }' "$CU_GROUPS" 2>/dev/null)
        [ -n "$cl_set" ] || cl_set="ASND_${2}_$(echo "${2}|${3}" | md5sum | cut -c1-6)"
        cl_c=$(ipset list -t "$cl_set" 2>/dev/null | sed -n 's/^Number of entries: //p')
    fi
    echo "${cl_c:-0}"
}
# the learned addresses of a domain entry (max. $2 lines)
cu_learned_ips() { ipset list "ASNC_$1" 2>/dev/null | awk -v m="${2:-100000}" '/^Members:/ { f = 1; next } f && $1 ~ /^[0-9.]+$/ && n++ < m { print $1 }'; }

# CLI: learned [ID] - addresses dnsmasq has put into the set of each domain entry
cu_learned_report() {
    [ -s "$CUSTOM_FILE" ] || { echo "No custom entries."; return 0; }
    clr_any=0
    while IFS=: read -r cid cdest csrc ckind cval; do
        [ "$ckind" = "dom" ] || continue
        [ -n "$1" ] && [ "$1" != "$cid" ] && continue
        clr_any=1
        echo -e "${CYAN}$cid${NC} *.$cval -> $cdest${csrc:+ [Src: $csrc]}: ${GREEN}$(cu_learned "$cid" "$cdest" "$csrc")${NC} address(es) learned"
        ipset list "ASNC_$cid" 2>/dev/null | awk '/^Members:/ { f = 1; next } f && $1 ~ /^[0-9.]+$/ {
                t = -1; for (i = 2; i < NF; i++) if ($i == "timeout") t = $(i + 1)
                printf "%s %s\n", $1, (t < 0 ? "" : (t >= 86400 ? "(expires in " int(t / 86400) " d)" : "(expires in " int(t / 3600) " h)")) }' | \
            sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | awk '{ printf "  %-16s %s %s %s %s\n", $1, $2, $3, $4, $5 }'
    done < "$CUSTOM_FILE"
    [ $clr_any -eq 1 ] || echo "No domain entry${1:+ with id $1}."
    echo "(dnsmasq stores only the addresses, not which subdomain they belong to; an address expires $((CU_TIMEOUT / 86400)) days after its last lookup)"
}

# small file for the WebUI: learned numbers of the domain entries (refreshed by the statistics loop too)
cu_learned_js() {
    [ -d "$WEB_DIR" ] || return 0
    {
        printf '{"ts":%s,"c":{' "$(date +%s)"
        cljs_n=0
        if [ -s "$CUSTOM_FILE" ]; then
            while IFS=: read -r cid cdest csrc ckind cval; do
                [ "$ckind" = "dom" ] || continue
                case "$cid" in C[0-9]*) ;; *) continue ;; esac
                [ $cljs_n -gt 0 ] && printf ','
                printf '"%s":%s' "$cid" "$(cu_learned "$cid" "$cdest" "$csrc")"
                cljs_n=$((cljs_n + 1))
            done < "$CUSTOM_FILE"
        fi
        printf '}}\n'
    } > "$WEB_DIR/learned.js.tmp" 2>/dev/null && mv -f "$WEB_DIR/learned.js.tmp" "$WEB_DIR/learned.js"
}

cu_apply() { sm_on && return 0; cu_apply_body "$@"; cab_r=$?; ex_sync; dl_sync; agh_ipset_guard; tmark "excluded devices, device lines (again), AdGuard Home sets"; return $cab_r; }
cu_apply_body() {
    : > "$CU_STATUS"
    cu_apply_ip
    tmark "IP entries"
    cu_apply_dom
    if [ -s "$CUSTOM_FILE" ]; then
        cab_ok=" "; cab_no=" "
        while IFS=: read -r cid cdest csrc ckind cval; do
            [ "$ckind" = "dom" ] || continue
            case "$cab_ok$cab_no" in
                *" $cdest "*) ;;
                *) if cu_usable "$cdest"; then cab_ok="$cab_ok$cdest "; else cab_no="$cab_no$cdest "; fi ;;
            esac
            case "$cab_ok" in *" $cdest "*) printf '%s\tok\n' "$cid" ;; *) printf '%s\tdown\n' "$cid" ;; esac
        done < "$CUSTOM_FILE" >> "$CU_STATUS"
    fi
    cu_cset_cleanup
    tmark "status of the entries, set cleanup"
    return 0
}

# removes everything of the domain routing: rules, sets, our lines in dnsmasq.conf.add
cu_purge() {
    for cp_s in $(ipset list -n 2>/dev/null | grep '^ASND_'); do cu_rules_del "$cp_s"; asnm_set_drop "$cp_s"; done
    for cp_s in $(ipset list -n 2>/dev/null | grep '^ASNC_'); do cu_rules_del "$cp_s"; asnm_set_drop "$cp_s"; done
    cu_hook_sync ""
    rm -f "$(cu_save_jffs)" "$(cu_save_usb)" 2>/dev/null
    cu_dnsmasq_write /dev/null
    # AdGuard Home (ipset copy of the Merlin installer) would not start with lines of sets that no longer exist
    agh_ipset_prune >/dev/null 2>&1
    rm -f "$CU_GROUPS" "$CU_STATUS" /tmp/asnmanager-dnsmasq.lines
}

# "custom":[...] part of data.js
cu_json() {
    printf '"custom":['
    cj_n=0
    if [ -s "$CUSTOM_FILE" ]; then
        while IFS=: read -r cid cdest csrc ckind cval; do
            case "$cid" in C[0-9]*) ;; *) continue ;; esac
            case "$cdest" in WAN|WAN1|WAN2|OVPN[1-5]|WGC[1-5]) ;; *) continue ;; esac
            cj_st=$(awk -F'\t' -v k="$cid" '$1 == k { print $2; exit }' "$CU_STATUS" 2>/dev/null)
            cj_l=0; [ "$cj_st" = "ok" ] && cj_l=1
            cj_new=0; grep -qx "$cid" "$1" 2>/dev/null && cj_new=1
            cj_c=0; cj_ips=""
            if [ "$ckind" = "dom" ]; then
                cj_c=$(cu_learned "$cid" "$cdest" "$csrc")
                cj_ips=$(cu_learned_ips "$cid" 200 | awk '{ printf "%s\"%s\"", (n++ ? "," : ""), $1 }')
            fi
            [ $cj_n -gt 0 ] && printf ','
            printf '{"id":"%s","dest":"%s","src":"%s","kind":"%s","value":"%s","loaded":%d,"new":%d,"learned":%d,"ips":[%s],"note":"%s"}' \
                "$cid" "$cdest" "$(echo "$csrc" | tr -cd '0-9.,')" "$ckind" "$(echo "$cval" | tr -cd 'A-Za-z0-9./-')" "$cj_l" "$cj_new" "${cj_c:-0}" "$cj_ips" "$(note_of "$ckind:$cval")"
            cj_n=$((cj_n + 1))
        done < "$CUSTOM_FILE"
    fi
    printf '],'
    cu_learned_js >/dev/null 2>&1
}

# routing check rows of the custom entries (appended to check.js)
cu_check_rows() {          # $1 = rc_out file, $2 = number of rows already written
    ccr_n=$2
    [ -s "$CUSTOM_FILE" ] || return 0
    while IFS=: read -r cid cdest csrc ckind cval; do
        case "$cid" in C[0-9]*) ;; *) continue ;; esac
        d=$(ts_nd "$cdest"); info=$(rc_info "$d"); [ -n "$info" ] || continue
        mark=${info#* }
        code=ok; got=""; sample=""
        exp=$(cat "$FO_RT/active_$d" 2>/dev/null); [ -n "$exp" ] || exp=$d
        xdev=$(get_ifname "$d"); [ "$exp" != "$d" ] && [ "$exp" != "BLOCK" ] && xdev=$(get_ifname "$exp")
        if [ "$ckind" = "ip" ]; then
            sample=${cval%%/*}
            case "$cval" in */32) ;; *) sample=$(echo "$sample" | awk -F. '{ printf "%d.%d.%d.%d", $1, $2, $3, ($4 + 1) % 256 }') ;; esac
            if [ -n "$sample" ] && cut -d' ' -f1 "$EP_CACHE" 2>/dev/null | grep -qx "$sample"; then code=skipped; fi
            echo "$rc_rules" | grep -q -- "--match-set ASNC_$cid dst" || { [ "$code" = "skipped" ] || code=norule; }
        else
            cc_set=$(awk -F'\t' -v k="${cdest}|${csrc}" '$1 == k { print $2; exit }' "$CU_GROUPS" 2>/dev/null)
            sample=$(cu_learned_ips "$cid" 1)
            [ -z "$sample" ] && [ -n "$cc_set" ] && sample=$(ipset list "$cc_set" 2>/dev/null | awk '/^Members:/ { f = 1; next } f && NF { print $1; exit }')
            if [ -z "$cc_set" ] || ! echo "$rc_rules" | grep -q -- "--match-set $cc_set dst"; then code=norule
            elif [ -z "$sample" ]; then code=nolearned; sample=9.9.9.9; fi     # nothing learned yet: the way is checked anyway
        fi
        if [ "$code" = "ok" ] || [ "$code" = "nolearned" ]; then
            cc_nl=$code; code=ok
            if [ "$exp" != "BLOCK" ] && ! check_iface_up "$exp"; then code=down
            elif [ "$exp" = "BLOCK" ]; then code=blocked
            else
                got=$(ip route get "$sample" mark "$mark" 2>/dev/null | head -n 1 | sed -n 's/.* dev \([^ ]*\).*/\1/p')
                if [ -z "$got" ]; then code=noroute
                elif [ "$got" != "$xdev" ]; then code=wrongdev
                elif [ "$exp" != "$d" ]; then code=failover; fi
            fi
            [ "$code" = "ok" ] && [ "$cc_nl" = "nolearned" ] && code=oknl         # the way is right, no address learned yet
        fi
        # nothing learned yet (no device has looked the name up since it was added / since a reinstall) is no fault:
        # shown as a note, not as a warning - the same as for a domain whose target already has other addresses
        case "$code" in ok|oknl|nolearned) state=ok ;; skipped|norule|failover|blocked) state=warn ;; *) state=fail ;; esac
        case "$code" in
            norule) cu_usable "$d" && echo "$code $d cu" >> "$RC_HEALF" ;;      # (a line that is down has no rules on purpose)
            wrongdev|noroute) echo "$code $d cu" >> "$RC_HEALF" ;;
        esac
        [ "$code" = "skipped" ] && code=ok
        dev=$(get_ifname "$d")
        [ $ccr_n -gt 0 ] && printf ',' >> "$1"
        printf '{"asn":"%s","dest":"%s","src":"%s","state":"%s","code":"%s","dev":"%s","got":"%s","sample":"%s","recent":-1,"fo":"%s"}' \
            "$cid" "$d" "$(echo "$csrc" | tr -cd '0-9.,')" "$state" "$code" "$dev" "$got" "$sample" "$([ "$exp" != "$d" ] && echo "$exp")" >> "$1"
        ccr_n=$((ccr_n + 1))
    done < "$CUSTOM_FILE"
    return 0
}

cu_ipset_report() {
    cir_n=0
    for cir_s in $(ipset list -n 2>/dev/null | grep '^ASND_'); do
        cir_n=$((cir_n + 1))
        cir_c=$(ipset list -t "$cir_s" 2>/dev/null | sed -n 's/^Number of entries: //p')
        echo -e "${CYAN}$cir_s${NC} (domains, filled by dnsmasq) -> learned addresses: ${GREEN}${cir_c:-0}${NC}"
    done
    if [ $cir_n -gt 0 ] && [ -s "$CUSTOM_FILE" ]; then
        while IFS=: read -r cid cdest csrc ckind cval; do
            [ "$ckind" = "dom" ] && echo "   $cid *.$cval: $(cu_learned "$cid" "$cdest" "$csrc") learned  (list: ASNmanager.sh custom learned $cid)"
        done < "$CUSTOM_FILE"
    fi
    return 0
}

# ---------- backup: ASN list, schedule, failover chains, settings ----------
# =====================================================================
#  ASN names, notes per entry, DNS health
# =====================================================================
NAMES_FILE="/jffs/addons/asnmanager/asn_names.txt"       # "ASN <TAB> holder" (flash, a few KB; filled once per ASN)
NAMES_FAIL="/tmp/asnmanager-names.fail"     # RAM: "ASN <TAB> time" - a failed look-up is tried again after a day
NOTES_FILE="/jffs/addons/asnmanager/notes.txt"           # "KEY <TAB> note"   KEY = ASN number | ip:<range> | dom:<domain>
DNS_STATE="/tmp/asnmanager-dns.state"

name_clean() { tr -d '\000-\037\177"\\|' | tr '\t' ' ' | sed 's/^ *//; s/ *$//' | cut -c1-80; }
name_of() { awk -F'\t' -v a="$1" '$1 == a { print $2; exit }' "$NAMES_FILE" 2>/dev/null; }
name_set() {          # ASN HOLDER
    [ -n "$2" ] || return 0
    mkdir -p "$ADDON_DIR" 2>/dev/null
    ns_v=$(echo "$2" | name_clean); [ -n "$ns_v" ] || return 0
    [ "$(name_of "$1")" = "$ns_v" ] && return 0
    { awk -F'\t' -v a="$1" '$1 != a' "$NAMES_FILE" 2>/dev/null; printf '%s\t%s\n' "$1" "$ns_v"; } > "$NAMES_FILE.new" && mv -f "$NAMES_FILE.new" "$NAMES_FILE"
}
# names of listed ASNs that are not known yet: first from the suggestions cache, then RIPEstat (at most $1 per run)
names_fill() {
    [ -s "$ASN_FILE" ] || return 0
    nf_max=${1:-8}; nf_now=$(date +%s)
    cut -d: -f1 "$ASN_FILE" | grep -E '^[0-9]+$' | sort -u > /tmp/asnmanager-names.want
    [ -f "$NAMES_FILE" ] && cut -f1 "$NAMES_FILE" | sort -u > /tmp/asnmanager-names.have || : > /tmp/asnmanager-names.have
    ts_not_in /tmp/asnmanager-names.have /tmp/asnmanager-names.want > /tmp/asnmanager-names.todo
    rm -f /tmp/asnmanager-names.want /tmp/asnmanager-names.have
    [ -s /tmp/asnmanager-names.todo ] || { rm -f /tmp/asnmanager-names.todo; return 0; }
    # the suggestions already know many holders ("net <TAB> asn <TAB> name")
    if [ -s "$TS_RT/sg_asn.txt" ]; then
        awk -F'\t' 'FILENAME == ARGV[1] { w[$1] = 1; next } ($2 in w) && $3 != "" && !s[$2]++ { print $2 "\t" $3 }' \
            /tmp/asnmanager-names.todo "$TS_RT/sg_asn.txt" | while IFS="$(printf '\t')" read -r nf_a nf_n; do name_set "$nf_a" "$nf_n"; done
    fi
    nf_i=0
    while read -r nf_a; do
        [ -n "$(name_of "$nf_a")" ] && continue
        nf_f=$(awk -F'\t' -v a="$nf_a" '$1 == a { print $2; exit }' "$NAMES_FAIL" 2>/dev/null)
        [ -n "$nf_f" ] && [ $((nf_now - nf_f)) -lt 86400 ] && continue
        [ $nf_i -ge "$nf_max" ] && break
        nf_i=$((nf_i + 1))
        nf_h=$(curl -fsSk --connect-timeout 5 -m 10 "https://stat.ripe.net/data/as-overview/data.json?resource=AS${nf_a}" 2>/dev/null \
               | sed -n 's/.*"holder": *"\([^"]*\)".*/\1/p' | head -n 1)
        if [ -n "$nf_h" ]; then name_set "$nf_a" "$nf_h"
        else { awk -F'\t' -v a="$nf_a" '$1 != a' "$NAMES_FAIL" 2>/dev/null; printf '%s\t%s\n' "$nf_a" "$nf_now"; } > "$NAMES_FAIL.new" && mv -f "$NAMES_FAIL.new" "$NAMES_FAIL"; fi
    done < /tmp/asnmanager-names.todo
    rm -f /tmp/asnmanager-names.todo
}

# note keys: an ASN keeps its number, a custom entry is stored by kind and value (stays valid after a restore)
note_key() {          # ASN | C<n> | ip:<range> | dom:<domain>  ->  key (empty = unknown entry)
    case "$1" in
        ''|*[!0-9]*) ;;
        *) { grep -q "^$1:" "$ASN_FILE" || grep -q "^A|$1:" "$OFF_FILE"; } 2>/dev/null && echo "$1"; return 0 ;;
    esac
    case "$1" in
        C[0-9]*|c[0-9]*) awk -F: -v id="C${1#?}" '$1 == id || $1 == "C|" id { print $4 ":" $5; exit }' "$CUSTOM_FILE" "$OFF_FILE" 2>/dev/null ;;
        ip:*|dom:*) awk -F: -v k="${1%%:*}" -v v="${1#*:}" '$4 == k && $5 == v { print k ":" v; exit }' "$CUSTOM_FILE" "$OFF_FILE" 2>/dev/null ;;
    esac
}
note_clean() { tr -d '\000-\037\177"\\|<>' | sed 's/^ *//; s/ *$//' | cut -c1-120; }
note_of() { awk -F'\t' -v k="$1" '$1 == k { print $2; exit }' "$NOTES_FILE" 2>/dev/null; }
# %XX decoding of the text sent by the WebUI (bytes, so umlauts arrive as UTF-8)
url_dec() {
    printf '%s\n' "$1" | LC_ALL=C awk 'BEGIN { for (i = 1; i < 256; i++) h[sprintf("%02X", i)] = i }
        { s = $0; o = ""
          while ((p = index(s, "%")) > 0) {
              o = o substr(s, 1, p - 1); x = toupper(substr(s, p + 1, 2))
              if (x in h) { o = o sprintf("%c", h[x]); s = substr(s, p + 3) } else { o = o "%"; s = substr(s, p + 1) }
          }
          print o s }'
}
# note <ASN|C<n>> [text]   - an empty text removes the note
cli_note() {
    nk=$(note_key "$1"); [ -n "$nk" ] || { echo "Unknown entry '$1' (ASN number or ID like C1)"; return 1; }
    shift
    nv=$(printf '%s' "$*" | note_clean)
    mkdir -p "$ADDON_DIR" 2>/dev/null
    { awk -F'\t' -v k="$nk" '$1 != k' "$NOTES_FILE" 2>/dev/null; [ -n "$nv" ] && printf '%s\t%s\n' "$nk" "$nv"; } > "$NOTES_FILE.new" && mv -f "$NOTES_FILE.new" "$NOTES_FILE"
    notes_prune
    if [ -n "$nv" ]; then echo "Note saved for $nk."; else echo "Note removed for $nk."; fi
}
# notes of entries that are no longer in the lists go
notes_prune() {
    [ -s "$NOTES_FILE" ] || return 0
    { cut -d: -f1 "$ASN_FILE" 2>/dev/null; awk -F: '$1 ~ /^C[0-9]+$/ { print $4 ":" $5 }' "$CUSTOM_FILE" 2>/dev/null
      sed -n 's/^A|\([0-9][0-9]*\):.*/\1/p' "$OFF_FILE" 2>/dev/null; awk -F: '$1 ~ /^C\|C[0-9]+$/ { print $4 ":" $5 }' "$OFF_FILE" 2>/dev/null; } | sort -u > /tmp/asnmanager-notes.keys
    awk -F'\t' 'FILENAME == ARGV[1] { k[$1] = 1; next } ($1 in k)' /tmp/asnmanager-notes.keys "$NOTES_FILE" > "$NOTES_FILE.new" && mv -f "$NOTES_FILE.new" "$NOTES_FILE"
    rm -f /tmp/asnmanager-notes.keys
}
# notes import <replace|merge> KEY=%XX-text;...   (WebUI restore)
# pimport <merge|replace> <line;line;...>: own presets from the WebUI (each line %XX-encoded, "category|Name|entries|wide")
# They go to /jffs/addons/asnmanager/presets.txt; a presets.txt on a USB device is left as it is.
PRESET_OWN="/jffs/addons/asnmanager/presets.txt"
cli_pimport() {
    pi_mode=$1; mkdir -p "$(dirname "$PRESET_OWN")"; touch "$PRESET_OWN"
    [ "$pi_mode" = "replace" ] && : > "$PRESET_OWN"
    pi_n=0; pi_bad=0
    for pi_e in $(echo "$2" | tr ';' ' '); do
        pi_l=$(url_dec "$pi_e" | tr -d '\r\000-\010\013-\037"\\<>' | sed 's/^ *//; s/ *$//')
        case "$pi_l" in ''|'#'*) continue ;; esac
        if ! echo "$pi_l" | grep -qE '^[a-z]+\|[^|]+\|[^|]+\|(wide)?$'; then pi_bad=$((pi_bad + 1)); continue; fi
        # the same category + name replaces the earlier line
        pi_k=$(echo "$pi_l" | cut -d'|' -f1-2)
        awk -F'|' -v k="$pi_k" '($1 "|" $2) != k' "$PRESET_OWN" > "$PRESET_OWN.new" && mv -f "$PRESET_OWN.new" "$PRESET_OWN"
        echo "$pi_l" >> "$PRESET_OWN"; pi_n=$((pi_n + 1))
    done
    [ -s "$PRESET_OWN" ] || rm -f "$PRESET_OWN"
    echo "Own presets: $pi_n added$([ $pi_bad -gt 0 ] && echo ", $pi_bad line(s) skipped (not in the form category|Name|entries|)")."
    [ $pi_n -gt 0 ] || [ "$pi_mode" = "replace" ]
}

# pedit <save|more|del> <file> <old key> <category> <name> <wide 0/1> <entries,comma,separated>
# Edits one own preset in the file it comes from (/jffs or a USB device). File, key and name come %XX-encoded.
# save: removes the line with the old key (and one with the new key), writes the new line; more: adds entries to the line with the new key
cli_pedit() {
    pe_f=$(url_dec "$2"); pe_old=$(url_dec "$3"); pe_cat=$4; pe_name=$(url_dec "$5" | tr -d '|\r\000-\037"\\<>' | sed 's/^ *//; s/ *$//')
    case "$pe_f" in
        /jffs/addons/asnmanager/presets.txt) mkdir -p /jffs/addons/asnmanager ;;
        /tmp/mnt/*/ASNmanager/presets.txt) case "$pe_f" in */../*|*/./*) echo "Invalid file."; return 1 ;; esac
            [ -d "$(dirname "$pe_f")" ] || { echo "The USB folder $(dirname "$pe_f") is not there."; return 1; } ;;
        *) echo "Invalid file."; return 1 ;;
    esac
    touch "$pe_f" || { echo "Cannot write $pe_f."; return 1; }
    if [ "$1" = "del" ]; then
        grep -qF "$pe_old|" "$pe_f" || { echo "Preset not found in $pe_f."; return 1; }
        awk -F'|' -v k="$pe_old" '($1 "|" $2) != k' "$pe_f" > "$pe_f.new" && mv -f "$pe_f.new" "$pe_f"
        echo "Own preset deleted: ${pe_old#*|}"; return 0
    fi
    echo "$pe_cat" | grep -qE '^[a-z]+$' || { echo "Invalid category."; return 1; }
    [ -n "$pe_name" ] || { echo "The name is missing."; return 1; }
    # "AS13335" -> 13335, lower case, no doubles
    pe_items=$(echo "$7" | tr ',' ' ' | tr -cd 'A-Za-z0-9.*_ -' | tr 'A-Z' 'a-z' | awk '{ for (i = 1; i <= NF; i++) { w = $i; if (w ~ /^as[0-9]+$/) w = substr(w, 3); if (!(w in s)) { s[w] = 1; o = o (o == "" ? "" : " ") w } } } END { print o }')
    [ -n "$pe_items" ] || { echo "No ASNs or domains given."; return 1; }
    pe_key="$pe_cat|$pe_name"
    if [ "$1" = "more" ]; then
        awk -F'|' -v OFS='|' -v k="$pe_key" -v add="$pe_items" '($1 "|" $2) == k { $3 = $3 " " add } { print }' "$pe_f" > "$pe_f.new" && mv -f "$pe_f.new" "$pe_f"
        return 0
    fi
    pe_w=""; [ "$6" = "1" ] && pe_w="wide"
    awk -F'|' -v a="$pe_old" -v b="$pe_key" '($1 "|" $2) != a && ($1 "|" $2) != b' "$pe_f" > "$pe_f.new" && mv -f "$pe_f.new" "$pe_f"
    echo "$pe_key|$pe_items|$pe_w" >> "$pe_f"
    echo "Own preset saved: $pe_name"
}

cli_nimport() {
    ni_mode="$1"; shift
    mkdir -p "$ADDON_DIR" 2>/dev/null
    [ "$ni_mode" = "replace" ] && : > "$NOTES_FILE"
    ni_n=0
    for ni_e in $(echo "$*" | tr ';' ' '); do
        ni_k=${ni_e%%=*}; ni_v=$(url_dec "${ni_e#*=}" | note_clean)
        case "$ni_k" in ''|*[!0-9]*) case "$ni_k" in ip:*|dom:*) ;; *) continue ;; esac ;; esac
        [ -n "$ni_v" ] || continue
        { awk -F'\t' -v k="$ni_k" '$1 != k' "$NOTES_FILE" 2>/dev/null; printf '%s\t%s\n' "$ni_k" "$ni_v"; } > "$NOTES_FILE.new" && mv -f "$NOTES_FILE.new" "$NOTES_FILE"
        ni_n=$((ni_n + 1))
    done
    notes_prune
    echo "Notes imported ($ni_n in the backup; notes of entries that are not in the list are left out)."
}

# DNS health: is dnsmasq running, who answers DNS on port 53, does DHCP answer (port 67)?
# Prints "state code o53 dport dhcp_on o67":
#   state ok|warn|bad; code ok | other (another DNS server replaces dnsmasq, DHCP answers) | nodnsmasq | no53 | nodhcp
#   o53 / o67 = program on port 53 / 67 ("-" = none), dport = DNS port of dnsmasq (53, 553 behind AdGuard Home, ...; 0 = none)
# AdGuard Home in front of dnsmasq: do its general upstreams (not the "[/domain/]" ones) go to dnsmasq?
# prints "bypass <upstream>" (none goes to dnsmasq) or "partly <upstream>" (load balancing between dnsmasq and
# another server) - then dnsmasq sees only some lookups: domain entries learn only some addresses
DNS_AGH_YAML=${DNS_AGH_YAML:-"/opt/etc/AdGuardHome/AdGuardHome.yaml /jffs/addons/AdGuardHome.d/AdGuardHome.yaml"}
dns_agh_check() {
    for dag_y in $DNS_AGH_YAML; do [ -r "$dag_y" ] && break; dag_y=""; done
    [ -n "$dag_y" ] || return 0
    awk -v port="$1" '
        /^  upstream_dns:/ { f = 1; next }
        f && /^  [a-z_]+:/ { f = 0 }
        f && /^ *- / {
            v = $0; sub(/^ *- */, "", v); gsub(/["\047 ]/, "", v)
            if (v ~ /^\[\//) next                        # only for some domains
            if (v ~ ("^((udp|tcp)://)?(127\\.0\\.0\\.1|localhost|\\[::1?\\]|::1|0\\.0\\.0\\.0):" port "$")) d++
            else { o++; if (up == "") up = v }
        }
        END { if (o) printf "%s %s", (d ? "partly" : "bypass"), up }' "$dag_y" 2>/dev/null
}
# AdGuard Home fills the ipsets itself? (the Merlin AdGuardHome installer copies the dnsmasq ipset= lines into
# its ipset_file) - then the domain entries learn even when AdGuard Home does not ask dnsmasq
dns_agh_ipset() {
    for dai_y in $DNS_AGH_YAML; do [ -r "$dai_y" ] && break; dai_y=""; done
    [ -n "$dai_y" ] || return 1
    dai_f=$(sed -n 's/^ *ipset_file: *//p' "$dai_y" | tr -d "\"' " | head -n 1)
    [ -n "$dai_f" ] && grep -qE 'ASN[CD]_' "$dai_f" 2>/dev/null
}

dns_health() {
    dh_l=$(netstat -lnup 2>/dev/null | awk '{ n = split($NF, a, "/"); p = a[2]; m = split($4, q, ":"); port = q[m]
        if (port == "53" && o == "") o = p
        if (port == "67" && h == "") h = p
        if (p == "dnsmasq" && port == "53") d = 53
        if (p == "dnsmasq" && port != "53" && port != "67" && port != "68" && port != "547" && d == "") d = port }
        END { printf "%s %s %s", (o == "" ? "-" : o), (d == "" ? 0 : d), (h == "" ? "-" : h) }')
    dh_o=$(echo "$dh_l" | cut -d' ' -f1); dh_d=$(echo "$dh_l" | cut -d' ' -f2); dh_h=$(echo "$dh_l" | cut -d' ' -f3)
    dh_on=0; [ "$(nvram get dhcp_enable_x 2>/dev/null)" = "1" ] && dh_on=1
    dh_dm=1; { pidof dnsmasq >/dev/null 2>&1 && [ "$dh_d" != "0" ]; } || dh_dm=0
    if [ "$dh_dm" = "1" ]; then
        if [ "$dh_o" = "-" ]; then dh_c=no53
        elif [ "$dh_on" = "1" ] && [ "$dh_h" = "-" ]; then dh_c=nodhcp
        else dh_c=ok; fi
        dh_up="-"
        if [ "$dh_c" = "ok" ] && [ "$dh_d" != "53" ] && echo "$dh_o" | grep -qi 'adguard'; then
            dh_ag=$(dns_agh_check "$dh_d")
            if [ -n "$dh_ag" ]; then
                dh_up=$(echo "${dh_ag#* }" | tr -cd 'A-Za-z0-9_.:/[]-')
                # AdGuard Home fills the sets itself: the domain entries learn anyway - only the suggestions by domain miss lookups
                if dns_agh_ipset; then dh_c=ok; dh_up="mirror:$dh_up"; else dh_c="agh_${dh_ag%% *}"; fi
            fi
        fi
    elif [ "$dh_o" != "-" ] && { [ "$dh_on" = "0" ] || [ "$dh_h" != "-" ]; }; then
        dh_c=other                    # e.g. Pi-hole answers DNS (and DHCP) itself: works, but the domain entries need dnsmasq
    else
        dh_c=nodnsmasq
    fi
    case "$dh_c" in ok) dh_s=ok ;; other|agh_*) dh_s=warn ;; *) dh_s=bad ;; esac
    echo "$dh_s $dh_c $(echo "$dh_o" | tr -cd 'A-Za-z0-9_.-') $dh_d $dh_on $(echo "$dh_h" | tr -cd 'A-Za-z0-9_.-') ${dh_up:--}"
}
# writes dns.js for the WebUI; a change between ok and a problem goes to the syslog (once)
dns_export() {
    set -- $(dns_health)
    # a problem is checked once more a few seconds later: dnsmasq is restarted now and then (apply, other add-ons) and is
    # gone for a moment - that must not show up as "dnsmasq is not running"
    if [ "$1" = "bad" ]; then sleep 8; set -- $(dns_health); fi
    # still bad while dnsmasq / AdGuard Home restart (after an Apply, or the start script of AdGuard Home is at work):
    # that is no fault - shown as "restarting", checked again when the restart is over
    if [ "$1" = "bad" ] && { grep -q '"on":1' "$WEB_DIR/restart.js" 2>/dev/null || { [ -x "$AGH_INIT" ] && agh_busy; }; }; then
        set -- busy restart "$3" "$4" "$5" "$6" "$7"
    fi
    de_prev=$(cat "$DNS_STATE" 2>/dev/null)
    if [ "$2" != "$de_prev" ]; then
        echo "$2" > "$DNS_STATE"
        case "$2" in
            ok)        [ -n "$de_prev" ] && logger -t ASNmanager "DNS check: dnsmasq and DHCP are working again" ;;
            other)     logger -t ASNmanager "DNS check: $3 answers DNS instead of dnsmasq - domain entries learn only if it fills the ipsets" ;;
            agh_*)     logger -t ASNmanager "DNS check: AdGuard Home sends lookups to $7 instead of dnsmasq (port $4) - domain entries learn only some addresses" ;;
            nodnsmasq) logger -t ASNmanager "DNS check: dnsmasq is NOT running - no DHCP for the devices, domain entries learn nothing" ;;
            no53)      logger -t ASNmanager "DNS check: nothing answers DNS on port 53" ;;
            nodhcp)    logger -t ASNmanager "DNS check: DHCP (port 67) does not answer" ;;
        esac
    fi
    [ -d "$WEB_DIR" ] || return 0
    printf '{"ts":%s,"state":"%s","code":"%s","p53":"%s","port":%s,"dhcp_on":%s,"dhcp":%s,"p67":"%s","up":"%s"}\n' "$(date +%s)" "$1" "$2" "$3" "$4" "$5" "$([ "$6" = "-" ] && echo 0 || echo 1)" "$6" "$([ "$7" = "-" ] && echo "" || echo "$7")" > "$WEB_DIR/dns.js.tmp" && mv -f "$WEB_DIR/dns.js.tmp" "$WEB_DIR/dns.js"
}
cli_dns() {
    set -- $(dns_health)
    case "$2" in
        ok)        echo "[OK]   DNS: answered on port 53 by $3$([ "$4" != "53" ] && echo ", dnsmasq on port $4 behind it"); DHCP: $([ "$5" = "1" ] && echo "answered by $6" || echo "off in the router settings")" ;;
        other)     echo "[WARN] $3 answers DNS$([ "$6" != "-" ] && echo " and DHCP") instead of dnsmasq. Devices are fine, but the domain entries of ASN Manager learn nothing unless $3 fills the ipsets (dnsmasq ipset= lines)." ;;
        nodnsmasq) echo "[FAIL] dnsmasq is not running. Devices get no addresses (DHCP), domain entries learn nothing. Try: service restart_dnsmasq (with AdGuard Home in front: /opt/etc/init.d/S99AdGuardHome restart)" ;;
        no53)      echo "[FAIL] Nothing answers DNS on port 53 (dnsmasq runs on port $4). Is AdGuard Home stopped? Try: /opt/etc/init.d/S99AdGuardHome restart, or stop it and run service restart_dnsmasq" ;;
        nodhcp)    echo "[FAIL] DHCP is on in the router, but nothing answers on port 67. Try: service restart_dnsmasq" ;;
        agh_*)     echo "[WARN] AdGuard Home sends lookups $([ "$2" = "agh_partly" ] && echo "partly ")straight to $7 instead of dnsmasq (port $4). DNS works, but dnsmasq sees only some lookups: domain entries learn only some addresses and the suggestions by domain stay (nearly) empty."
                   echo "       Fix: AdGuard Home -> Settings -> DNS settings -> Upstream DNS servers: replace $7 (and the like) with 127.0.0.1:$4 - dnsmasq passes the lookups on to its own server ($(grep -m 1 '^server=' /etc/dnsmasq.conf 2>/dev/null | cut -d= -f2))." ;;
    esac
    [ "$1" = "ok" ]
}

backup_text() {
    echo "# ASN Manager Backup"
    echo "# version=$SCRIPT_VERSION"
    echo "# created=$(date +%s)"
    echo "[ASN_LIST]"
    [ -s "$ASN_FILE" ] && cat "$ASN_FILE"
    echo "[CUSTOM]"
    [ -s "$CUSTOM_FILE" ] && awk -F: '{ print $2 ":" $3 ":" $4 ":" $5 }' "$CUSTOM_FILE"
    echo "[OFF]"
    [ -s "$OFF_FILE" ] && awk -F'|' '$1 == "A" { print "A|" $2 } $1 == "C" { n = index($2, ":"); print "C|" substr($2, n + 1) }' "$OFF_FILE"
    echo "[NOTES]"
    [ -s "$NOTES_FILE" ] && cat "$NOTES_FILE"
    load_schedule
    echo "[SCHEDULE]"
    echo "INTERVAL=$INTERVAL"
    echo "TIME=$TIME_VAL"
    echo "[FAILOVER]"
    [ -s "$FO_CONF" ] && cat "$FO_CONF"
    echo "[SETTINGS]"
    echo "STATS=$(ts_state)"
    echo "STATS_SAVING=$(ts_saving && echo on || echo off)"
    echo "STATS_MODE=$(ts_mode)"
    echo "RULES_MODE=$(rules_mode)"
    echo "WEBUI_LOCATION=$(webui_location)"
    echo "SG_DOMAINS=$(sgd_on && echo on || echo off)"
    echo "DNS_FOLLOW=$(dnsf_on && echo on || echo off)"
    echo "DNS_DEVICE=$(dnsd_on && echo on || echo off)"
    echo "DNS_TLS=$(dnsf_tls_on && echo on || echo off)"
    echo "MAIL_NOTIFY=$(mail_mode)"
    echo "FO_VPND=$(fo_vpnd_on && echo on || echo off)"
    echo "FO_KS=$(ks_on && echo on || echo off)"
    echo "EXCLUDE=$(ex_list | tr '\n' ',' | sed 's/,$//; s/^$/none/')"
    echo "DEVLINES=$(dl_list | awk '{ printf "%s%s=%s", (NR > 1 ? "," : ""), $1, $2 }' | sed 's/^$/none/')"
    echo "LANGUARD=$(lg_on && echo on || echo off)"
    echo "VPNWATCH=$(vw_on && echo on || echo off)"
    echo "DOM_RESOLVE=$(df_res_min | sed 's/^0$/off/')"
    # DNS of the VPN provider per line ("DNS fitting the line")
    [ -s "$DNSF_CONF" ] && awk -F= '$1 ~ /^(OVPN|WGC)[1-5]$/ && $2 != "" { v = $2; gsub(/ +/, ",", v); print "DNS_SERVER_" $1 "=" v }' "$DNSF_CONF"
    # own presets - from the router and from a USB device (restored to the router)
    bt_p=$(cat /jffs/addons/asnmanager/presets.txt /tmp/mnt/*/ASNmanager/presets.txt 2>/dev/null | tr -d '\r' | grep -E '^[a-z]+\|[^|]+\|[^|]+\|(wide)?$' | awk '!s[$0]++')
    if [ -n "$bt_p" ]; then echo "[PRESETS]"; echo "$bt_p"; fi
    return 0
}

# backup_write <dir>: writes asn_manager_backup_<time>.conf and prints its path
backup_write() {
    bw_dir="${1:-/jffs}"; mkdir -p "$bw_dir" 2>/dev/null
    bw_file="$bw_dir/asn_manager_backup_$(date +%Y%m%d_%H%M%S).conf"
    backup_text > "$bw_file" && echo "$bw_file"
}

# for the WebUI: the page asks for a fresh copy and downloads it
backup_export() {
    mkdir -p "$WEB_DIR" 2>/dev/null || return 0
    # ".js" like every other data file: the router's web server does not deliver every file type (a "backup.txt" came back as an error)
    rm -f "$WEB_DIR/backup.txt" 2>/dev/null
    { echo "# generated=$(date +%s)-$$"; backup_text; } > "$WEB_DIR/backup.js.tmp" && mv -f "$WEB_DIR/backup.js.tmp" "$WEB_DIR/backup.js"
}

# ---------- restore ----------
RS_DIR="/tmp/${WEBUI_NS}-restore"

# splits a backup file into its sections; sets RS_* variables
rs_scan() {
    rm -rf "$RS_DIR"; mkdir -p "$RS_DIR"
    tr -d '\r' < "$1" > "$RS_DIR/raw.txt"
    RS_HAS_ASN=0; RS_HAS_FO=0; RS_HAS_SET=0
    if grep -qE '^\[(ASN_LIST|CUSTOM)\]' "$RS_DIR/raw.txt"; then
        awk -v d="$RS_DIR" '
            /^\[ASN_LIST\]/ { f = d "/asn.txt"; next }
            /^\[CUSTOM\]/ { f = d "/custom.txt"; next }
            /^\[OFF\]/ { f = d "/off.txt"; next }
            /^\[NOTES\]/ { f = d "/notes.txt"; next }
            /^\[SCHEDULE\]/ { f = d "/sched.txt"; next }
            /^\[FAILOVER\]/ { f = d "/fo.txt"; next }
            /^\[SETTINGS\]/ { f = d "/set.txt"; next }
            /^\[PRESETS\]/ { f = d "/presets.txt"; next }
            /^\[/ { f = ""; next }
            /^#/ || /^[ \t]*$/ { next }
            f != "" { print > f }' "$RS_DIR/raw.txt"
        RS_HAS_ASN=1
        grep -q '^\[FAILOVER\]' "$RS_DIR/raw.txt" && RS_HAS_FO=1
        grep -q '^\[SETTINGS\]' "$RS_DIR/raw.txt" && RS_HAS_SET=1
    else
        grep -E '^[0-9]+:' "$RS_DIR/raw.txt" > "$RS_DIR/asn.txt"          # an old plain list
        [ -s "$RS_DIR/asn.txt" ] && RS_HAS_ASN=1
    fi
    touch "$RS_DIR/asn.txt" "$RS_DIR/custom.txt" "$RS_DIR/sched.txt" "$RS_DIR/fo.txt" "$RS_DIR/set.txt"
    RS_N_ASNL=$(grep -c '^[0-9]' "$RS_DIR/asn.txt")
    RS_N_CUS=$(grep -c ':' "$RS_DIR/custom.txt")
    RS_N_ASN=$((RS_N_ASNL + RS_N_CUS))                 # the "ASN list" of a backup = ASNs + custom entries
    RS_N_FO=$(grep -c '=' "$RS_DIR/fo.txt")
    RS_N_SET=$(grep -c '=' "$RS_DIR/set.txt")
    RS_INT=$(sed -n 's/^INTERVAL=//p' "$RS_DIR/sched.txt" | head -n 1)
    RS_TIME=$(sed -n 's/^TIME=//p' "$RS_DIR/sched.txt" | head -n 1)
    RS_VER=$(sed -n 's/^# version=//p' "$RS_DIR/raw.txt" | head -n 1)
    [ -n "$RS_INT" ] && [ -n "$RS_TIME" ] && RS_HAS_SCHED=1 || RS_HAS_SCHED=0
    [ -n "$RS_VER" ] || RS_VER=""
    return 0
}

# one setting of a backup (also used by the WebUI)
rs_setting() {
    case "$1:$2" in
        STATS:enabled)    [ "$(ts_state)" = "enabled" ] || ts_enable ;;
        STATS:disabled)   [ "$(ts_state)" = "enabled" ] && ts_disable ;;
        STATS_SAVING:on|STATS_SAVING:off)  ts_save_mode "$2" ;;
        STATS_MODE:asn|STATS_MODE:iface)   ts_set_mode "$2" ;;
        RULES_MODE:combined|RULES_MODE:single)  rules_set_mode "$2" ;;
        WEBUI_LOCATION:vpn|WEBUI_LOCATION:addons)  [ "$(webui_location)" = "$2" ] || webui_set_location "$2" ;;
        SG_DOMAINS:on|SG_DOMAINS:off)  sgd_set "$2" ;;
        DNS_FOLLOW:on|DNS_FOLLOW:off)  dnsf_set "$2" ;;
        DNS_DEVICE:on|DNS_DEVICE:off)  dnsd_set "$2" ;;
        DNS_CACHE:*)                   dnsd_cache_set "$2" ;;
        DOM_RESOLVE:*)                 df_res_set "$2"; return $? ;;
        DNS_TLS:on|DNS_TLS:off)        dnsf_tls_set "$2" ;;
        MAIL_NOTIFY:off|MAIL_NOTIFY:daily|MAIL_NOTIFY:weekly)  mail_set "$2" ;;
        FO_VPND:on|FO_VPND:off)        fo_vpnd_set "$2" ;;
        FO_KS:on|FO_KS:off)            ks_set "$2" ;;
        EXCLUDE:*)                     ex_set "$2"; return 0 ;;
        DEVLINES:*)                    dl_set "$2"; return 0 ;;
        LANGUARD:on|LANGUARD:off)      cli_languard "$2"; return 0 ;;
        VPNWATCH:on|VPNWATCH:off)      cli_vpnwatch "$2"; return 0 ;;
        DNS_SERVER_OVPN[1-5]:*|DNS_SERVER_WGC[1-5]:*)
                                       dnsf_server_set "${1#DNS_SERVER_}" $(echo "$2" | tr ',' ' '); return $? ;;
        FO_VPND:*|FO_KS:*|STATS:*|STATS_SAVING:*|STATS_MODE:*|RULES_MODE:*|WEBUI_LOCATION:*|SG_DOMAINS:*|DNS_FOLLOW:*|DNS_DEVICE:*|DNS_TLS:*|MAIL_NOTIFY:*)   echo "Invalid value '$2' for $1 skipped."; return 0 ;;
        *)                echo "Unknown setting '$1' skipped."; return 0 ;;
    esac
    echo "Setting applied: $1 = $2."
    return 0
}

# several settings at once ("KEY=value;KEY=value"): DNS is synced once at the end
rs_settings_batch() {
    rm -f /tmp/asnmanager-dnsf.deferred
    DNSF_DEFER=1; export DNSF_DEFER
    for rsb_kv in $(echo "$1" | tr ';' ' '); do
        case "$rsb_kv" in *=*) rs_setting "${rsb_kv%%=*}" "${rsb_kv#*=}" ;; esac
    done
    DNSF_DEFER=""; export DNSF_DEFER
    if [ -f /tmp/asnmanager-dnsf.deferred ]; then
        rm -f /tmp/asnmanager-dnsf.deferred
        echo "DNS: applying all DNS settings at once ..."; dnsf_sync
        [ -s "$DNSD_ERR" ] && cat "$DNSD_ERR"
    fi
    echo "Settings restored."
    return 0
}

# rs_apply <categories: asn,schedule,failover,settings> <replace|merge>
rs_apply() {
    ra_cats=",$1,"; ra_mode="${2:-replace}"
    case "$ra_cats" in *,asn,*)
        if [ "$RS_N_ASNL" -gt 0 ]; then
            ra_list=$(tr '\n' ';' < "$RS_DIR/asn.txt" | sed 's/;$//')
            cli_import "$ra_mode" "$ra_list"
        elif [ "$ra_mode" = "replace" ]; then
            : > "$ASN_FILE"; echo "ASN list cleared (the backup has no entries). Apply rules to activate."
        fi
        if [ "$RS_N_CUS" -gt 0 ]; then
            cli_cimport "$ra_mode" "$(tr '\n' ';' < "$RS_DIR/custom.txt" | sed 's/;$//')"
        elif [ "$ra_mode" = "replace" ]; then
            [ -f "$CUSTOM_FILE" ] && : > "$CUSTOM_FILE"
        fi
        # switched-off rules (after the lists: a rule that is on in the backup stays on)
        if [ -s "$RS_DIR/off.txt" ]; then cli_offimport "$ra_mode" "$(tr '\n' ';' < "$RS_DIR/off.txt" | sed 's/;$//')"
        elif [ "$ra_mode" = "replace" ]; then rm -f "$OFF_FILE"; fi
        if [ -s "$RS_DIR/notes.txt" ]; then
            mkdir -p "$ADDON_DIR" 2>/dev/null
            if [ "$ra_mode" = "replace" ]; then cp -f "$RS_DIR/notes.txt" "$NOTES_FILE"
            else awk -F'\t' 'FILENAME == ARGV[1] { n[$1] = $0; next } !($1 in n) { print } END { for (k in n) print n[k] }' "$RS_DIR/notes.txt" "$NOTES_FILE" > "$NOTES_FILE.new" 2>/dev/null && mv -f "$NOTES_FILE.new" "$NOTES_FILE"; fi
        elif [ "$ra_mode" = "replace" ]; then
            rm -f "$NOTES_FILE"
        fi
        notes_prune ;;
    esac
    case "$ra_cats" in *,schedule,*)
        [ "$RS_HAS_SCHED" = "1" ] && cli_schedule "$RS_INT" "$RS_TIME" ;;
    esac
    case "$ra_cats" in *,failover,*)
        for ra_t in $(cut -d= -f1 "$FO_CONF" 2>/dev/null); do grep -q "^${ra_t}=" "$RS_DIR/fo.txt" || fo_set "$ra_t" ""; done
        while IFS='=' read -r ra_t ra_c; do [ -n "$ra_t" ] && fo_set "$ra_t" "$ra_c"; done < "$RS_DIR/fo.txt" ;;
    esac
    case "$ra_cats" in *,settings,*)
        rs_settings_batch "$(grep '=' "$RS_DIR/set.txt" | tr -d ' ' | tr '\n' ';')"
        if [ -s "$RS_DIR/presets.txt" ]; then
            cli_pimport "$ra_mode" "$(awk '{ printf "%s%s", (NR > 1 ? ";" : ""), $0 }' "$RS_DIR/presets.txt" | sed 's/%/%25/g; s/ /%20/g')"
        fi ;;
    esac
    [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
    return 0
}

# restore <file> [--only asn,schedule,failover,settings] [--merge]   (without --only everything in the file)
cli_restore() {
    rf="$1"; [ -f "$rf" ] || { echo "File not found: $rf"; return 1; }
    shift; rc_only=""; rc_mode="replace"
    while [ $# -gt 0 ]; do
        case "$1" in --only) rc_only="$2"; shift ;; --merge) rc_mode="merge" ;; esac
        shift
    done
    rs_scan "$rf"
    rc_all=""
    [ "$RS_HAS_ASN" = "1" ] && rc_all="asn"
    [ "$RS_HAS_SCHED" = "1" ] && rc_all="${rc_all:+$rc_all,}schedule"
    [ "$RS_HAS_FO" = "1" ] && rc_all="${rc_all:+$rc_all,}failover"
    [ "$RS_HAS_SET" = "1" ] && rc_all="${rc_all:+$rc_all,}settings"
    rc_use=""
    for rc_c in $(echo "$rc_all" | tr ',' ' '); do
        if [ -z "$rc_only" ] || echo ",$rc_only," | grep -q ",$rc_c,"; then rc_use="${rc_use:+$rc_use,}$rc_c"; fi
    done
    [ -n "$rc_use" ] || { echo "Nothing to restore (the file contains: ${rc_all:-nothing usable})."; return 1; }
    echo "Restoring: $rc_use${RS_VER:+  (backup of version $RS_VER)}"
    rs_apply "$rc_use" "$rc_mode"
    echo "Done. Apply the rules to activate the ASN list."
}

rs_ask() { echo -n "$1 [Y/n]: "; read -r rs_a; case "$rs_a" in n|N|no|NO) return 1 ;; esac; return 0; }

restore_menu() {
    rm_found=$(find /jffs /mnt /tmp/mnt -maxdepth 4 -name "asn_manager_backup_*.conf" 2>/dev/null | sort -u)
    [ -z "$rm_found" ] && { echo -e "${RED}No backup files found.${NC}"; sleep 2; return; }
    echo ""; rm_i=1
    echo "$rm_found" | while read -r rm_f; do echo -e " [$rm_i] $rm_f"; rm_i=$((rm_i + 1)); done
    echo -n "Select backup file to restore [1]: "; read -r rm_sel; [ -z "$rm_sel" ] && rm_sel=1
    rm_file=$(echo "$rm_found" | sed -n "${rm_sel}p")
    [ -f "$rm_file" ] || { echo "Not a valid choice."; sleep 1; return; }
    rs_scan "$rm_file"
    echo ""
    echo -e "${YELLOW}Backup:${NC} $rm_file${RS_VER:+  (version $RS_VER)}"
    echo "Choose what to restore:"
    rm_cats=""; rm_mode="replace"
    if [ "$RS_HAS_ASN" = "1" ]; then
        echo -n "  ASN list ($RS_N_ASN entries): [r]eplace the current list / [m]erge into it / [s]kip (r): "; read -r rm_a
        case "$rm_a" in s|S) ;; m|M) rm_mode="merge"; rm_cats="asn" ;; *) rm_cats="asn" ;; esac
    fi
    if [ "$RS_HAS_SCHED" = "1" ]; then
        rs_ask "  Auto-refresh schedule (every $RS_INT day(s) at $RS_TIME)?" && rm_cats="${rm_cats:+$rm_cats,}schedule"
    fi
    if [ "$RS_HAS_FO" = "1" ]; then
        rs_ask "  Failover chains ($RS_N_FO; chains not in the backup are removed)?" && rm_cats="${rm_cats:+$rm_cats,}failover"
    fi
    if [ "$RS_HAS_SET" = "1" ]; then
        echo "  Settings in the backup:"; sed 's/^/     /' "$RS_DIR/set.txt"
        rs_ask "  Restore these settings?" && rm_cats="${rm_cats:+$rm_cats,}settings"
    fi
    if [ -z "$rm_cats" ]; then echo "Nothing selected."; sleep 1; return; fi
    rs_ask "Restore now ($rm_cats)?" || return
    echo ""
    rs_apply "$rm_cats" "$rm_mode"
    echo -e "\n${GREEN}Done.${NC} Run option [7] to apply the ASN rules."
    sleep 3
}

backup_restore_menu() {
    clear
    echo -e "${YELLOW}--- Backup & Restore Configuration ---${NC}"
    USB_DIRS=$(ls -d /mnt/* /tmp/mnt/* 2>/dev/null | grep -v '\*')
    echo -e " [1] Export Backup to Internal (/jffs/)"
    [ -n "$USB_DIRS" ] && echo -e " [2] Export Backup to External USB (Folder: ASNmanager)"
    echo -e " [3] Import Backup (Restore) - you choose what to restore"
    echo -e " [0] Cancel"
    echo "     A backup contains: ASN list, auto-refresh schedule, failover chains, settings."
    echo ""
    echo -n "Select option [0-3]: "
    read -r b_opt
    case "$b_opt" in
        1) BACKUP_DIR="/jffs" ;;
        2)
            [ -n "$USB_DIRS" ] && set -- $USB_DIRS && BACKUP_DIR="${1}/ASNmanager" && mkdir -p "$BACKUP_DIR"
            ;;
        3) restore_menu; return ;;
        *) return ;;
    esac
    BACKUP_FILE=$(backup_write "$BACKUP_DIR")
    echo -e "${GREEN}Backup created at:${NC} ${CYAN}$BACKUP_FILE${NC}"
    sleep 2
}

cleanup_rules() {
    for active_set in $(ipset list -n | grep -E "^ASNU?_"); do
        dest_name=$(echo "$active_set" | sed -E 's/^ASNU?_([^_]+).*/\1/')
        info=$(get_target_info "$dest_name")
        
        if [ -n "$info" ]; then
            TABLE=$(echo "$info" | cut -d' ' -f1)
            FWMARK_VAL=$(echo "$info" | cut -d' ' -f2)
            FWMARK="${FWMARK_VAL}/${MARK_MASK}"
            
            iptables -t mangle -S PREROUTING 2>/dev/null | grep "match-set $active_set " | sed 's/^-A /-D /' | while read -r rule; do
                iptables -t mangle $rule 2>/dev/null
            done
            iptables -t mangle -S OUTPUT 2>/dev/null | grep "match-set $active_set " | sed 's/^-A /-D /' | while read -r rule; do
                iptables -t mangle $rule 2>/dev/null
            done
            
            while ip rule del fwmark "$FWMARK" 2>/dev/null; do :; done
            mark_old_rules_del "$FWMARK_VAL"
            
            case "$dest_name" in
                OVPN*|WGC*)
                    ip route flush table "$TABLE" 2>/dev/null
                    ;;
            esac
        fi
        
        ipset flush "$active_set" 2>/dev/null
        ipset destroy "$active_set" 2>/dev/null
    done
}

uninstall_menu() {
    clear
    echo -e "${RED}--- Uninstall ASN Manager ---${NC}"
    echo -n "Are you ABSOLUTELY sure you want to completely uninstall ASN Manager? (y/n): "
    read -r final_conf
    case "$final_conf" in
        [Yy]*)
            # Backups (.conf) in /jffs and on USB devices: ask first
            bk_files=$(find /jffs /tmp/mnt -maxdepth 4 -name 'asn_manager_backup_*.conf' 2>/dev/null)
            bk_del=0
            if [ -n "$bk_files" ]; then
                echo -n "Also delete the $(echo "$bk_files" | grep -c .) backup file(s) (.conf) in /jffs and on USB devices? (y/N): "
                read -r bk_ans
                case "$bk_ans" in [Yy]*) bk_del=1 ;; esac
            fi

            # Stop the traffic statistics and remove its rules / saved numbers (its rules reference the ASN sets)
            ts_purge >/dev/null 2>&1
            fo_purge >/dev/null 2>&1
            ep_purge >/dev/null 2>&1
            st_cleanup >/dev/null 2>&1
            rm -f "$ADDON_DIR/sg_domains"; sgd_write >/dev/null 2>&1; rm -f "$SGD_LOG"; rm -f "$DNSF_FLAG" "$DNSD_FLAG" "$DNSF_TLS_FLAG"; dnsf_sync >/dev/null 2>&1
            cu_purge >/dev/null 2>&1
            ex_clear; rm -f "$EX_FILE"
            dl_clear; rm -f "$DL_FILE" "$LG_OFF" "$VW_OFF"; vw_hook_del
            rm -f /tmp/asn_groups.txt
            # safemode: self-test, flags, boot hook
            sm_p=$(cat "$SM_PID" 2>/dev/null); [ -n "$sm_p" ] && kill "$sm_p" 2>/dev/null
            rm -f "$SM_RT" "$SM_FLAG" "$SM_PID" "$SM_ROLLED" "$SM_NOTUS" "$SM_LAST"
            [ -f "$SERVICES_START" ] && sed -i "/# ${SM_HOOK}\$/d; /# ${EB_HOOK}\$/d" "$SERVICES_START"
            [ -f "$DNSMASQ_POSTCONF" ] && sed -i "/# ${DP_HOOK}\$/d" "$DNSMASQ_POSTCONF"

            # Clean up kernel iptables rules, ipsets, and ip rules completely
            cleanup_rules
            
            # Remove WebUI page, menu entry and hooks
            webui_uninstall >/dev/null 2>&1
            sc_remove; rm -f "$SC_OFF"

            # Remove cronjob, cache and associated files
            cru d ASN_Worker 2>/dev/null
            rm -f "$DF_EXT" "$DF_RES"; df_cron_sync >/dev/null 2>&1
            sed -i '/cru [ad] ASN_Worker/d' "/jffs/scripts/services-start" 2>/dev/null
            sed -i '/asn-bypass-worker.sh/d' "/jffs/scripts/services-start" 2>/dev/null
            for f in /jffs/scripts/services-start /jffs/scripts/service-event /jffs/scripts/services-stop; do
                [ -f "$f" ] && [ -z "$(grep -v '^#!/bin/sh$' "$f" | grep -v '^[[:space:]]*$')" ] && rm -f "$f"
            done
            rm -f /tmp/asn_[0-9]*.txt /tmp/asn_counts.txt /tmp/asn_progress.txt /tmp/asn_failed.txt /tmp/ASNmanager-*.tmp /tmp/ASNmanager-update.sh 2>/dev/null
            rm -rf "/jffs/scripts/asn_cache" 2>/dev/null
            rm -f "$ASN_FILE" "$CUSTOM_FILE" "$CUSTOM_FILE.seq" "$NAMES_FILE" "$NOTES_FILE" "$SCHEDULE_FILE" "$STATS_FILE" "$WORKER_SCRIPT" "$SCRIPT_PATH" "$SCRIPT_PATH.bak" "$SCRIPT_PATH.new" 2>/dev/null
            rm -rf /tmp/${WEBUI_NS}-* /tmp/asnm_* /tmp/asn_display_*.tmp /tmp/asn_sec_*.tmp /tmp/asnstats 2>/dev/null
            [ $bk_del -eq 1 ] && echo "$bk_files" | while read -r bk_f; do [ -n "$bk_f" ] && rm -f "$bk_f"; done
            for bk_d in /tmp/mnt/*/ASNmanager /tmp/mnt/*/*/ASNmanager; do [ -d "$bk_d" ] && rmdir "$bk_d" 2>/dev/null; done
            rmdir "$ADDON_DIR" 2>/dev/null

            echo -e "\n${GREEN}ASN Manager successfully uninstalled. All rules, caches, WebUI files and hooks removed.${NC}"
            if [ $bk_del -eq 0 ] && [ -n "$bk_files" ]; then
                echo -e "${YELLOW}Backups kept:${NC}"; echo "$bk_files" | sed 's/^/  /'
            fi
            exit 0
            ;;
    esac
}

prompt_destination() {
    echo ""
    echo -e "${YELLOW}Select Target Interface for ASN(s):${NC}"
    echo -e " [1]  WAN / WAN1 (Primary Gateway)"
    echo -e " [2]  WAN2 (Secondary Dual-WAN Gateway)"
    echo -e " [3]  OpenVPN Client 1 (OVPN1)"
    echo -e " [4]  OpenVPN Client 2 (OVPN2)"
    echo -e " [5]  OpenVPN Client 3 (OVPN3)"
    echo -e " [6]  OpenVPN Client 4 (OVPN4)"
    echo -e " [7]  OpenVPN Client 5 (OVPN5)"
    echo -e " [8]  WireGuard Client 1 (WGC1)"
    echo -e " [9]  WireGuard Client 2 (WGC2)"
    echo -e " [10] WireGuard Client 3 (WGC3)"
    echo -e " [11] WireGuard Client 4 (WGC4)"
    echo -e " [12] WireGuard Client 5 (WGC5)"
    echo -e " [0]  Cancel"
    echo -n "Choice [0-12] (Default: 1 - WAN1): "
    read -r dest_opt
    case "$dest_opt" in
        0)  SELECTED_DEST="CANCEL" ;;
        2)  SELECTED_DEST="WAN2" ;;
        3)  SELECTED_DEST="OVPN1" ;;
        4)  SELECTED_DEST="OVPN2" ;;
        5)  SELECTED_DEST="OVPN3" ;;
        6)  SELECTED_DEST="OVPN4" ;;
        7)  SELECTED_DEST="OVPN5" ;;
        8)  SELECTED_DEST="WGC1" ;;
        9)  SELECTED_DEST="WGC2" ;;
        10) SELECTED_DEST="WGC3" ;;
        11) SELECTED_DEST="WGC4" ;;
        12) SELECTED_DEST="WGC5" ;;
        *)  SELECTED_DEST="WAN1" ;;
    esac
}

prompt_source_ip() {
    echo -n "Enter Source IP(s) for device-specific routing [e.g. 192.168.1.50 or 192.168.1.50,192.168.1.60, blank = ALL devices]: "
    read -r SELECTED_SRC_IP
    SELECTED_SRC_IP=$(echo "$SELECTED_SRC_IP" | tr -d ' ')
    SELECTED_SRC_IP=$(norm_src "$SELECTED_SRC_IP")
    if [ -n "$SELECTED_SRC_IP" ] && ! is_valid_src "$SELECTED_SRC_IP"; then
        echo -e "${RED}Invalid IP format! Applying globally instead.${NC}"
        SELECTED_SRC_IP=""
        sleep 2
    fi
}

service_presets() {
    clear
    echo -e "${YELLOW}--- Add service presets (ASNs and domains) ---${NC}"
    print_presets
    echo -e " [0]  Cancel"
    echo ""
    echo -n "Select preset [0-${PRESET_COUNT}]: "
    read -r p_opt
    PRESET_ASNS=$(preset_asns "$p_opt")
    [ -z "$PRESET_ASNS" ] && return
    if preset_wide "$p_opt"; then
        echo -e "${YELLOW}Careful: a large share of the internet runs through these networks (cloud / CDN / hosting).${NC}"
        echo -e "${YELLOW}Routing them moves the traffic of many other services and websites as well.${NC}"
        echo -n "Add anyway? (y/N): "; read -r p_ok
        case "$p_ok" in [Yy]*) ;; *) return ;; esac
    fi

    prompt_destination
    [ "$SELECTED_DEST" = "CANCEL" ] && return
    prompt_source_ip

    # ASNs and domains: the same way as "add" (a domain becomes a domain entry)
    if [ -n "$SELECTED_SRC_IP" ]; then cli_add "$SELECTED_DEST" $PRESET_ASNS --src "$SELECTED_SRC_IP"; else cli_add "$SELECTED_DEST" $PRESET_ASNS; fi >/dev/null
    echo -e "${GREEN}Preset assigned successfully! Run option [7] to apply rules.${NC}"
    sleep 2
}

remove_menu() {
    clear
    echo -e "${YELLOW}--- Remove ASN or Service Preset ---${NC}"
    echo -e " [1] Remove Individual ASN"
    echo -e " [2] Remove Service Preset"
    echo -e " [3] Clear ALL ASNs & Reset List"
    echo -e " [0] Cancel"
    echo ""
    echo -n "Select option [0-3]: "
    read -r r_opt
    case "$r_opt" in
        1)
            echo -n "Enter ASN number or entry ID to remove (e.g. 15169 or C1 - IDs are shown in option [1]): "
            read -r rem_asn
            [ -n "$rem_asn" ] && cli_remove "$rem_asn" >/dev/null
            echo -e "${GREEN}Removed. Run option [7] to apply rules.${NC}"
            ;;
        2)
            clear
            echo -e "${YELLOW}--- Remove Service Preset ---${NC}"
            print_presets
            echo -e " [0]  Cancel"
            echo ""
            echo -n "Select preset to remove [0-${PRESET_COUNT}]: "
            read -r p_rem
            REM_ASNS=$(preset_asns "$p_rem")
            [ -z "$REM_ASNS" ] && return
            cli_remove $REM_ASNS >/dev/null
            echo -e "${GREEN}Preset entries removed! Run option [7] to apply rules.${NC}"
            ;;
        3)
            echo -e "${RED}This removes ALL entries: $(grep -c . "$ASN_FILE" 2>/dev/null || echo 0) ASN(s) and $(grep -c . "$CUSTOM_FILE" 2>/dev/null || echo 0) IP / domain entry(ies), with their notes.${NC}"
            echo -n "Type DELETE to confirm: "; read -r cl_word
            if [ "$cl_word" = "DELETE" ]; then
                cli_clear >/dev/null; > "$STATS_FILE"
                echo -e "${GREEN}All entries cleared. Run option [7] to remove the active rules.${NC}"
            else
                echo "Nothing removed."
            fi
            ;;
    esac
    sleep 2
}

is_remote_newer() {
    awk -v cur="$1" -v rem="$2" '
    BEGIN {
        split(cur, c, "."); split(rem, r, ".");
        for (i = 1; i <= 3; i++) {
            c[i] = c[i] + 0; r[i] = r[i] + 0;
            if (r[i] > c[i]) exit 0;
            if (r[i] < c[i]) exit 1;
        }
        exit 1;
    }' 2>/dev/null
}

check_menu_update() {
    UPDATE_NOTICE=""
    TMP_CHECK="/tmp/ASNmanager-menu-check.tmp"
    rm -f "$TMP_CHECK" 2>/dev/null
    FETCH_URL="https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/main/ASNmanager.sh"

    # only the first 2 KB: the version is in line 15 (the whole script is over 500 KB - it was loaded at every menu redraw)
    if gh_get --connect-timeout 1 -m 10 -r 0-2047 "$FETCH_URL?t=$(date +%s)" -o "$TMP_CHECK" && [ -s "$TMP_CHECK" ]; then
        sed -i 's/\r$//' "$TMP_CHECK" 2>/dev/null
        REMOTE_VERSION=$(grep -m 1 "^SCRIPT_VERSION=" "$TMP_CHECK" | cut -d'"' -f2 | tr -d '\r')
        if [ -n "$REMOTE_VERSION" ] && is_remote_newer "$SCRIPT_VERSION" "$REMOTE_VERSION"; then
            UPDATE_NOTICE=" ${GREEN}(New v${REMOTE_VERSION} available!)${NC}"
        fi
    fi
    rm -f "$TMP_CHECK" 2>/dev/null
}

update_self() {
    clear
    echo -e "${YELLOW}--- Updating ASN Manager on GitHub ---${NC}"
    echo -e "Installed Version: ${CYAN}v${SCRIPT_VERSION}${NC}"
    echo -e "${CYAN}Checking GitHub for available script updates...${NC}\n"
    
    TMP_SCRIPT="/tmp/ASNmanager-update.sh"
    rm -f "$TMP_SCRIPT" 2>/dev/null
    FETCH_URL="https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/main/ASNmanager.sh"

    if gh_get --connect-timeout 10 -m 60 "$FETCH_URL?t=$(date +%s)" -o "$TMP_SCRIPT" && [ -s "$TMP_SCRIPT" ]; then
        sed -i 's/\r$//' "$TMP_SCRIPT" 2>/dev/null
        REMOTE_VERSION=$(grep -m 1 "^SCRIPT_VERSION=" "$TMP_SCRIPT" | cut -d'"' -f2 | tr -d '\r')
        if [ "$SCRIPT_VERSION" = "$REMOTE_VERSION" ]; then
            echo -e "${GREEN}You are already running the latest version (v${SCRIPT_VERSION}).${NC}"
        elif is_remote_newer "$SCRIPT_VERSION" "$REMOTE_VERSION"; then
            echo -e "New version available: ${GREEN}v${REMOTE_VERSION}${NC}"
            echo -n "Do you want to update now? (y/n): "
            read -r confirm
            case "$confirm" in
                [Yy]*)
                    rm -f "$TMP_SCRIPT" 2>/dev/null
                    # same way as the WebUI: signature, syntax check, backup, old version back if the new one does not start
                    if cli_update; then
                        sleep 1
                        exec /bin/sh "$SCRIPT_PATH"
                    fi
                    ;;
            esac
        else
            echo -e "${GREEN}Your version is newer than GitHub.${NC}"
        fi
    else
        echo -e "${RED}Update check failed! Could not reach GitHub.${NC}"
    fi
    rm -f "$TMP_SCRIPT" 2>/dev/null
    echo "" && echo -n "Press Enter to return..." && read -r _
}

show_menu() {
    clear
    load_schedule
    check_menu_update

    echo -e "${CYAN}================================================================${NC}"
    echo -e "${GREEN}"
    echo -e "  _   ___ _  _   __  __   _   _  _   _   ___ ___  ___ "
    echo -e " /_\\ / __| \\| | |  \\/  | /_\\ | \\| | /_\\ / __| __|| _ \\"
    echo -e "/ _ \\\\__ \\ .' | | |\\/| |/ _ \\| .' |/ _ \\ (_ | _| |   /"
    echo -e "/_/ \\_\\___/_|\\_| |_|  |_/_/ \\_\\_|\\_/_/ \\_\\___|___||_|_\\"
    echo -e "${NC}"
    echo -e "${YELLOW}              === ASN MANAGER v${SCRIPT_VERSION} ===${NC}"
    echo -e "${CYAN}================================================================${NC}"
    webui_enabled && WEBUI_STATE="${GREEN}Enabled${NC}" || WEBUI_STATE="${RED}Disabled${NC}"
    FO_N=$(grep -c '=' "$FO_CONF" 2>/dev/null); FO_N=${FO_N:-0}
    echo -e "${YELLOW} ASNs${NC}"
    echo -e " [1]  Show ASN list & routing targets"
    echo -e " [2]  Add ASN(s) - target interface & source devices"
    echo -e " [3]  Find ASN for domain / IP (find, add & delete)"
    echo -e " [4]  Add service presets (AWS, Netflix, Gaming, Streaming ...)"
    echo -e " [5]  Edit ASN (target / source devices)"
    echo -e " [6]  Remove ASN or service preset"
    echo -e "${YELLOW} Rules & automation${NC}"
    echo -e " [7]  Build & apply routing rules"
    echo -e " [8]  Auto-refresh schedule (every ${INTERVAL}d @ ${TIME_VAL})"
    echo -e " [9]  Failover chains (${FO_N} configured)"
    echo -e "${YELLOW} Check & diagnose${NC}"
    echo -e " [10] Routing check & tunnel protection"
    echo -e " [11] ipset status & subnet count per ASN"
    echo -e " [12] Test routing of an IP or domain"
    echo -e " [13] Traceroute to an IP or domain"
    echo -e " [14] Interface IP addresses & countries"
    echo -e " [15] Speed test of a target interface"
    echo -e "${YELLOW} ASN Manager${NC}"
    echo -e " [16] WebUI tab (${WEBUI_STATE})"
    echo -e " [17] Backup & restore (internal / USB)"
    echo -e " [18] Update ASN Manager${UPDATE_NOTICE}"
    echo -e " [19] Job status & rescue"
    echo -e " [20] Uninstall ASN Manager"
    echo -e " [e]  Exit"
    echo -e "${CYAN}----------------------------------------------------------------${NC}"
    echo -n "Select an option [1-20, e]: "
}

# menu number -> action (the order of the menu is defined here and in show_menu only)
menu_action() {
    case "$1" in
        1) echo list ;;      2) echo add ;;       3) echo find ;;      4) echo presets ;;   5) echo edit ;;      6) echo remove ;;
        7) echo apply ;;     8) echo schedule ;;  9) echo failover ;;
        10) echo check ;;    11) echo ipset ;;    12) echo test ;;     13) echo trace ;;    14) echo ifips ;;    15) echo speed ;;
        16) echo webui ;;    17) echo backup ;;   18) echo update ;;   19) echo job ;;      20) echo uninstall ;;
        e|E|0) echo exit ;;
    esac
}

rebuild_worker() {
    if [ ! -s "$ASN_FILE" ]; then
        echo -e "${RED}Error: ASN list is empty. Add ASNs first.${NC}"
        return 1
    fi

    cat << 'WORKER_EOF' > "$WORKER_SCRIPT"
#!/bin/sh
ASN_FILE="/jffs/scripts/asn_list.txt"
STATS_FILE="/tmp/asn_counts.txt"
CACHE_DIR="/jffs/scripts/asn_cache"
EXEC_MODE="$1"

mkdir -p "$CACHE_DIR"
# the WAN values from nvram once (not once per ASN)
NV_W0=$(nvram get wan0_ifname 2>/dev/null); NV_W1=$(nvram get wan1_ifname 2>/dev/null); NV_I0=$(nvram get wan0_ipaddr 2>/dev/null); NV_I1=$(nvram get wan1_ipaddr 2>/dev/null); NV_OK=1
# 1 = one combined set + one marking rule per target / source group (cheap per packet), 0 = one set + one rule per ASN
UNION=1; [ -f /jffs/addons/asnmanager/rules.single ] && UNION=0
UGROUPS=/tmp/asn_groups.txt; : > "$UGROUPS"; UGN=0; DONE_DESTS=" "

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# ASNM_TIME=1: time of each step (read by "apply")
wt() { [ -n "$ASNM_TIME" ] && echo "$(cut -d' ' -f1 /proc/uptime) $1" >> /tmp/asnmanager-time.log; return 0; }
[ -n "$ASNM_TIME" ] && export ASNM_TIME_LOG=1
wt "worker started"
# sets AdGuard Home still names (its ipset file is on the USB device - at boot it may be mounted only now)
[ -x /jffs/scripts/ASNmanager.sh ] && /jffs/scripts/ASNmanager.sh aghguard >/dev/null 2>&1
# safemode (self-test rolled the rules back): nothing until Apply / "safemode off" / the next reboot
[ -f /tmp/asnmanager-safemode ] && exit 0
# no ASNs: only the custom entries (IP/CIDR, domains) may be left
[ ! -s "$ASN_FILE" ] && { [ -x /jffs/scripts/ASNmanager.sh ] && /jffs/scripts/ASNmanager.sh custom apply >/dev/null 2>&1; exit 0; }
# domain sets and their marking rules first (also before the internet wait at boot): what dnsmasq learned stays
# (only at boot / by the schedule: started by the user they are in place already, "custom apply" below builds them)
[ -z "$ASN_QUICK" ] && [ -x /jffs/scripts/ASNmanager.sh ] && /jffs/scripts/ASNmanager.sh custom early >/dev/null 2>&1
wt "worker: domain entries first (custom early - not when started by the user)"

# Better DNS & Internet check for boot
n=0
nmax=45; [ -n "$ASN_QUICK" ] && nmax=5      # started by the user (WebUI / menu): do not wait minutes
until ping -c 1 -W 2 github.com >/dev/null 2>&1 || ping -c 1 -W 2 google.com >/dev/null 2>&1; do
    n=$((n+1)); [ $n -ge $nmax ] && break; sleep 2
done
wt "worker: internet check ($n retries)"

> "$STATS_FILE"
> /tmp/asn_failed.txt
ASN_TOTAL=$(grep -c ':' "$ASN_FILE")
ASN_NUM=0
get_ifname() {
    case "$1" in
        WAN|WAN1) if [ -n "$NV_OK" ]; then echo "$NV_W0"; else echo "$(nvram get wan0_ifname 2>/dev/null)"; fi ;;
        WAN2)     if [ -n "$NV_OK" ]; then echo "$NV_W1"; else echo "$(nvram get wan1_ifname 2>/dev/null)"; fi ;;
        OVPN1)    echo "tun11" ;; OVPN2) echo "tun12" ;; OVPN3) echo "tun13" ;; OVPN4) echo "tun14" ;; OVPN5) echo "tun15" ;;
        WGC1)     echo "wgc1" ;; WGC2) echo "wgc2" ;; WGC3) echo "wgc3" ;; WGC4) echo "wgc4" ;; WGC5) echo "wgc5" ;;
        *)        echo "" ;;
    esac
}
check_iface_up() {
    case "$1" in
        WAN|WAN1)
            if [ -n "$NV_OK" ]; then wan_unit=$NV_W0; else wan_unit=$(nvram get wan0_ifname 2>/dev/null); fi
            [ -n "$wan_unit" ] && ip addr show dev "$wan_unit" 2>/dev/null | grep -q "inet " && return 0
            if [ -n "$NV_OK" ]; then wan_ip=$NV_I0; else wan_ip=$(nvram get wan0_ipaddr 2>/dev/null); fi
            [ -n "$wan_ip" ] && [ "$wan_ip" != "0.0.0.0" ] && return 0
            return 1
            ;;
        WAN2)
            if [ -n "$NV_OK" ]; then wan_unit=$NV_W1; else wan_unit=$(nvram get wan1_ifname 2>/dev/null); fi
            [ -n "$wan_unit" ] && ip addr show dev "$wan_unit" 2>/dev/null | grep -q "inet " && return 0
            if [ -n "$NV_OK" ]; then wan_ip=$NV_I1; else wan_ip=$(nvram get wan1_ipaddr 2>/dev/null); fi
            [ -n "$wan_ip" ] && [ "$wan_ip" != "0.0.0.0" ] && return 0
            return 1
            ;;
        *)
            dev=$(get_ifname "$1")
            [ -n "$dev" ] && ip addr show dev "$dev" 2>/dev/null | grep -q "inet " && return 0
            return 1
            ;;
    esac
}
MARK_MASK=0xff00        # same as the main script: exact target value in the mark field, first matching rule wins
get_info() {
    case "$1" in
        WAN|WAN1) echo "254 0x8000 9990" ;;
        WAN2)     echo "216 0x7200 9890" ;;
        OVPN1)    echo "111 0x1000 9991" ;; OVPN2) echo "112 0x2000 9992" ;; OVPN3) echo "113 0x3000 9993" ;; OVPN4) echo "114 0x4000 9994" ;; OVPN5) echo "115 0x5000 9995" ;;
        WGC1)     echo "211 0x6100 9996" ;; WGC2) echo "212 0x6200 9997" ;; WGC3) echo "213 0x6300 9998" ;; WGC4) echo "214 0x6400 9999" ;; WGC5) echo "215 0x6500 10000" ;;
        *)        echo "" ;;
    esac
}
fetch_asn_prefixes() {
    asn="$1"
    tmp_file="/tmp/asn_${asn}.txt"
    cache_file="$CACHE_DIR/${asn}.txt"
    prefixes=""
    
    # Use cache instantly if not forced and cache exists
    if [ "$EXEC_MODE" != "force" ] && [ -s "$cache_file" ]; then
        cp "$cache_file" "$tmp_file"
        return
    fi

    if [ "$asn" = "16509" ] || [ "$asn" = "14618" ]; then
        prefixes=$(curl -fsSk --connect-timeout 6 -m 10 "https://ip-ranges.amazonaws.com/ip-ranges.json" 2>/dev/null | grep -oE '"ip_prefix": "[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}/[0-9]{1,2}"' | cut -d'"' -f4 | sort -u)
    fi
    # ipverse: the repository was renamed (asn-ip -> as-ip-blocks, 01/2026) and the file is called .txt now (comment lines are skipped)
    [ -z "$prefixes" ] && prefixes=$(curl -fsSk --connect-timeout 6 -m 10 "https://raw.githubusercontent.com/ipverse/as-ip-blocks/master/as/${asn}/ipv4-aggregated.txt" 2>/dev/null | grep -E '^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}/[0-9]{1,2}$' | sort -u)
    [ -z "$prefixes" ] && prefixes=$(curl -fsSk --connect-timeout 8 -m 25 -A "Mozilla/5.0" "https://stat.ripe.net/data/announced-prefixes/data.json?resource=AS${asn}" 2>/dev/null | tr ',' '\n' | grep -oE '"prefix":"[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}/[0-9]{1,2}"' | cut -d'"' -f4 | sort -u)
    [ -z "$prefixes" ] && prefixes=$(curl -fsSk --connect-timeout 6 -m 10 -A "Mozilla/5.0" "https://api.hackertarget.com/aslookup/?q=AS${asn}" 2>/dev/null | grep -E '^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}/[0-9]{1,2}$' | sort -u)
    
    if [ -n "$prefixes" ]; then
        echo "$prefixes" > "$tmp_file"
        cp "$tmp_file" "$cache_file" 2>/dev/null
    elif [ -s "$cache_file" ]; then
        # Fallback to cache if download failed to prevent 0 subnets
        cp "$cache_file" "$tmp_file"
    else
        > "$tmp_file"
    fi
}

# Clean up before building
for active_set in $(ipset list -n | grep -E "^ASNU?_"); do
    dest_name=$(echo "$active_set" | sed -E 's/^ASNU?_([^_]+).*/\1/')
    info=$(get_info "$dest_name")
    
    if [ -n "$info" ]; then
        TABLE=$(echo "$info" | cut -d' ' -f1)
        FWMARK_VAL=$(echo "$info" | cut -d' ' -f2)
        FWMARK="${FWMARK_VAL}/${MARK_MASK}"
        
        iptables -t mangle -S PREROUTING 2>/dev/null | grep "match-set $active_set " | sed 's/^-A /-D /' | while read -r rule; do
            iptables -t mangle $rule 2>/dev/null
        done
        iptables -t mangle -S OUTPUT 2>/dev/null | grep "match-set $active_set " | sed 's/^-A /-D /' | while read -r rule; do
            iptables -t mangle $rule 2>/dev/null
        done
        
        # the routing rule and the table of the target stay: removed and built again they left a gap of seconds in
        # which marked traffic (and a device line on this target) went over the normal way - also past the kill switch
        while ip rule del fwmark "${FWMARK_VAL}/${FWMARK_VAL}" 2>/dev/null; do :; done
    fi
    
    ipset flush "$active_set" 2>/dev/null
    ipset destroy "$active_set" 2>/dev/null
done

[ "$EXEC_MODE" = "force" ] && echo -e "${YELLOW}Downloading fresh ASN data from internet...${NC}" || echo -e "${YELLOW}Restoring ASN data from local cache...${NC}"

# build order: rules are inserted at the top and the first matching rule wins, so the targets are built from the
# highest prio number to the lowest - an address in ASNs of two targets goes where it went before v3.4.0
ASN_ORDER=/tmp/asn_order.txt
o_n=0
while IFS=':' read -r o_asn o_dest o_src; do
    [ -n "$o_asn" ] || continue
    o_n=$((o_n + 1)); o_p=$(get_info "$o_dest" | cut -d' ' -f3)
    printf '%s\t%s\t%s:%s:%s\n' "${o_p:-0}" "$o_n" "$o_asn" "$o_dest" "$o_src"
done < "$ASN_FILE" | sort -t "$(printf '\t')" -k1,1nr -k2,2n | cut -f3 > "$ASN_ORDER"
while IFS=':' read -r asn dest src_ip; do
    [ -z "$asn" ] || [ -z "$dest" ] && continue
    info=$(get_info "$dest")
    [ -z "$info" ] && continue
    ASN_NUM=$((ASN_NUM + 1))
    echo "$ASN_NUM $ASN_TOTAL $asn $dest" > /tmp/asn_progress.txt
    TABLE=$(echo "$info" | cut -d' ' -f1)
    FWMARK_VAL=$(echo "$info" | cut -d' ' -f2)
    FWMARK="${FWMARK_VAL}/${MARK_MASK}"
    PRIO=$(echo "$info" | cut -d' ' -f3)

    fetch_asn_prefixes "$asn"
    tmp_file="/tmp/asn_${asn}.txt"
    
    src_text=""
    [ -n "$src_ip" ] && src_text=" [Src: ${src_ip}]"

    if [ -s "$tmp_file" ]; then
        asn_cnt=$(wc -l < "$tmp_file" | tr -d ' ')
        echo "${asn}:${dest}:${asn_cnt}" >> "$STATS_FILE"
        IPSET_NAME="ASN_${dest}_${asn}"
        ipset create "$IPSET_NAME" hash:net family inet hashsize 1024 maxelem 65536 2>/dev/null
        ipset flush "$IPSET_NAME" 2>/dev/null
        awk -v set="$IPSET_NAME" '{print "add " set " " $1}' "$tmp_file" | ipset restore 2>/dev/null

        # with a failover chain the rules are needed while the target is offline as well (the chain decides where the traffic goes)
        # (kill switch: also for a VPN line that is down - its rules then block the traffic)
        if check_iface_up "$dest" || grep -q "^$(echo "$dest" | sed 's/^WAN$/WAN1/')=" /jffs/addons/asnmanager/failover.conf 2>/dev/null || \
           { case "$dest" in OVPN*|WGC*) [ -f /jffs/addons/asnmanager/killswitch ] ;; *) false ;; esac; }; then
            iface_dev=$(get_ifname "$dest")
            
            # routing rule and table of this target: once per target
            case "$DONE_DESTS" in *" $dest "*) ;; *)
                DONE_DESTS="$DONE_DESTS$dest "
                while ip rule del fwmark "${FWMARK_VAL}/${FWMARK_VAL}" 2>/dev/null; do :; done
                # only when it is missing (a failover may point it to its fallback right now - that stays)
                ip rule show 2>/dev/null | grep -q "fwmark ${FWMARK} " || ip rule add from 0/0 fwmark "$FWMARK" table "$TABLE" prio "$PRIO"
                if [ -n "$iface_dev" ]; then
                    case "$dest" in
                        OVPN*|WGC*)
                            ip route show table "$TABLE" 2>/dev/null | grep -q "^default" || ip route add default dev "$iface_dev" table "$TABLE" 2>/dev/null
                            ;;
                    esac
                fi ;;
            esac

            rule_done=0
            if [ "$UNION" = "1" ]; then
                # all ASNs of the same target and source devices share ONE set and ONE rule
                gkey="${dest}|${src_ip}"
                gname=$(awk -F'\t' -v k="$gkey" '$1 == k { print $2; exit }' "$UGROUPS")
                if [ -z "$gname" ]; then
                    UGN=$((UGN + 1)); gname="ASNU_${dest}_${UGN}"
                    ipset create "$gname" hash:net family inet hashsize 4096 maxelem 524288 2>/dev/null
                    ipset flush "$gname" 2>/dev/null
                    printf '%s\t%s\n' "$gkey" "$gname" >> "$UGROUPS"
                    if [ -n "$src_ip" ]; then
                        iptables -t mangle -I PREROUTING 1 -s "$src_ip" -m set --match-set "$gname" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$FWMARK"
                    else
                        iptables -t mangle -I PREROUTING 1 -m set --match-set "$gname" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$FWMARK"
                        iptables -t mangle -I OUTPUT 1 -m set --match-set "$gname" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$FWMARK"
                    fi
                fi
                # overlapping prefixes of two ASNs are fine (-exist); the set is filled while its rule is already active
                awk -v set="$gname" '{print "add " set " " $1}' "$tmp_file" | ipset restore -exist 2>/dev/null && rule_done=1
            fi
            if [ "$rule_done" = "0" ]; then
                # one rule per ASN (also the fallback if the combined set could not be filled)
                if [ -n "$src_ip" ]; then
                    iptables -t mangle -I PREROUTING 1 -s "$src_ip" -m set --match-set "$IPSET_NAME" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$FWMARK"
                else
                    iptables -t mangle -I PREROUTING 1 -m set --match-set "$IPSET_NAME" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$FWMARK"
                    iptables -t mangle -I OUTPUT 1 -m set --match-set "$IPSET_NAME" dst -m mark --mark "0/$MARK_MASK" -j MARK --set-mark "$FWMARK"
                fi
            fi
        fi
        
        [ -t 1 ] && echo -e " ${GREEN}[OK]${NC} AS${asn} -> ${dest}${src_text} ${CYAN}(${asn_cnt} subnets)${NC}"
        rm -f "$tmp_file"
        
        # Prevent API Ban: Sleep 1 sec between downloads (only in force mode)
        [ "$EXEC_MODE" = "force" ] && sleep 1
    else
        [ -t 1 ] && echo -e " ${RED}[FAIL]${NC} AS${asn} -> ${dest}${src_text} ${RED}(0 subnets found)${NC}"
        echo "${asn}:${dest}" >> /tmp/asn_failed.txt
    fi
done < "$ASN_ORDER"
rm -f "$ASN_ORDER" /tmp/asn_progress.txt
wt "worker: ASN sets and rules ($ASN_TOTAL ASNs)"
# custom entries (IP/CIDR into the combined sets, domain rules)
[ -x /jffs/scripts/ASNmanager.sh ] && /jffs/scripts/ASNmanager.sh custom apply >/dev/null 2>&1
wt "worker: entries again (custom apply)"
# VPN servers always via WAN (tunnel protection), also after a scheduled run
[ -x /jffs/scripts/ASNmanager.sh ] && /jffs/scripts/ASNmanager.sh guard >/dev/null 2>&1
wt "worker: tunnel protection"
# the ASN list these sets were built from (RAM): "apply" can then skip the rebuild when only custom entries changed
cp -f "$ASN_FILE" /tmp/asnmanager-applied.asns 2>/dev/null
WORKER_EOF

    chmod +x "$WORKER_SCRIPT"
    apply_schedule
    return 0
}

# =====================================================================
#  Non-interactive CLI + Merlin WebUI (router tab)
# =====================================================================
# Namespace for WebUI files, service events and settings keys
WEBUI_NS="asnmanager"
ADDON_DIR="/jffs/addons/${WEBUI_NS}"
WEBUI_SRC="$ADDON_DIR/ASNmanager.asp"
WEBUI_TAB="ASN Manager"
WEBUI_MARK="ASNmanager-WebUI"
WEB_DIR="/www/ext/${WEBUI_NS}"
SERVICE_EVENT="/jffs/scripts/service-event"
SETTINGS_FILE="/jffs/addons/custom_settings.txt"
LOCK_DIR="/tmp/${WEBUI_NS}-job.lock"
ASP_URL="https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/main/ASNmanager.asp"
VALID_DESTS="WAN1 WAN2 OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5"

# ---------- validation ----------
is_valid_dest() { case " $VALID_DESTS " in *" $1 "*) return 0 ;; esac; return 1; }

is_valid_ip() {
    echo "$1" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$' || return 1
    echo "$1" | awk -F. '{ for (i = 1; i <= 4; i++) if ($i > 255) exit 1 }'
}

# source devices of a rule: empty (all devices), one IP or a comma separated list (max. 32)
is_valid_src() {
    [ -z "$1" ] && return 0
    vs_n=0
    for vs_x in $(echo "$1" | tr ',' ' '); do is_valid_ip "$vs_x" || return 1; vs_n=$((vs_n + 1)); done
    [ $vs_n -ge 1 ] && [ $vs_n -le 32 ]
}
# removes blanks and duplicates: "a, b,a" -> "a,b"
norm_src() { echo "$1" | tr -d ' \t' | awk 'BEGIN { RS = "," } NF { gsub(/\n/, ""); if ($0 != "" && !s[$0]++) o = o (o == "" ? "" : ",") $0 } END { print o }'; }

is_valid_host() { echo "$1" | grep -qE '^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$'; }

norm_asn() {
    a=$(echo "$1" | sed -E 's/^[Aa][Ss]//; s/^0+//')
    case "$a" in ''|*[!0-9]*) return 1 ;; esac
    [ ${#a} -le 10 ] || return 1
    echo "$a"
}

norm_dest() {
    d=$(echo "$1" | tr 'a-z' 'A-Z')
    [ "$d" = "WAN" ] && d="WAN1"
    is_valid_dest "$d" && echo "$d"
}

mark_applied() { mkdir -p "$ADDON_DIR" && date +%s > "$ADDON_DIR/last_apply"; rm -f "$ADDON_DIR/pending"; }
mark_pending() {
    mkdir -p "$ADDON_DIR" || return
    if [ $# -gt 0 ]; then printf '%s\n' "$@"; else echo "-"; fi >> "$ADDON_DIR/pending"
}

# ---------- reusable reports ----------
ipset_status_report() {
    echo -e "${YELLOW}--- ipset Status ---${NC}"
    for s in $(ipset list -n 2>/dev/null | grep "^ASN_"); do
        dest_name=$(echo "$s" | sed -E 's/ASN_([^_]+).*/\1/')
        check_iface_up "$dest_name" && IF_STATUS="${GREEN}[ONLINE]${NC}" || IF_STATUS="${RED}[OFFLINE]${NC}"
        ENTRY_COUNT=$(ipset list "$s" 2>/dev/null | grep -E "Number of entries:" | awk '{print $4}')
        echo -e "${CYAN}$s${NC} ($dest_name) -> Subnets: ${GREEN}${ENTRY_COUNT:-0}${NC} $IF_STATUS"
    done
    ru_n=$(ipset list -n 2>/dev/null | grep -c '^ASNU_')
    if [ "$ru_n" -gt 0 ]; then echo -e "${YELLOW}Marking rules:${NC} combined - ${ru_n} set(s), $(iptables -t mangle -S PREROUTING 2>/dev/null | grep -c 'match-set ASNU_') rule(s) for all ASNs"
    else echo -e "${YELLOW}Marking rules:${NC} one rule per ASN ($(iptables -t mangle -S PREROUTING 2>/dev/null | grep -c 'match-set ASN_') rule(s))"; fi
    cu_ipset_report
}

route_test() {
    target="$1"
    if is_valid_ip "$target"; then
        ips="$target"
    else
        ips=$(nsl "$target" 2>/dev/null | nsl_v4)
        [ -z "$ips" ] && { echo -e "${RED}Could not resolve ${target}${NC}"; return 1; }
    fi
    for test_ip in $ips; do
        matched=0
        # custom entries first (their marking rules come first): every entry has its own set ASNC_<id>
        if [ -s "$CUSTOM_FILE" ]; then
            while IFS=: read -r rt_id rt_d rt_s rt_k rt_v; do
                case "$rt_id" in C[0-9]*) ;; *) continue ;; esac
                ipset test "ASNC_$rt_id" "$test_ip" 2>/dev/null || continue
                [ "$rt_k" = "dom" ] && rt_v="*.$rt_v"
                echo -e "${GREEN}MATCHED:${NC} $test_ip -> Routes to ${rt_d} (custom entry $rt_id: $rt_v${rt_s:+, only for $rt_s})"
                matched=1; break
            done < "$CUSTOM_FILE"
        fi
        [ $matched -eq 1 ] && continue
        for s in $(ipset list -n 2>/dev/null | grep "^ASN_"); do
            if ipset test "$s" "$test_ip" 2>/dev/null; then
                dest_name=$(echo "$s" | sed -E 's/ASN_([^_]+).*/\1/')
                echo -e "${GREEN}MATCHED:${NC} $test_ip -> Routes to ${dest_name} (${s})"
                matched=1; break
            fi
        done
        [ $matched -eq 0 ] && echo -e "${RED}DEFAULT ROUTE:${NC} $test_ip -> Normal router routing"
    done
    return 0
}

# =====================================================================
#  Diagnostics: explain a destination, check a device, check the DNS chain, diagnostic bundle
# =====================================================================
# the marking rules in the order the router checks them: "set <TAB> source (or -) <TAB> mark"
dg_rules() {
    iptables -t mangle -S PREROUTING 2>/dev/null | awk '/--match-set / && /MARK/ {
        set = ""; src = "-"; mk = ""
        for (i = 1; i <= NF; i++) {
            if ($i == "--match-set") set = $(i + 1)
            else if ($i == "-s") { src = $(i + 1); sub(/\/32$/, "", src) }
            else if ($i == "--set-xmark" || $i == "--set-mark") { mk = $(i + 1); sub(/\/.*/, "", mk) }
        }
        if (set != "" && mk != "") printf "%s\t%s\t%s\n", set, src, mk }'
}
# mark -> target name (0x6100 -> WGC1)
dg_target_of_mark() {
    for dt_t in WAN1 WAN2 OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
        [ "$(get_target_info "$dt_t" | cut -d' ' -f2)" = "$1" ] && { echo "$dt_t"; return 0; }
    done
    echo "$1"
}
# interface -> target name (wgc1 -> WGC1, eth0 -> WAN1)
dg_target_of_dev() {
    for dt_t in WAN1 WAN2 OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
        [ -n "$1" ] && [ "$(get_ifname "$dt_t")" = "$1" ] && { echo "$dt_t"; return 0; }
    done
    echo "$1"
}
# what a set stands for, for the address $2: "AS20940 Akamai ..." / "domain *.zdf.de (C12)" / "IP 1.2.3.0/24 (C3)"
dg_desc() {
    case "$1" in
        ASNC_*)
            dd_id=${1#ASNC_}
            dd_l=$(awk -F: -v id="$dd_id" '$1 == id { printf "%s %s", ($4 == "dom" ? "domain *." : "IP "), $5; exit }' "$CUSTOM_FILE" 2>/dev/null)
            dd_n=$(note_of "$(note_key "$dd_id")")
            echo "${dd_l:-$1} ($dd_id)${dd_n:+ - \"$dd_n\"}" ;;
        ASND_*)
            dd_o=""
            while IFS=: read -r dd_id dd_d dd_s dd_k dd_v; do
                [ "$dd_k" = "dom" ] || continue
                ipset test "ASNC_$dd_id" "$2" >/dev/null 2>&1 && dd_o="${dd_o:+$dd_o, }*.$dd_v ($dd_id)"
            done < "$CUSTOM_FILE"
            echo "domain ${dd_o:-group $1}" ;;
        ASNU_*|ASN_*)
            dd_t=$(echo "$1" | cut -d_ -f2)
            if [ "${1%%_*}" = "ASN" ]; then dd_a=$(echo "$1" | cut -d_ -f3)
            else
                dd_a=""
                for dd_s in $(ipset list -n 2>/dev/null | grep "^ASN_${dd_t}_"); do
                    ipset test "$dd_s" "$2" >/dev/null 2>&1 && { dd_a=$(echo "$dd_s" | cut -d_ -f3); break; }
                done
            fi
            if [ -n "$dd_a" ]; then
                dd_nm=$(name_of "$dd_a"); dd_n=$(note_of "$dd_a")
                echo "AS$dd_a${dd_nm:+ $dd_nm}${dd_n:+ - \"$dd_n\"}"
            else echo "ASN group $1"; fi ;;
        *) echo "$1" ;;
    esac
}
# every rule that contains the address (first = the one that wins), for the device $2 (empty = any device)
# prints "set <TAB> source <TAB> mark <TAB> applies(1|0)"
dg_matches() {
    dg_rules | while IFS="$(printf '\t')" read -r dm_set dm_src dm_mk; do
        ipset test "$dm_set" "$1" >/dev/null 2>&1 || continue
        dm_ap=1
        if [ "$dm_src" != "-" ]; then
            dm_ap=0; [ -n "$2" ] && [ "$dm_src" = "$2" ] && dm_ap=1
        fi
        printf '%s\t%s\t%s\t%s\n' "$dm_set" "$dm_src" "$dm_mk" "$dm_ap"
    done
}
# the way of a packet from a device to an address: interface (with mark = through an ASN Manager rule)
dg_route_dev() {     # IP DEVICE-IP [MARK]
    if [ -n "$3" ]; then dr_r=$(ip route get "$1" from "$2" iif "$(nvram get lan_ifname 2>/dev/null || echo br0)" mark "$3" 2>/dev/null)
    else dr_r=$(ip route get "$1" from "$2" iif "$(nvram get lan_ifname 2>/dev/null || echo br0)" 2>/dev/null); fi
    [ -n "$dr_r" ] || dr_r=$(ip route get "$1" ${3:+mark "$3"} 2>/dev/null)
    echo "$dr_r" | head -n 1 | sed -n 's/.* dev \([^ ]*\).*/\1/p'
}
dg_lan_probe() {     # an address in the LAN that no device uses (for "any device")
    echo "$(nvram get lan_ipaddr 2>/dev/null | cut -d. -f1-3).250"
}
dg_devname() {       # name of a device (DHCP list, then custom client list, then user name at the WireGuard server)
    dn_n=$(awk -v ip="$1" '$3 == ip && $4 != "*" { print $4; exit }' /var/lib/misc/dnsmasq.leases 2>/dev/null)
    [ -n "$dn_n" ] || dn_n=$(nvram get custom_clientlist 2>/dev/null | tr '<' '\n' | awk -F'>' -v ip="$1" '$4 == ip { print $1; exit }')
    [ -n "$dn_n" ] || dn_n=$(wgs_name "$1")
    echo "$dn_n"
}
# user name of a client of the WireGuard server of the router (VPN > VPN server > WireGuard: "wgs1_c3_name" with
# "wgs1_c3_addr=10.6.0.4/32"); the list is read from nvram at most every 5 minutes
wgs_name() {
    wn_c=/tmp/asnmanager-wgs.names
    if [ ! -f "$wn_c" ] || [ $(( $(date +%s) - $(date -r "$wn_c" +%s 2>/dev/null || echo 0) )) -gt 300 ]; then
        nvram show 2>/dev/null | awk -F= '
            /^wgs[0-9]+_c[0-9]+_(addr|name)=/ { k = $1; v = substr($0, length($1) + 2); p = k; sub(/_(addr|name)$/, "", p)
                if (k ~ /_addr$/) { sub(/\/.*/, "", v); a[p] = v } else n[p] = v }
            END { for (p in a) if (a[p] != "" && n[p] != "") print a[p] "\t" n[p] }' > "$wn_c.new" 2>/dev/null && mv -f "$wn_c.new" "$wn_c"
    fi
    awk -F'\t' -v i="$1" '$1 == i { print $2; exit }' "$wn_c" 2>/dev/null
}

# explain <domain|IP> [device IP]: which entry catches it, which way it takes, what DNS answered
cli_explain() {
    ex_t=$(echo "$1" | sed 's#^[a-z]*://##; s#/.*##; s#:[0-9]*$##' | tr 'A-Z' 'a-z')
    ex_dev="$2"
    [ -n "$ex_t" ] || { echo "Usage: explain <domain|IP> [device IP]"; return 1; }
    if [ -n "$ex_dev" ] && ! is_valid_ip "$ex_dev"; then echo "Invalid device IP '$ex_dev'"; return 1; fi
    nv_refresh
    ex_probe=${ex_dev:-$(dg_lan_probe)}
    echo "== $ex_t$([ -n "$ex_dev" ] && echo "   (device $ex_dev$( n=$(dg_devname "$ex_dev"); [ -n "$n" ] && echo " $n"))" || echo "   (any device)")"
    if is_valid_ip "$ex_t"; then
        ex_ips="$ex_t"
    else
        cu_norm_domain "$ex_t" >/dev/null || { echo "Not a domain or IPv4 address."; return 1; }
        # the router's own DNS (port 53): the same way a device asks - this lookup also teaches the domain entries
        ex_ips=$(nsl "$ex_t" 127.0.0.1 2>/dev/null | nsl_v4 | sort -u | head -n 6)
        echo "DNS (asked like a device, via 127.0.0.1): ${ex_ips:-no IPv4 address}" | tr '\n' ' '; echo
        # domain entries that cover the name (the name itself or a parent domain)
        ex_any=0
        if [ -s "$CUSTOM_FILE" ]; then
            while IFS=: read -r ex_id ex_d ex_s ex_k ex_v; do
                [ "$ex_k" = "dom" ] || continue
                case "$ex_t" in "$ex_v"|*".$ex_v") ;; *) continue ;; esac
                ex_any=1; ex_n=$(note_of "dom:$ex_v")
                ex_w="all devices"; [ -n "$ex_s" ] && ex_w="only for $ex_s"
                echo "Domain entry: *.$ex_v ($ex_id) -> $ex_d, $ex_w${ex_n:+ - \"$ex_n\"}; $(cu_learned "$ex_id" "$ex_d" "$ex_s") address(es) learned"
            done < "$CUSTOM_FILE"
        fi
        [ $ex_any -eq 1 ] || echo "Domain entry: none covers $ex_t"
        [ -n "$ex_ips" ] || return 0
    fi
    for ex_ip in $ex_ips; do
        echo ""
        echo "-- $ex_ip"
        ex_as=$(asn_of_ip "$ex_ip" 2>/dev/null)
        if [ -n "$ex_as" ]; then
            ex_an=$(echo "$ex_as" | sed -n 's/^AS\([0-9]*\).*/\1/p')
            ex_l=$(grep -m 1 "^${ex_an}:" "$ASN_FILE" 2>/dev/null | cut -d: -f2-)
            if [ -n "$ex_l" ]; then ex_ls=${ex_l#*:}; echo "   Network: $ex_as   [on the list -> ${ex_l%%:*}${ex_ls:+, only for $ex_ls}]"
            else echo "   Network: $ex_as   [not on the list]"; fi
        else
            echo "   Network: (look-up failed)"
        fi
        dg_matches "$ex_ip" "$ex_dev" > /tmp/asnmanager-ex.m
        ex_win=""
        if [ -s /tmp/asnmanager-ex.m ]; then
            echo "   Rules that contain it (checked top to bottom, the first that applies wins):"
            ex_i=0
            while IFS="$(printf '\t')" read -r em_set em_src em_mk em_ap; do
                ex_i=$((ex_i + 1))
                ex_tag="       "
                if [ "$em_ap" = "1" ] && [ -z "$ex_win" ]; then ex_win="$em_mk"; ex_tag="WINS > "; fi
                ex_for="all devices"; [ "$em_src" != "-" ] && ex_for="only $em_src$( [ "$em_ap" = "1" ] || echo ' - not this device')"
                echo "   $ex_tag$ex_i. $(dg_desc "$em_set" "$ex_ip") -> $(dg_target_of_mark "$em_mk")  [$ex_for]"
            done < /tmp/asnmanager-ex.m
        else
            echo "   Rules: no ASN Manager entry contains this address"
        fi
        rm -f /tmp/asnmanager-ex.m
        if [ -z "$ex_win" ] && [ -n "$ex_dev" ]; then
            ex_dlw=$(dl_mark_of "$ex_dev")
            if [ -n "$ex_dlw" ]; then ex_win=$ex_dlw; echo "   Device line: $ex_dev -> $(dg_target_of_mark "$ex_dlw") (everything of the device that no entry catches)"; fi
        fi
        ex_dv=$(dg_route_dev "$ex_ip" "$ex_probe" "$ex_win")
        if [ -n "$ex_win" ]; then
            ex_want=$(dg_target_of_mark "$ex_win"); ex_got=$(dg_target_of_dev "$ex_dv")
            if [ "$ex_got" = "$ex_want" ]; then echo "   Leaves via: $ex_dv ($ex_got)  [OK]"
            else
                ex_act=$(cat "$FO_RT/active_$ex_want" 2>/dev/null)
                if [ -n "$ex_act" ] && [ "$ex_act" != "$ex_want" ] && [ "$ex_act" = "$ex_got" ]; then
                    echo "   Leaves via: $ex_dv ($ex_got)  [OK - failover: $ex_want is down, its fallback $ex_got is used]"
                elif [ "$ex_act" = "BLOCK" ] && [ -z "$ex_dv" ]; then
                    echo "   Leaves via: - (blocked)  [OK - failover: $ex_want is down, its chain ends with BLOCK]"
                elif [ -z "$ex_dv" ] && ! check_iface_up "$ex_want" >/dev/null 2>&1 && ks_on; then
                    echo "   Leaves via: - (blocked)  [OK - kill switch: $ex_want is down and no fallback works]"
                elif ! check_iface_up "$ex_want" >/dev/null 2>&1; then
                    echo "   Leaves via: ${ex_dv:-?} (${ex_got:-?}) instead of $ex_want  [$ex_want is down - without failover / kill switch the normal way is taken]"
                else
                    echo "   Leaves via: ${ex_dv:-?} (${ex_got:-?}) instead of $ex_want  [CHECK - route or routing rule missing?]"
                fi
            fi
        else
            echo "   Leaves via: ${ex_dv:-?} ($(dg_target_of_dev "$ex_dv")) - the normal way (VPN Director / main route), no ASN Manager rule"
        fi
    done
    return 0
}

# device <IP>: which rules apply to a device and where its traffic goes right now
# ---------- DNS of a device, overview of all devices ----------
# AdGuard Home clients: "id<TAB>name<TAB>plain upstreams<TAB>number of own DNS rules for single sites"
dg_agh_clients() {
    dac_y=$(agh_yaml) || return 0
    awk '/^  persistent:/ { p = 1; next } p && /^  [a-z]/ { out(); p = 0 } !p { next }
        function out(  i) { if (nm != "") for (i in id) print i "\t" nm "\t" u "\t" sp; split("", id); nm = ""; u = ""; sp = 0 }
        /^    - / { out() }
        { l = $0; sub(/^    - /, "      ", l) }
        l ~ /^      name: / { nm = l; sub(/^      name: */, "", nm); gsub(/^["\047]|["\047][[:space:]]*$/, "", nm); s = ""; next }
        l ~ /^      ids:/ { s = "i"; next } l ~ /^      upstreams:/ { s = "u"; next } l ~ /^      [a-z_]+:/ { s = ""; next }
        /^        - / { v = $0; sub(/^        - /, "", v); gsub(/\047/, "", v)
            if (s == "i") id[v] = 1
            else if (s == "u") { if (v !~ /^\[/) u = u (u == "" ? "" : " ") v; else if (v !~ /:553$/ && v !~ /^\[\/[a-z.]*lan\/\]/ && v !~ /^\[\/\/\]/) sp++ } }
        END { if (p) out() }' "$dac_y"
}
# DNS a device gets by DHCP when it is not the router - the device then asks it directly, dnsmasq / AdGuard Home /
# Unbound never see its lookups. Order: YazFi "Force DNS" (rewrites every lookup of the network), the DNS of the
# device's own DHCP reservation (LAN > DHCP server, manual assignment), the DNS of its network (YazFi / guest networks).
# Prints "servers<TAB>interface<TAB>force(0|1)<TAB>source(yazfi|host|net)" or nothing (= the device asks the router).
dg_dhcp_dns() {
    dh_conf=${DG_DMCONF:-/etc/dnsmasq.conf}
    [ -r "$dh_conf" ] || return 0
    dh_x=$(ip -4 -o addr show 2>/dev/null | awk -v i="$1" '
        function n(s,  a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
        { split($4, p, "/"); if (p[2] < 8 || p[2] > 30) next; z = 2 ^ (32 - p[2]); if (int(n(p[1]) / z) == int(n(i) / z)) { print $2, p[1]; exit } }')
    [ -n "$dh_x" ] || return 0
    dh_if=${dh_x%% *}; dh_gw=${dh_x#* }
    dh_tag=$dh_if; [ "$dh_if" = "$(nvram get lan_ifname 2>/dev/null)" ] && dh_tag=lan
    dh_mac=$(awk -v i="$1" '$1 == i { print tolower($4); exit }' "${DG_ARP:-/proc/net/arp}" 2>/dev/null)
    dh_k=$(echo "$dh_if" | tr -d '.'); dh_y=0; dh_f=0; dh_src=net
    if grep -q "^${dh_k}_IPADDR=" /jffs/addons/YazFi.d/config 2>/dev/null; then
        dh_y=1; grep -q "^${dh_k}_FORCEDNS=true" /jffs/addons/YazFi.d/config 2>/dev/null && dh_f=1
    fi
    dh_opt() {     # DNS servers of the dhcp-option lines for tag $1 / $2
        awk -F, -v t="$1" -v t2="$2" '
            { a = $1; if (sub(/^dhcp-option=/, "", a) == 0) next; sub(/^tag:/, "", a); a = tolower(a)
              if ((a != t && a != t2) || ($2 != "6" && $2 != "option:dns-server")) next
              for (i = 3; i <= NF; i++) { v = $i; gsub(/[" ]/, "", v); if (v != "" && !(v in s)) { s[v] = 1; o = o (o == "" ? "" : " ") v } } }
            END { print o }' "$dh_conf"
    }
    dh_s=""
    # the device's own DHCP reservation with a DNS server (not when YazFi rewrites every lookup anyway)
    if [ $dh_f -eq 0 ] && [ -n "$dh_mac" ]; then
        dh_s=$(dh_opt "$dh_mac" "$dh_mac")
        [ -n "$dh_s" ] || dh_s=$({ cat /jffs/nvram/dhcp_staticlist 2>/dev/null || nvram get dhcp_staticlist 2>/dev/null; } | tr '<' '\n' |
            awk -F'>' -v m="$dh_mac" 'tolower($1) == m && $3 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ { print $3; exit }')
        [ -n "$dh_s" ] && dh_src=host
    fi
    [ -n "$dh_s" ] || { dh_s=$(dh_opt "$dh_tag" "$dh_if"); dh_src=net; [ $dh_y -eq 1 ] && dh_src=yazfi; }
    [ -n "$dh_s" ] || return 0                                   # no DNS option: dnsmasq hands out the router itself
    for dh_v in $dh_s; do case "$dh_v" in "$dh_gw"|0.0.0.0) return 0 ;; esac; done
    printf '%s\t%s\t%s\t%s\n' "$dh_s" "$dh_if" "$dh_f" "$dh_src"
}
# one line: which DNS the device asks ($1 = device ip, $2 = file of dg_agh_clients)
dg_dns_label() {
    dd_h=$(dg_dhcp_dns "$1")
    if [ -n "$dd_h" ]; then
        echo "$dd_h" | awk -F'\t' '{ gsub(/ /, ", ", $1)
            w = ($4 == "host") ? "the DHCP reservation of this device" : ("DHCP of " $2 ($4 == "yazfi" ? " (YazFi)" : ""))
            printf "%s directly - handed out by %s%s; not via the router (no dnsmasq / AdGuard Home / Unbound)\n", $1, w, ($3 == "1" ? ", Force DNS on: every lookup of the device goes there" : "") }'
        return 0
    fi
    dd_norm="normal DNS: $(dnsf_base | awk '{ print $1 " via " $2 }')"
    dd_l=""; [ -s "$2" ] && dd_l=$(awk -F'\t' -v i="$1" '
        function n(s,  a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
        $1 == i { print; f = 1; exit }
        $1 ~ /\// && b == "" { split($1, p, "/"); z = 2 ^ (32 - p[2]); if (int(n(p[1]) / z) == int(n(i) / z)) b = $0 }
        END { if (!f && b != "") print b }' "$2")
    if [ -z "$dd_l" ]; then echo "$dd_norm"; return 0; fi
    dd_u=$(echo "$dd_l" | cut -f3); dd_sp=$(echo "$dd_l" | cut -f4)
    if [ -z "$dd_u" ]; then dd_out="$dd_norm"
    else
        dd_out=$(for dd_x in $dd_u; do echo "$dd_x"; done | awk -v vm="$DNSF_VMAP" -v st="$DNSF_STATE" -v norm="$dd_norm" '
            BEGIN { while ((getline l < vm) > 0) { split(l, a, " "); v[a[1]] = a[2]; vt[a[1]] = a[3] }
                    while ((getline l < st) > 0) if (l ~ /^srv /) { k = split(l, a, " "); for (i = 3; i <= k; i++) t[a[i]] = a[2] } }
            { x = $0
              if (x ~ /:553$/) d = "dnsmasq (" norm ")"
              else if (x in v) d = v[x] " (provider DNS, through " vt[x] ")"
              else if (x ~ /^tls:\/\//) d = x " (encrypted)"
              else if (x in t) d = x " (through " t[x] ")"
              else d = x
              if (!(d in seen)) { seen[d] = 1; o = o (o == "" ? "" : ", ") d } }
            END { print o }')
    fi
    [ "${dd_sp:-0}" -gt 0 ] && dd_out="$dd_out + $dd_sp own DNS rule(s) for single sites"
    echo "$dd_out"
}
# the server a device asks first ("normal" = global upstreams of AdGuard Home / dnsmasq)
dg_dns_key() {
    dk_h=$(dg_dhcp_dns "$1"); [ -n "$dk_h" ] && { echo "${dk_h%% *}" | cut -f1; return 0; }
    dk_l=""; [ -s "$2" ] && dk_l=$(awk -F'\t' -v i="$1" '
        function n(s,  a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
        $1 == i { print $3; f = 1; exit }
        $1 ~ /\// && !hb { split($1, p, "/"); z = 2 ^ (32 - p[2]); if (int(n(p[1]) / z) == int(n(i) / z)) { b = $3; hb = 1 } }
        END { if (!f && hb) print b }' "$2")
    dk_l=${dk_l%% *}
    case "$dk_l" in ''|*:553) echo normal ;; *) echo "$dk_l" ;; esac
}
# the real resolver behind a DNS path: the address the name servers see (whoami.akamai.net answers with it), its name
# and place - asked the same way the device asks (stand-ins and rules route it through the right line); cached 10 min
dg_dns_real() {
    dr_c=/tmp/asnmanager-dnsreal.cache; dr_now=$(date +%s)
    dr_hit=$(awk -F'\t' -v k="$1" -v n="$dr_now" '$1 == k && n - $2 < 600 { print $3; exit }' "$dr_c" 2>/dev/null)
    [ -n "$dr_hit" ] && { echo "$dr_hit"; return 0; }
    dr_s=$1
    case "$dr_s" in
        normal) dr_s=127.0.0.1 ;;
        tls://*) dr_n=${dr_s#tls://}; dr_s=""
                 for dr_x in $(sed -n 's/^srv WAN[0-9]* //p' "$DNSF_STATE" 2>/dev/null); do [ "$(dnsf_tls_name "$dr_x")" = "$dr_n" ] && { dr_s=$dr_x; break; }; done
                 [ -n "$dr_s" ] || { echo "?"; return 0; } ;;
    esac
    dr_ip=$(nslookup whoami.akamai.net "$dr_s" 2>/dev/null | awk '/^Name:/ { f = 1; next } f && /^Address/ { print $3; exit }')
    if [ -z "$dr_ip" ]; then dr_out="no answer"
    else
        dr_j=$(curl -s -m 6 "https://ipinfo.io/$dr_ip/json" 2>/dev/null | tr '\n' ' ')
        dr_h=$(echo "$dr_j" | sed -n 's/.*"hostname": *"\([^"]*\)".*/\1/p')
        dr_ci=$(echo "$dr_j" | sed -n 's/.*"city": *"\([^"]*\)".*/\1/p')
        dr_co=$(echo "$dr_j" | sed -n 's/.*"country": *"\([^"]*\)".*/\1/p')
        dr_o=$(echo "$dr_j" | sed -n 's/.*"org": *"\([^"]*\)".*/\1/p' | sed 's/^AS[0-9]* //')
        dr_out="$dr_ip${dr_h:+ ($dr_h)}${dr_o:+ - $dr_o}${dr_ci:+, $dr_ci}${dr_co:+ $dr_co}"
    fi
    { awk -F'\t' -v k="$1" '$1 != k' "$dr_c" 2>/dev/null; printf '%s\t%s\t%s\n' "$1" "$dr_now" "$dr_out"; } > "$dr_c.new" && mv -f "$dr_c.new" "$dr_c"
    echo "$dr_out"
}

# all devices active right now: normal way, DNS, open connections per line
cli_devices() {
    nv_refresh
    dvs_c=/tmp/asnmanager-dvs.agh; dg_agh_clients > "$dvs_c" 2>/dev/null
    dvs_n=/tmp/asnmanager-dvs.nat; { echo "$(nvram get wan0_ipaddr) WAN1"; echo "$(nvram get wan1_ipaddr) WAN2"
        for dvs_t in OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
            dvs_d=$(get_ifname "$dvs_t"); [ -n "$dvs_d" ] || continue
            ip -4 addr show "$dvs_d" 2>/dev/null | awk -v t="$dvs_t" '/inet / { split($2, a, "/"); print a[1], t }'
        done; } | awk '$1 != "" && $1 != "0.0.0.0"' > "$dvs_n"
    dvs_ct=${DG_CT:-/proc/net/nf_conntrack}
    echo "Devices active right now (seen by the router in the last minutes):"
    printf '%-15s %-20s %-7s %-34s %s\n' "IP" "NAME" "WAY" "CONNECTIONS NOW (per line)" "DNS"
    dvs_k=/tmp/asnmanager-dvs.keys; : > "$dvs_k"
    awk '$3 == "0x2" && $6 ~ /^br/ && $1 !~ /^169\.254\./ { print $1 }' /proc/net/arp 2>/dev/null | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | while read -r dvs_ip; do
        dvs_m=$(dl_mark_of "$dvs_ip")
        if [ -n "$dvs_m" ]; then dvs_w="$(dg_target_of_dev "$(dg_route_dev 1.1.1.1 "$dvs_ip" "$dvs_m")")*"
        else dvs_w=$(dg_target_of_dev "$(dg_route_dev 1.1.1.1 "$dvs_ip")"); fi
        dvs_l=$(awk -v ip="$dvs_ip" -v nf="$dvs_n" 'BEGIN { while ((getline l < nf) > 0) { split(l, a, " "); w[a[1]] = a[2] } }
            { k = 0; s = ""; f = ""; for (i = 1; i <= NF; i++) { if ($i ~ /^src=/ && s == "") s = substr($i, 5); if ($i ~ /^dst=/) { k++; if (k == 1) f = substr($i, 5); if (k == 2) d = substr($i, 5) } }
              # over WAN to a private address: the network in front of the router (e.g. the Fritz!Box), not the internet
              if (s == ip && (d in w)) { x = w[d]; if (x ~ /^WAN/ && f ~ /^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.)/) x = x "-lan"; c[x]++ } }
            END { for (x in c) o = o (o == "" ? "" : " ") x ":" c[x]; print o }' "$dvs_ct" 2>/dev/null)
        dvs_lb=$(dg_dns_label "$dvs_ip" "$dvs_c")
        dvs_key="$(dg_dns_key "$dvs_ip" "$dvs_c")|$(echo "$dvs_lb" | sed 's/ + [0-9]* own DNS rule.*//')"
        grep -qxF "$dvs_key" "$dvs_k" || echo "$dvs_key" >> "$dvs_k"
        dvs_no=$(grep -nxF "$dvs_key" "$dvs_k" | cut -d: -f1)
        dvs_sp=$(echo "$dvs_lb" | sed -n 's/.* + \([0-9]*\) own DNS rule.*/ +\1 sites/p')
        printf '%-15s %-20s %-7s %-34s %s\n' "$dvs_ip" "$(dg_devname "$dvs_ip" | cut -c1-20)" "${dvs_w:-?}" "${dvs_l:--}" "[$dvs_no]$dvs_sp"
    done
    echo ""
    echo "DNS - what the devices ask, and the real resolver behind it (the address name servers and leak tests see):"
    dvs_i=0
    while IFS='|' read -r dvs_kk dvs_lab; do
        dvs_i=$((dvs_i + 1))
        echo "  [$dvs_i] $dvs_lab"
        echo "       -> $(dg_dns_real "$dvs_kk")"
    done < "$dvs_k"
    echo "  (+N sites: own DNS rules of the device for single sites - see the device check)"
    rm -f "$dvs_k"
    echo ""
    echo "WAN1-lan = connections over WAN to the network in front of the router (e.g. the Fritz!Box and its devices), not to the internet."
    echo "WAY = the normal way of the device (VPN Director); CONNECTIONS = lines its open connections use right now (entries of"
    dl_list | grep -q . && echo "WAY with * = device line of ASN Manager (devline): all of the device that no entry catches goes there."
    echo "ASN Manager send single sites over other lines; a connection keeps the line it was opened on)."
    rm -f "$dvs_c" "$dvs_n"
    return 0
}

cli_device() {
    dv_ip="$1"
    is_valid_ip "$dv_ip" || { echo "Usage: device <IP of the device>"; return 1; }
    nv_refresh
    dv_n=$(dg_devname "$dv_ip")
    echo "== Device $dv_ip${dv_n:+ ($dv_n)}"
    dv_a=0; dv_d=0; dv_i=0; dv_own=""; dv_oth=0
    while IFS=: read -r dv_asn dv_t dv_s; do
        case "$dv_asn" in ''|*[!0-9]*) continue ;; esac
        if [ -z "$dv_s" ]; then dv_a=$((dv_a + 1))
        elif echo ",$dv_s," | grep -q ",$dv_ip,"; then dv_own="$dv_own
   AS$dv_asn$( n=$(name_of "$dv_asn"); [ -n "$n" ] && echo " $n") -> $dv_t"
        else dv_oth=$((dv_oth + 1)); fi
    done < "$ASN_FILE"
    if [ -s "$CUSTOM_FILE" ]; then
        while IFS=: read -r dv_id dv_t dv_s dv_k dv_v; do
            case "$dv_id" in C[0-9]*) ;; *) continue ;; esac
            if [ -z "$dv_s" ]; then [ "$dv_k" = "dom" ] && dv_d=$((dv_d + 1)) || dv_i=$((dv_i + 1))
            elif echo ",$dv_s," | grep -q ",$dv_ip,"; then dv_own="$dv_own
   $([ "$dv_k" = "dom" ] && echo "*.$dv_v" || echo "IP $dv_v") ($dv_id) -> $dv_t"
            else dv_oth=$((dv_oth + 1)); fi
        done < "$CUSTOM_FILE"
    fi
    if dv_x=$(ex_has "$dv_ip"); then echo "EXCLUDED ($dv_x): ASN Manager leaves this device alone - none of the rules below applies to it, it takes its normal way"; fi
    echo "Rules for all devices: $dv_a ASN(s), $dv_d domain(s), $dv_i IP range(s)"
    echo "Rules only for this device:${dv_own:- none}"
    [ $dv_oth -gt 0 ] && echo "Rules only for other devices (not for this one): $dv_oth"
    # VPN Director (Merlin): "<enable>description>local IP>remote IP>interface" separated by "<"
    dv_vd=$(cat /jffs/openvpn/vpndirector_rulelist 2>/dev/null | tr '<' '\n' | awk -F'>' -v ip="$dv_ip" '
        function n(s,  a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
        function inc(c,  p, len, sz, b) { split(c, p, "/"); len = (p[2] == "" ? 32 : p[2]); sz = 2 ^ (32 - len); b = int(n(p[1]) / sz) * sz; return n(ip) >= b && n(ip) < b + sz }
        NF >= 5 && ($3 == "" || inc($3)) {
            printf "   %s%s: %s -> %s -> %s\n", ($1 == "1" ? "" : "(off) "), ($2 == "" ? "-" : $2), ($3 == "" ? "any" : $3), ($4 == "" ? "any" : $4), $5 }')
    if [ -n "$dv_vd" ]; then echo "VPN Director rules for this device (or for all):"; echo "$dv_vd"
    else echo "VPN Director rules for this device (or for all): none"; fi
    dv_def=$(dg_route_dev 1.1.1.1 "$dv_ip")
    echo "Normal way without an ASN Manager rule (test 1.1.1.1): ${dv_def:-?} ($(dg_target_of_dev "$dv_def"))"
    dv_dlm=""; dv_dl=$(dl_of "$dv_ip")
    if [ -n "$dv_dl" ]; then
        dv_dlm=$(dl_mark_of "$dv_ip")
        if [ -n "$dv_dlm" ]; then dv_dld=$(dg_route_dev 1.1.1.1 "$dv_ip" "$dv_dlm")
            echo "Device line: -> ${dv_dl#* } (all of its traffic that no entry catches) - leaves via ${dv_dld:-?} ($(dg_target_of_dev "$dv_dld"))"
        else echo "Device line: -> ${dv_dl#* } - not active ($(dl_state "${dv_dl%% *}")): the device takes its normal way"; fi
    else echo "Device line: none"; fi
    dg_agh_clients > /tmp/asnmanager-dv.agh 2>/dev/null
    echo "DNS of this device: $(dg_dns_label "$dv_ip" /tmp/asnmanager-dv.agh)$(awk -F'\t' -v i="$dv_ip" '$1 == i { print "   (AdGuard Home client: " $2 ")"; exit }' /tmp/asnmanager-dv.agh)"
    echo "   real resolver (what leak tests show): $(dg_dns_real "$(dg_dns_key "$dv_ip" /tmp/asnmanager-dv.agh)")"
    rm -f /tmp/asnmanager-dv.agh
    echo ""
    # current connections: destination, traffic, which rule, which interface (top 15 by bytes)
    dv_ct=${DG_CT:-/proc/net/nf_conntrack}
    [ -r "$dv_ct" ] || { echo "Connection table not readable."; return 0; }
    awk -v ip="$dv_ip" '{
        src = ""; dst = ""; dp = ""; b = 0; nb = 0
        for (i = 1; i <= NF; i++) {
            if ($i ~ /^src=/ && src == "") src = substr($i, 5)
            else if ($i ~ /^dst=/ && dst == "") dst = substr($i, 5)
            else if ($i ~ /^dport=/ && dp == "") dp = substr($i, 7)
            else if ($i ~ /^bytes=/) { b += substr($i, 7); nb++ }
        }
        if (src != ip) next
        if (dst ~ /^(10|127|192\.168|169\.254|172\.(1[6-9]|2[0-9]|3[01])|22[4-9]|2[3-5][0-9])\./) next
        k = dst; by[k] += b; n[k]++; if (!(k in pt)) pt[k] = $3 "/" dp
    } END { for (k in by) printf "%.0f\t%s\t%d\t%s\n", by[k], k, n[k], pt[k] }' "$dv_ct" 2>/dev/null |
        sort -t "$(printf '\t')" -k1,1nr | head -n 15 > /tmp/asnmanager-dv.c
    if [ ! -s /tmp/asnmanager-dv.c ]; then echo "No connections to the internet right now."; rm -f /tmp/asnmanager-dv.c; return 0; fi
    echo "Current connections (top 15 by traffic):"
    # narrow lines (the page on a phone): address, traffic, connections, line, then name or "normal way";
    # a rule goes on its own line below, a domain group shows its first domain and how many more
    printf '   %-15s %9s %4s  %-5s %s\n' "DESTINATION" "TRAFFIC" "CONN" "VIA" "NAME / RULE"
    dg_rules > /tmp/asnmanager-dv.r
    while IFS="$(printf '\t')" read -r dc_b dc_ip dc_n dc_pt; do
        dc_nm=$(awk -F'\t' -v ip="$dc_ip" '$1 == ip { split($2, a, ","); print a[1]; exit }' "$TS_RT/sg_dns.txt" 2>/dev/null)
        dc_set=""; dc_mk=""
        while IFS="$(printf '\t')" read -r r_set r_src r_mk; do
            [ "$r_src" = "-" ] || [ "$r_src" = "$dv_ip" ] || continue
            ipset test "$r_set" "$dc_ip" >/dev/null 2>&1 && { dc_set=$r_set; dc_mk=$r_mk; break; }
        done < /tmp/asnmanager-dv.r
        dc_dl=""; if [ -z "$dc_mk" ] && [ -n "$dv_dlm" ]; then dc_mk=$dv_dlm; dc_dl=1; fi
        dc_dev=$(dg_route_dev "$dc_ip" "$dv_ip" "$dc_mk")
        dc_rule=""
        if [ -n "$dc_dl" ]; then dc_rule="device line -> $(dg_target_of_mark "$dc_mk")"
        elif [ -n "$dc_set" ]; then
            dc_d=$(dg_desc "$dc_set" "$dc_ip"); dc_f=${dc_d%%, *}
            if [ "$dc_f" != "$dc_d" ]; then dc_f="$dc_f +$(echo "$dc_d" | awk -F', ' '{ print NF - 1 }') more"; fi
            dc_rule="$dc_f -> $(dg_target_of_mark "$dc_mk")"
        fi
        dc_tail=$(echo "${dc_nm}" | cut -c1-40); [ -z "$dc_rule" ] && dc_tail="${dc_tail:+$dc_tail - }normal way"
        printf '   %-15s %9s %4s  %-5s %s\n' "$dc_ip" "$(fmt_bytes "$dc_b")" "${dc_n}x" "$(dg_target_of_dev "$dc_dev")" "$dc_tail"
        [ -n "$dc_rule" ] && echo "      rule: $dc_rule"
    done < /tmp/asnmanager-dv.c
    rm -f /tmp/asnmanager-dv.c /tmp/asnmanager-dv.r
    [ "$(cat /proc/sys/net/netfilter/nf_conntrack_acct 2>/dev/null)" = "1" ] || echo "(traffic counters are off - turn on the traffic statistics to see the bytes)"
    return 0
}
fmt_bytes() { awk -v b="$1" 'BEGIN { split("B KB MB GB TB", u, " "); i = 1; while (b >= 1024 && i < 5) { b /= 1024; i++ } if (i == 1) printf "%d %s", b, u[i]; else printf "%.1f %s", b, u[i] }'; }

# dnschain: device -> port 53 -> dnsmasq -> its servers, and does a domain entry learn?
cli_dnschain() {
    echo "== DNS chain"
    dc_l=$(netstat -lnup 2>/dev/null; netstat -lntp 2>/dev/null)
    dc_prog() { echo "$dc_l" | awk -v p="$1" '{ m = split($4, q, ":"); if (q[m] == p) { n = split($NF, a, "/"); if (a[2] != "") { print a[2]; exit } } }'; }
    set -- $(dns_health)
    dc_53=$3; dc_dp=$4
    echo "Port 53 (what the devices ask): ${dc_53:--}"
    if [ "$dc_dp" = "0" ]; then echo "[FAIL] dnsmasq does not answer DNS - domain entries learn nothing"; return 1; fi
    [ "$dc_dp" != "53" ] && echo "dnsmasq: port $dc_dp (behind $dc_53)" || echo "dnsmasq: port 53"
    case "$2" in
        ok)      case "$7" in
                     mirror:*) echo "[OK]   $dc_53 asks ${7#mirror:} directly, but fills the sets of the domain entries itself (ipset_file) - domain entries learn"
                               echo "[INFO] dnsmasq sees only some lookups: the suggestions by domain miss names (upstream 127.0.0.1:$dc_dp would give them all)" ;;
                     *) [ "$dc_dp" != "53" ] && echo "[OK]   $dc_53 sends the lookups to dnsmasq" ;;
                 esac
                 dns_agh_ipset && echo "[INFO] $dc_53 copies the domain lines of dnsmasq (ipset_file): every change of a domain entry restarts $dc_53 (DNS pauses for up to a minute)" ;;
        agh_*)   echo "[WARN] $dc_53 sends the lookups $([ "$2" = "agh_partly" ] && echo "partly ")to $7 instead of dnsmasq - domain entries learn only some addresses (fix: upstream 127.0.0.1:$dc_dp)" ;;
        other)   echo "[WARN] $dc_53 answers DNS instead of dnsmasq - domain entries learn only if it fills the ipsets" ;;
        *)       echo "[FAIL] $(cli_dns | head -n 1)" ;;
    esac
    dc_srv=$(grep '^server=' /etc/dnsmasq.conf 2>/dev/null | grep -v '^server=/' | cut -d= -f2)
    if [ -n "$dc_srv" ]; then
        for dc_s in $dc_srv; do
            dc_h=${dc_s%%#*}; dc_p=53; case "$dc_s" in *#*) dc_p=${dc_s#*#} ;; esac
            case "$dc_h" in
                127.*|::1) dc_w=$(dc_prog "$dc_p"); [ -n "$dc_w" ] && echo "[OK]   dnsmasq forwards to $dc_s ($dc_w is listening)" || echo "[FAIL] dnsmasq forwards to $dc_s, but nothing listens there" ;;
                *) echo "[INFO] dnsmasq forwards to $dc_s" ;;
            esac
        done
    else
        echo "[INFO] dnsmasq forwards to the DNS servers of the WAN connection (no server= line)"
    fi
    grep -q '^cache-size=0' /etc/dnsmasq.conf 2>/dev/null && echo "[INFO] dnsmasq cache: off (cache-size=0)"
    dc_nd=$(grep -c '^ipset=/' /etc/dnsmasq.conf 2>/dev/null)
    echo "[INFO] domain lines in dnsmasq: ${dc_nd:-0}"
    # end-to-end: one lookup of a domain entry like a device, then: is the answer in the set of the entry?
    dc_id=""; dc_v=""
    [ -s "$CUSTOM_FILE" ] && while IFS=: read -r e_id e_d e_s e_k e_v; do
        [ "$e_k" = "dom" ] || continue
        for dc_q in "$e_v" "www.$e_v"; do
            dc_a=$(nsl "$dc_q" 127.0.0.1 2>/dev/null | nsl_v4 | head -n 3)
            [ -n "$dc_a" ] || continue
            dc_hit=0; for x in $dc_a; do ipset test "ASNC_$e_id" "$x" >/dev/null 2>&1 && dc_hit=1; done
            if [ $dc_hit -eq 1 ]; then echo "[OK]   learning test: $dc_q -> $(echo $dc_a | tr ' ' ',') is in the set of *.$e_v ($e_id)"
            else echo "[WARN] learning test: $dc_q -> $(echo $dc_a | tr ' ' ',') is NOT in the set of *.$e_v ($e_id) - answered from a cache in front of dnsmasq, or dnsmasq is bypassed (clear the cache of AdGuard Home and test again)"; fi
            dc_id=$e_id; break
        done
        [ -n "$dc_id" ] && break
    done < "$CUSTOM_FILE"
    [ -n "$dc_id" ] || echo "[INFO] learning test: no domain entry to test with"
    echo "[INFO] suggestions by domain: $(sgd_state)$([ -s "$TS_RT/sg_dns.txt" ] && echo ", $(wc -l < "$TS_RT/sg_dns.txt") addresses with a known name")"
    return 0
}

# diagnostic bundle: one text file with what is needed to analyse a problem; personal data masked
DG_FILE=/tmp/asnmanager-diag.txt
dg_section() { echo ""; echo "######## $1"; }
cli_diagpack() {       # [full] = domains in clear text
    DG_FULL=0; [ "$1" = "full" ] && DG_FULL=1
    nv_refresh
    {
        echo "ASN Manager diagnostic bundle"
        echo "created:  $(date '+%Y-%m-%d %H:%M:%S %z')"
        echo "version:  $SCRIPT_VERSION   page: $(sed -n 's/.*ASNmanager-WebUI v\([0-9.]*\).*/\1/p' "$WEBUI_SRC" 2>/dev/null | head -n 1)"
        echo "router:   $(nvram get productid 2>/dev/null) firmware $(nvram get firmver 2>/dev/null).$(nvram get buildno 2>/dev/null)_$(nvram get extendno 2>/dev/null)   uptime: $(awk '{ printf "%d d %d h", $1 / 86400, ($1 % 86400) / 3600 }' /proc/uptime)"
        echo "masked: public IP addresses, VPN servers and tunnel addresses, MAC addresses, IPv6, keys, notes, VPN Director descriptions$([ $DG_FULL -eq 1 ] && echo " - domains in clear text" || echo ", domains (domain-NN.<ending>)")"
        dg_section "STATUS";            ipset_status_report 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | head -n 60
        dg_section "ASN LIST";          cli_list 2>&1 | sed 's/\x1b\[[0-9;]*m//g; s/  # .*$//'
        dg_section "LEARNED (domain entries)"; cu_learned_report 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | awk '/^C[0-9]/ || /^\(/'
        dg_section "SETTINGS";          backup_text 2>/dev/null | sed -n '/^\[SCHEDULE\]/,$p'
        dg_section "DNS";               cli_dns 2>&1; cli_dnschain 2>&1
        dg_section "ROUTING CHECK";     rc_print 2>&1 | head -n 150
        dg_section "FAILOVER";          fo_show 2>&1
        dg_section "INTERFACES";        ip -4 -o addr show 2>&1 | awk '{ print $2, $4 }'
        dg_section "IP RULES";          ip rule show 2>&1
        dg_section "ROUTE main";        ip route show table main 2>&1 | head -n 40
        for dg_t in WAN1 WAN2 OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
            dg_tb=$(get_target_info "$dg_t" | cut -d' ' -f1)
            case "$dg_tb" in 254|253|'') continue ;; esac
            dg_rt=$(ip route show table "$dg_tb" 2>/dev/null)
            [ -n "$dg_rt" ] || ! ip rule show 2>/dev/null | grep -q "lookup $dg_tb\$" || dg_rt="(empty, but a rule points here)"
            [ -n "$dg_rt" ] && { dg_section "ROUTE table $dg_tb ($dg_t)"; echo "$dg_rt" | head -n 20; }
        done
        dg_section "MANGLE PREROUTING"; iptables -t mangle -S PREROUTING 2>&1 | head -n 80
        dg_section "MANGLE OUTPUT";     iptables -t mangle -S OUTPUT 2>&1 | head -n 40
        dg_section "MANGLE FORWARD (first lines)"; iptables -t mangle -S FORWARD 2>&1 | head -n 20
        dg_section "IPSETS";            ipset list -t 2>/dev/null | awk '/^Name:/ { n = $2 } /^Number of entries:/ { print n, $4 }' | grep -E '^ASN' | head -n 300
        dg_section "DNSMASQ (excerpt)"; grep -vE '^(ipset=|dhcp-host=|address=)' /etc/dnsmasq.conf 2>/dev/null | grep -vE '^\s*(#|$)' | head -n 60
        dg_section "VPN DIRECTOR";      cat /jffs/openvpn/vpndirector_rulelist 2>/dev/null | tr '<' '\n' | grep . | awk -F'>' 'BEGIN { OFS = ">" } NF >= 5 { $2 = "-" } { print }' | head -n 60
        dg_section "STATISTICS";        ts_diag 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | head -n 60
        dg_section "SYSTEM LOG (ASN Manager)"; grep -h 'ASNmanager' /tmp/syslog.log-1 /tmp/syslog.log 2>/dev/null | tail -n 100
        dg_section "SYSTEM LOG (dnsmasq errors)"; grep -hE 'dnsmasq.*(fail|error|refused|warning)' /tmp/syslog.log 2>/dev/null | tail -n 30
    } > "$DG_FILE.raw" 2>&1
    # domains of the entries -> domain-NN.<ending> (the same name everywhere in the file), longest first
    : > "$DG_FILE.dom"
    if [ $DG_FULL -eq 0 ] && [ -s "$CUSTOM_FILE" ]; then
        awk -F: '$4 == "dom" && $5 != "" { print length($5) "\t" $5 }' "$CUSTOM_FILE" | sort -t "$(printf '\t')" -k1,1nr | cut -f2 |
            awk '{ n = split($0, p, "."); printf "%s\tdomain-%02d.%s\n", $0, NR, p[n] }' > "$DG_FILE.dom"
    fi
    dg_mask "$DG_FILE.dom" < "$DG_FILE.raw" > "$DG_FILE"; rm -f "$DG_FILE.raw" "$DG_FILE.dom"
    # the router's web server delivers only some file types from /www/ext (.js, .htm ...): the page fetches .htm
    if [ -d "$WEB_DIR" ]; then rm -f "$WEB_DIR/diag.txt"; cp -f "$DG_FILE" "$WEB_DIR/diag.htm"; fi
    echo "Diagnostic bundle written: $DG_FILE ($(wc -c < "$DG_FILE") bytes)$([ -d "$WEB_DIR" ] && echo " - download it in the WebUI (Diagnostics)")"
}
# masks: own public addresses, VPN servers, MAC addresses, global IPv6 addresses, WireGuard / OpenVPN keys
dg_mask() {
    dm_list=""
    for dm_v in wan0_ipaddr wan0_gateway wan0_realip_ip wan1_ipaddr wan1_gateway wan1_realip_ip \
                vpn_client1_addr vpn_client2_addr vpn_client3_addr vpn_client4_addr vpn_client5_addr \
                wgc1_ep_addr wgc2_ep_addr wgc3_ep_addr wgc4_ep_addr wgc5_ep_addr ddns_hostname_x; do
        dm_x=$(nvram get "$dm_v" 2>/dev/null); [ -n "$dm_x" ] && dm_list="$dm_list $dm_x"
    done
    [ -s "$EP_CACHE" ] && dm_list="$dm_list $(cut -d' ' -f1 "$EP_CACHE" | tr '\n' ' ')"
    [ -f "$WEB_DIR/pubip.js" ] && dm_list="$dm_list $(grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' "$WEB_DIR/pubip.js" | tr '\n' ' ')"
    # the addresses of the VPN client tunnels (given by the VPN provider) - private, but they point to the provider
    dm_tun=$(ip -4 -o addr show 2>/dev/null | awk '$2 ~ /^(wgc[0-9]|tun1[0-9])$/ { split($4, a, "/"); printf "%s ", a[1] }')
    awk -v list="$dm_list" -v tun="$dm_tun" -v domf="${1:-/dev/null}" '
        BEGIN {
            n = split(list, L, " "); for (i = 1; i <= n; i++) if (L[i] !~ /^(0\.0\.0\.0|10\.|127\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)/ && L[i] != "") { m++; S[m] = L[i]; R[m] = "<masked>" }
            n = split(tun, T, " "); for (i = 1; i <= n; i++) if (T[i] != "") { m++; S[m] = T[i]; R[m] = "<tunnel-ip>" }
            while ((getline l < domf) > 0) { split(l, d, "\t"); nd++; D[nd] = d[1]; DR[nd] = d[2] }
        }
        # replace whole names only: "zdf.de" also in "nrodl.zdf.de", but not inside "heute-zdf.de"
        function dom(s, a, b,   o, p, c) {
            o = ""
            while ((p = index(s, a)) > 0) {
                c = (p > 1) ? substr(s, p - 1, 1) : ""
                if (c ~ /[A-Za-z0-9-]/) { o = o substr(s, 1, p + length(a) - 1); s = substr(s, p + length(a)); continue }
                o = o substr(s, 1, p - 1) b; s = substr(s, p + length(a))
            }
            return o s
        }
        {
            for (i = 1; i <= m; i++) { while ((p = index($0, S[i])) > 0) $0 = substr($0, 1, p - 1) R[i] substr($0, p + length(S[i])) }
            for (i = 1; i <= nd; i++) if (index($0, D[i])) $0 = dom($0, D[i], DR[i])
            gsub(/[23][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]:[0-9a-fA-F:]*:[0-9a-fA-F]*/, "<ipv6>")
            gsub(/[0-9A-Fa-f][0-9A-Fa-f]:[0-9A-Fa-f][0-9A-Fa-f]:[0-9A-Fa-f][0-9A-Fa-f]:[0-9A-Fa-f][0-9A-Fa-f]:[0-9A-Fa-f][0-9A-Fa-f]:[0-9A-Fa-f][0-9A-Fa-f]/, "xx:xx:xx:xx:xx:xx")
            gsub(/[A-Za-z0-9+\/]{43}=/, "<key>")
            print
        }'
}

# ---------- CLI actions ----------
cli_list() {
    [ -s "$ASN_FILE" ] || [ -s "$CUSTOM_FILE" ] || [ -s "$OFF_FILE" ] || { echo "ASN list is empty."; return 0; }
    while IFS=':' read -r asn dest src_ip; do
        [ -z "$asn" ] && continue
        cl_nm=$(name_of "$asn"); cl_nt=$(note_of "$asn")
        printf "AS%-10s -> %-6s %s%s%s\n" "$asn" "$dest" "${cl_nm:+$cl_nm  }" "${src_ip:+[Src: $src_ip]}" "${cl_nt:+  # $cl_nt}"
    done < "$ASN_FILE"
    [ -s "$CUSTOM_FILE" ] && cu_list
    off_list
    return 0
}

# add <TARGET> <ASN> [ASN ...] [--src IP]
cli_add() {
    dest=$(norm_dest "$1") || { echo "Invalid target '$1' (use: $VALID_DESTS)"; return 1; }
    shift
    src=""; asns=""; add_note=""
    while [ $# -gt 0 ]; do
        case "$1" in
            --src) src="$2"; shift; [ $# -gt 0 ] && shift ;;
            --note) add_note=$(printf '%s' "$2" | note_clean); shift; [ $# -gt 0 ] && shift ;;
            *) asns="$asns $1"; shift ;;
        esac
    done
    src=$(norm_src "$src")
    if ! is_valid_src "$src"; then echo "Invalid source IP '$src'"; return 1; fi
    n=0; cn=0; added=""; nkeys=""
    set -f
    for raw in $(echo "$asns" | tr ',;' '  '); do
        k=$(cu_kind "$raw") || { echo "Skipping invalid entry '$raw'"; continue; }
        case "$k" in
            asn*)
                asn=${k#asn }
                sed -i "/^${asn}:/d" "$ASN_FILE"
                [ -s "$OFF_FILE" ] && sed -i "/^A|${asn}:/d" "$OFF_FILE"
                echo "${asn}:${dest}:${src}" >> "$ASN_FILE"
                n=$((n + 1)); added="$added $asn"; nkeys="$nkeys $asn" ;;
            *)
                cid=$(cu_save "${k%% *}" "$dest" "$src" "${k#* }")
                cn=$((cn + 1)); added="$added $cid"; nkeys="$nkeys ${k%% *}:${k#* }" ;;
        esac
    done
    set +f
    # the note (optional) goes to every entry of this input
    if [ -n "$add_note" ] && [ -n "$nkeys" ]; then
        mkdir -p "$ADDON_DIR" 2>/dev/null
        { awk -F'\t' -v ks="$nkeys" 'BEGIN { n = split(ks, a, " "); for (i = 1; i <= n; i++) k[a[i]] = 1 } !($1 in k)' "$NOTES_FILE" 2>/dev/null
          for nk in $nkeys; do printf '%s\t%s\n' "$nk" "$add_note"; done; } > "$NOTES_FILE.new" && mv -f "$NOTES_FILE.new" "$NOTES_FILE"
    fi
    sort -u "$ASN_FILE" -o "$ASN_FILE" 2>/dev/null
    [ $((n + cn)) -gt 0 ] || { echo "No valid ASN, IP/CIDR or domain given."; return 1; }
    [ $n -gt 0 ] && ( names_fill 10 >/dev/null 2>&1 & )
    mark_pending $added
    if [ $cn -eq 0 ]; then echo "Saved $n ASN(s) -> ${dest}${src:+ (Src: $src)}. Apply rules to activate."
    elif [ $n -eq 0 ]; then echo "Saved $cn IP/domain entry(ies) -> ${dest}${src:+ (Src: $src)}. Apply rules to activate."
    else echo "Saved $n ASN(s) and $cn IP/domain entry(ies) -> ${dest}${src:+ (Src: $src)}. Apply rules to activate."; fi
}

# preset <NR> <TARGET> [--src IP]
cli_preset() {
    list=$(preset_asns "$1") || { echo "Invalid preset '$1'"; return 1; }
    [ -z "$list" ] && { echo "Invalid preset '$1' (1-${PRESET_COUNT})"; return 1; }
    shift
    d="$1"; shift
    cli_add "$d" $list "$@"
}

# edit <ASN> <TARGET> [SRC-IP]
cli_edit() {
    case "$1" in
        C[0-9]*|c[0-9]*)
            ced_id="C${1#?}"
            off_has "C|$ced_id" && { echo "${ced_id} is switched off - switch it on first (on ${ced_id})."; return 1; }
            cu_has "$ced_id" || { echo "${ced_id} is not in the list."; return 1; }
            ced_d=$(norm_dest "$2") || { echo "Invalid target '$2'"; return 1; }
            ced_s=$(norm_src "$3"); is_valid_src "$ced_s" || { echo "Invalid source IP '$3'"; return 1; }
            awk -F: -v OFS=: -v id="$ced_id" -v d="$ced_d" -v s="$ced_s" '$1 == id { $2 = d; $3 = s } { print }' "$CUSTOM_FILE" > "$CUSTOM_FILE.new" && mv -f "$CUSTOM_FILE.new" "$CUSTOM_FILE"
            mark_pending "$ced_id"
            echo "Updated ${ced_id} -> ${ced_d}${ced_s:+ (Src: $ced_s)}. Apply rules to activate."
            return 0 ;;
    esac
    asn=$(norm_asn "$1") || { echo "Invalid ASN '$1'"; return 1; }
    off_has "A|$asn" && { echo "AS${asn} is switched off - switch it on first (on AS${asn})."; return 1; }
    grep -q "^${asn}:" "$ASN_FILE" || { echo "AS${asn} is not in the list."; return 1; }
    norm_dest "$2" >/dev/null || { echo "Invalid target '$2'"; return 1; }
    if ! is_valid_src "$(norm_src "$3")"; then echo "Invalid source IP '$3'"; return 1; fi
    if [ -n "$3" ]; then cli_add "$2" "$asn" --src "$3"; else cli_add "$2" "$asn"; fi >/dev/null || { echo "Update failed"; return 1; }
    echo "Updated AS${asn} -> $(norm_dest "$2")${3:+ (Src: $3)}. Apply rules to activate."
}

# import <replace|merge> <ASN:TARGET:SRC>[;...]   (SRC may be a comma separated list of IPs)
cli_import() {
    mode="$1"; [ $# -gt 0 ] && shift
    case "$mode" in replace|merge) ;; *) echo "Mode must be replace or merge"; return 1 ;; esac
    set -f
    # tokens split at ';' ',' and blanks; a token without ':' that is an IP extends the previous entry's sources
    list=$(echo "$*" | tr ';, ' '\n\n\n' | awk 'NF {
            if (index($0, ":")) { if (e != "") print e; e = $0 }
            else if ($0 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ && e != "") e = e "," $0
            else { if (e != "") print e; e = ""; print "BAD:" $0 } }
        END { if (e != "") print e }')
    [ "$mode" = "replace" ] && : > "$ASN_FILE"
    n=0; bad=0; added=""
    for e in $list; do
        case "$e" in BAD:*) bad=$((bad + 1)); continue ;; esac
        asn=$(norm_asn "${e%%:*}") || { bad=$((bad + 1)); continue; }
        rest="${e#*:}"
        [ "$rest" = "$e" ] && { bad=$((bad + 1)); continue; }
        case "$rest" in *:*) src="${rest#*:}"; d="${rest%%:*}" ;; *) src=""; d="$rest" ;; esac
        dest=$(norm_dest "$d") || { bad=$((bad + 1)); continue; }
        src=$(norm_src "$src")
        if ! is_valid_src "$src"; then bad=$((bad + 1)); continue; fi
        sed -i "/^${asn}:/d" "$ASN_FILE"
        [ -s "$OFF_FILE" ] && sed -i "/^A|${asn}:/d" "$OFF_FILE"
        echo "${asn}:${dest}:${src}" >> "$ASN_FILE"
        n=$((n + 1)); added="$added $asn"
    done
    set +f
    sort -u "$ASN_FILE" -o "$ASN_FILE" 2>/dev/null
    mark_pending $added
    skipped=""; [ $bad -gt 0 ] && skipped=", $bad invalid entries skipped"
    echo "Imported $n ASN(s) (${mode})${skipped}. Apply rules to activate."
}

# the traffic statistics keep the numbers of a removed IP / domain entry under its id (C9 ...): remember what it was,
# so the table can still show "*.akamaized.net (removed)" instead of only "C9"
CU_GONE="/jffs/addons/asnmanager/removed_entries.txt"
cu_gone_note() {             # ID [file]  (the file of the switched-off entries: "C|ID:...")
    [ -n "$1" ] || return 0
    cgn=$(awk -F: -v id="$1" '$1 == id || $1 == "C|" id { print id "\t" $4 "\t" $5; exit }' "${2:-$CUSTOM_FILE}" 2>/dev/null)
    [ -n "$cgn" ] || return 0
    mkdir -p "$(dirname "$CU_GONE")"
    { awk -F'\t' -v id="$1" '$1 != id' "$CU_GONE" 2>/dev/null; echo "$cgn"; } | tail -n 500 > "$CU_GONE.new" && mv -f "$CU_GONE.new" "$CU_GONE"
}

# =====================================================================
#  Switched-off rules: kept in the list, but not applied (GitHub issue #8)
#  /jffs/scripts/asnm_off.txt, the lines as they were in their list:  "A|<asn>:<target>:<sources>" (ASN list)
#  and "C|C<n>:<target>:<sources>:ip|dom:<value>" (custom entries). Out of the lists, every apply / check / export
#  sees only the rules that are on; id, target, devices and note stay and come back when it is switched on.
# =====================================================================
OFF_FILE="/jffs/scripts/asnm_off.txt"
off_has() { grep -q "^$1:" "$OFF_FILE" 2>/dev/null; }
# the ids / ASNs of one input: C12, AS15169, 15169, a domain or IP range of a custom entry
off_ids() {          # $1 = custom file to look the values up in ("" = only ids and ASNs), then the tokens
    oi_f=$1; shift
    set -f
    for oi_r in $(echo "$*" | tr ',;' '  '); do
        case "$oi_r" in C[0-9]*|c[0-9]*) echo "C${oi_r#?}"; continue ;; esac
        oi_k=$(cu_kind "$oi_r") || { echo "?$oi_r"; continue; }
        case "$oi_k" in
            asn*) echo "A${oi_k#asn }" ;;
            *) oi_id=$(awk -F: -v k="${oi_k%% *}" -v v="${oi_k#* }" '$4 == k && $5 == v { sub(/^C\|/, "", $1); print $1; exit }' "$oi_f" 2>/dev/null)
               if [ -n "$oi_id" ]; then echo "$oi_id"; else echo "?$oi_r"; fi ;;
        esac
    done
    set +f
}
# off <ENTRY>...: take rules out of the lists (they stay in the off file)
cli_off() {
    [ $# -gt 0 ] || { echo "Usage: off <ASN|C1|domain|IP range>...   (switch rules off without deleting them)"; return 1; }
    of_n=0; of_skip=""
    mkdir -p "$(dirname "$OFF_FILE")"; touch "$OFF_FILE"
    for of_i in $(off_ids "$CUSTOM_FILE" "$@"); do
        case "$of_i" in
            A*) of_a=${of_i#A}; of_l=$(grep "^${of_a}:" "$ASN_FILE" 2>/dev/null | head -n 1)
                if [ -n "$of_l" ]; then
                    sed -i "/^A|${of_a}:/d" "$OFF_FILE"; echo "A|$of_l" >> "$OFF_FILE"; sed -i "/^${of_a}:/d" "$ASN_FILE"; of_n=$((of_n + 1))
                else of_skip="$of_skip AS$of_a"; fi ;;
            C*) of_l=$(grep "^${of_i}:" "$CUSTOM_FILE" 2>/dev/null | head -n 1)
                if [ -n "$of_l" ]; then
                    sed -i "/^C|${of_i}:/d" "$OFF_FILE"; echo "C|$of_l" >> "$OFF_FILE"; sed -i "/^${of_i}:/d" "$CUSTOM_FILE"; of_n=$((of_n + 1))
                else of_skip="$of_skip $of_i"; fi ;;
            *)  of_skip="$of_skip ${of_i#?}" ;;
        esac
    done
    [ $of_n -gt 0 ] && mark_pending
    [ -n "$of_skip" ] && echo "Not on (or not in the list):$of_skip"
    echo "Switched off $of_n rule(s) - they stay in the list. Apply rules to activate."
    [ $of_n -gt 0 ]
}
# on <ENTRY>...: put switched-off rules back into their lists
cli_on() {
    [ $# -gt 0 ] || { echo "Usage: on <ASN|C1|domain|IP range>...   (switch rules on again)"; return 1; }
    on_n=0; on_skip=""; on_ids=""
    for on_i in $(off_ids "$OFF_FILE" "$@"); do
        case "$on_i" in
            A*) on_a=${on_i#A}; on_l=$(sed -n "s/^A|\(${on_a}:.*\)/\1/p" "$OFF_FILE" 2>/dev/null | head -n 1)
                [ -n "$on_l" ] || { on_skip="$on_skip AS$on_a"; continue; }
                # added again in the meantime: the rule in the list wins
                grep -q "^${on_a}:" "$ASN_FILE" 2>/dev/null || echo "$on_l" >> "$ASN_FILE"
                sed -i "/^A|${on_a}:/d" "$OFF_FILE"; on_n=$((on_n + 1)); on_ids="$on_ids $on_a" ;;
            C*) on_l=$(sed -n "s/^C|\(${on_i}:.*\)/\1/p" "$OFF_FILE" 2>/dev/null | head -n 1)
                [ -n "$on_l" ] || { on_skip="$on_skip $on_i"; continue; }
                on_kv=$(echo "$on_l" | cut -d: -f4-)
                [ -f "$CUSTOM_FILE" ] || : > "$CUSTOM_FILE"
                awk -F: -v kv="$on_kv" '($4 ":" $5) == kv { f = 1 } END { exit !f }' "$CUSTOM_FILE" || echo "$on_l" >> "$CUSTOM_FILE"
                sed -i "/^C|${on_i}:/d" "$OFF_FILE"; on_n=$((on_n + 1)); on_ids="$on_ids $on_i" ;;
            *)  on_skip="$on_skip ${on_i#?}" ;;
        esac
    done
    sort -u "$ASN_FILE" -o "$ASN_FILE" 2>/dev/null
    [ -s "$OFF_FILE" ] || rm -f "$OFF_FILE"
    [ $on_n -gt 0 ] && mark_pending $on_ids
    [ -n "$on_skip" ] && echo "Not switched off (or not in the list):$on_skip"
    echo "Switched on $on_n rule(s). Apply rules to activate."
    [ $on_n -gt 0 ]
}
off_list() {
    [ -s "$OFF_FILE" ] || return 0
    echo "--- switched off (kept, not applied - \"on <ID>\" switches them on) ---"
    while IFS='|' read -r ol_k ol_l; do
        case "$ol_k" in
            A) ol_a=${ol_l%%:*}; ol_r=${ol_l#*:}; ol_d=${ol_r%%:*}; ol_s=${ol_r#*:}; [ "$ol_s" = "$ol_r" ] && ol_s=""
               printf "AS%-10s -> %-6s %s%s  (off)\n" "$ol_a" "$ol_d" "$(name_of "$ol_a")" "${ol_s:+  [Src: $ol_s]}" ;;
            C) echo "$ol_l" | { IFS=: read -r ol_id ol_d ol_s ol_kk ol_v
               [ "$ol_kk" = "dom" ] && ol_v="*.$ol_v"
               printf "%-5s %-6s -> %-6s %s  (off)\n" "$ol_id" "$ol_kk" "$ol_d" "$ol_v${ol_s:+  [Src: $ol_s]}"; } ;;
        esac
    done < "$OFF_FILE"
}
# for data.js: "off":[...] - ASN rules {"asn":..} and custom entries {"id":..,"kind":..}
off_json() {
    printf '"off":['
    [ -s "$OFF_FILE" ] && awk -F'|' -v nmf="$NAMES_FILE" -v ntf="$NOTES_FILE" '
        BEGIN { while ((getline l < nmf) > 0) { split(l, a, "\t"); nm[a[1]] = a[2] }
                while ((getline l < ntf) > 0) { split(l, a, "\t"); nt[a[1]] = a[2] } }
        function js(s) { gsub(/["\\]/, "", s); return s }
        $1 == "A" { split($2, f, ":"); if (f[1] !~ /^[0-9]+$/ || f[2] !~ /^(WAN|WAN1|WAN2|OVPN[1-5]|WGC[1-5])$/) next
                    s = f[3]; gsub(/[^0-9.,]/, "", s)
                    printf "%s{\"asn\":\"%s\",\"dest\":\"%s\",\"src\":\"%s\",\"name\":\"%s\",\"note\":\"%s\"}", (n++ ? "," : ""), f[1], f[2], s, js(nm[f[1]]), js(nt[f[1]]) }
        $1 == "C" { split($2, f, ":"); if (f[1] !~ /^C[0-9]+$/ || f[2] !~ /^(WAN|WAN1|WAN2|OVPN[1-5]|WGC[1-5])$/ || f[4] !~ /^(ip|dom)$/) next
                    s = f[3]; gsub(/[^0-9.,]/, "", s); v = f[5]; gsub(/[^A-Za-z0-9.\/-]/, "", v)
                    printf "%s{\"id\":\"%s\",\"dest\":\"%s\",\"src\":\"%s\",\"kind\":\"%s\",\"value\":\"%s\",\"note\":\"%s\"}", (n++ ? "," : ""), f[1], f[2], s, f[4], v, js(nt[f[4] ":" f[5]]) }' "$OFF_FILE"
    printf '],'
}
# offimport <replace|merge> <A|ASN:TARGET:SRC or C|TARGET:SRC:KIND:VALUE>[;...]   (restore of a backup)
cli_offimport() {
    oim_mode=$1; [ $# -gt 0 ] && shift
    case "$oim_mode" in replace|merge) ;; *) echo "Mode must be replace or merge"; return 1 ;; esac
    mkdir -p "$(dirname "$OFF_FILE")"
    [ "$oim_mode" = "replace" ] && : > "$OFF_FILE"
    oim_n=0
    set -f
    for oim_e in $(echo "$*" | tr ';' ' '); do
        oim_v=${oim_e#?|}
        case "$oim_e" in
            A\|*) oim_a=$(norm_asn "${oim_v%%:*}") || continue; oim_r=${oim_v#*:}
                  oim_d=$(norm_dest "${oim_r%%:*}") || continue; oim_s=""; case "$oim_r" in *:*) oim_s=$(norm_src "${oim_r#*:}") ;; esac
                  is_valid_src "$oim_s" || continue
                  grep -q "^${oim_a}:" "$ASN_FILE" 2>/dev/null && continue          # on in the list: stays on
                  sed -i "/^A|${oim_a}:/d" "$OFF_FILE"; echo "A|${oim_a}:${oim_d}:${oim_s}" >> "$OFF_FILE" ;;
            C\|*) oim_d=$(norm_dest "$(echo "$oim_v" | cut -d: -f1)") || continue
                  oim_s=$(norm_src "$(echo "$oim_v" | cut -d: -f2)"); is_valid_src "$oim_s" || continue
                  oim_k=$(echo "$oim_v" | cut -d: -f3); oim_x=$(echo "$oim_v" | cut -d: -f4)
                  case "$oim_k" in
                      ip)  cu_is_cidr "$oim_x" || continue; case "$oim_x" in */*) ;; *) oim_x="$oim_x/32" ;; esac ;;
                      dom) oim_x=$(cu_norm_domain "$oim_x") || continue ;;
                      *)   continue ;;
                  esac
                  awk -F: -v k="$oim_k" -v v="$oim_x" '($4 == k && $5 == v) { f = 1 } END { exit !f }' "$CUSTOM_FILE" "$OFF_FILE" 2>/dev/null && continue
                  echo "C|$(cu_next_id):${oim_d}:${oim_s}:${oim_k}:${oim_x}" >> "$OFF_FILE" ;;
            *)    continue ;;
        esac
        oim_n=$((oim_n + 1))
    done
    set +f
    [ -s "$OFF_FILE" ] || rm -f "$OFF_FILE"
    echo "Imported $oim_n switched-off rule(s) (${oim_mode})."
}
cli_remove() {
    n=0; cn=0
    set -f
    for raw in $(echo "$*" | tr ',;' '  '); do
        case "$raw" in
            C[0-9]*|c[0-9]*)
                cid="C${raw#?}"
                cu_has "$cid" && { cu_gone_note "$cid"; sed -i "/^${cid}:/d" "$CUSTOM_FILE"; cn=$((cn + 1)); }
                off_has "C|$cid" && { cu_gone_note "$cid" "$OFF_FILE"; sed -i "/^C|${cid}:/d" "$OFF_FILE"; cn=$((cn + 1)); }
                continue ;;
        esac
        k=$(cu_kind "$raw") || continue
        case "$k" in
            asn*) a=${k#asn }; grep -q "^${a}:" "$ASN_FILE" && n=$((n + 1)); sed -i "/^${a}:/d" "$ASN_FILE"
                  off_has "A|$a" && { sed -i "/^A|${a}:/d" "$OFF_FILE"; n=$((n + 1)); } ;;
            *)
                kk=${k%% *}; vv=${k#* }
                if awk -F: -v k="$kk" -v v="$vv" '$4 == k && $5 == v { f = 1 } END { exit !f }' "$CUSTOM_FILE" 2>/dev/null; then
                    cn=$((cn + 1))
                    cu_gone_note "$(awk -F: -v k="$kk" -v v="$vv" '$4 == k && $5 == v { print $1; exit }' "$CUSTOM_FILE")"
                    awk -F: -v k="$kk" -v v="$vv" '!($4 == k && $5 == v)' "$CUSTOM_FILE" > "$CUSTOM_FILE.new" && mv -f "$CUSTOM_FILE.new" "$CUSTOM_FILE"
                fi
                cr_o=$(awk -F: -v k="$kk" -v v="$vv" '$1 ~ /^C\|/ && $4 == k && $5 == v { print substr($1, 3); exit }' "$OFF_FILE" 2>/dev/null)
                [ -n "$cr_o" ] && { cu_gone_note "$cr_o" "$OFF_FILE"; sed -i "/^C|${cr_o}:/d" "$OFF_FILE"; cn=$((cn + 1)); } ;;
        esac
    done
    set +f
    [ $((n + cn)) -gt 0 ] && mark_pending
    notes_prune
    if [ $cn -eq 0 ]; then echo "Removed $n ASN(s). Apply rules to activate."
    else echo "Removed $n ASN(s) and $cn IP/domain entry(ies). Apply rules to activate."; fi
}

cli_clear() {
    > "$ASN_FILE"
    [ -f "$CUSTOM_FILE" ] && : > "$CUSTOM_FILE"
    rm -f "$NOTES_FILE" "$OFF_FILE"
    mark_pending
    echo "All ASNs cleared. Apply rules to remove active routing."
}

# apply [smart|cache|force]
#   smart (default): only the custom entries if the ASN list is unchanged since the last build, otherwise like cache
#   cache:  rebuild every ASN rule from the saved subnets, download only ASNs that are not cached yet
#   force:  download the subnets of every ASN again, then rebuild (the daily schedule does this anyway)
APPLIED_ASNS="/tmp/asnmanager-applied.asns"
# Apply turns safemode off; afterwards the self-test watches the router
cli_apply() {
    sm_on && { rm -f "$SM_RT" "$SM_FLAG"; sm_log "turned off by Apply"; echo "Safemode turned off - the rules are applied again."; sgd_write >/dev/null 2>&1; }
    # one dnsmasq restart at the end instead of one per step (also in the rebuild in the background: the variable is passed on)
    rm -f "$DNSMASQ_PENDING"; export DNSMASQ_DEFER=1
    cli_apply_run "$@"; ca_rc=$?
    DNSMASQ_DEFER=""
    # answers from DNS caches and connections opened on the old way would keep a site on the wrong line.
    # A pending dnsmasq restart (and the restart of AdGuard Home that follows it, about a minute) runs in the
    # background - AdGuard Home starts with an empty cache then; without it the cache is emptied here.
    if [ -f "$DNSMASQ_PENDING" ]; then
        # the page keeps its buttons locked while restart.js says "on" (it asks every 5 seconds)
        [ -d "$WEB_DIR" ] && printf '{"on":1,"ts":%s}\n' "$(date +%s)" > "$WEB_DIR/restart.js"
        ( dnsmasq_pending_run; [ -d "$WEB_DIR" ] && printf '{"on":0,"ts":%s}\n' "$(date +%s)" > "$WEB_DIR/restart.js"; dns_export ) </dev/null >/dev/null 2>&1 &
        echo "dnsmasq and AdGuard Home restart in the background (about a minute)."
        tmark "dnsmasq restart started in the background"
    else
        agh_cache_clear; tmark "AdGuard Home cache"
    fi
    ct_fix apply; tmark "connections on a wrong line closed"
    sm_watch_start apply
    return $ca_rc
}
cli_apply_run() {
    amode="${1:-smart}"
    case "$amode" in full|reload) amode=force ;; esac
    # (the marking rules must already be in the form of v3.4.0: after an update the first apply rebuilds them)
    if [ "$amode" = "smart" ] && [ -s "$ASN_FILE" ] && cmp -s "$ASN_FILE" "$APPLIED_ASNS" && \
       ipset list -n 2>/dev/null | grep -qE '^ASNU?_' && iptables -t mangle -S PREROUTING 2>/dev/null | grep -q -- "--mark 0x0/$MARK_MASK"; then
        echo "ASN list unchanged since the last build - applying the IP / domain entries only."
        tmark "start"
        : > "$CU_STATUS"; cu_apply
        mark_applied
        cu_list
        tmark "list"
        echo "Rules applied: ASN rules kept, custom entries applied."
        ( DNSMASQ_DEFER=""; rc_check >/dev/null 2>&1; [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1 ) </dev/null >/dev/null 2>&1 &
        { dnsf_on || dnsd_on; } && dnsf_sync >/dev/null 2>&1
        tmark "DNS follows the route / DNS per device"
        return 0
    fi
    wmode="force"; [ "$amode" != "force" ] && wmode=""
    if [ ! -s "$ASN_FILE" ]; then
        cleanup_rules
        > "$STATS_FILE"
        mark_applied
        cu_apply                       # custom entries (or the removal of their rules, sets and dnsmasq lines)
        if [ -s "$CUSTOM_FILE" ]; then echo "No ASNs in the list - ASN rules removed, custom entries applied."
        else echo "ASN list is empty - all ASN routing rules removed."; fi
        { dnsf_on || dnsd_on; } && dnsf_sync >/dev/null 2>&1
        return 0
    fi
    tmark "start"
    rebuild_worker || return 1
    tmark "worker script written"
    if [ -n "$wmode" ]; then
        echo "Fetching subnets for $(grep -c . "$ASN_FILE") ASN(s)..."
    else
        echo "Rebuilding rules from cache, downloading only missing ASNs..."
    fi
    rm -f /tmp/asn_progress.txt /tmp/asnmanager-time.log
    ASN_QUICK=1 ASNM_NOEXPORT=1 "$WORKER_SCRIPT" $wmode >/dev/null 2>&1 &     # the page data is written once, at the end
    wpid=$!
    while kill -0 "$wpid" 2>/dev/null; do
        if [ -n "$JOB_ID" ] && [ -s /tmp/asn_progress.txt ]; then
            read -r pn pt pasn pdest < /tmp/asn_progress.txt
            case "$pn$pt$pasn" in *[!0-9]*|'') ;; *)
                job_status "$JOB_ID" "$JOB_ACT" "running" "AS${pasn} -> $(echo "$pdest" | tr -cd 'A-Z0-9') (${pn}/${pt})" "$pn" "$pt" ;;
            esac
        fi
        sleep 2
    done
    wait "$wpid" 2>/dev/null
    if [ -n "$ASNM_TIME" ] && [ -s /tmp/asnmanager-time.log ]; then
        awk -v p="$TM_LAST" '{ printf "[time] %6.2f s    %s\n", $1 - p, substr($0, index($0, " ") + 1); p = $1 }' /tmp/asnmanager-time.log
        TM_LAST=$(tail -n 1 /tmp/asnmanager-time.log | cut -d' ' -f1)
    fi
    tmark "worker: end"
    mark_applied
    ok=0; fail=0
    while IFS=':' read -r asn dest src_ip; do
        [ -z "$asn" ] && continue
        cnt=$(grep "^${asn}:${dest}:" "$STATS_FILE" 2>/dev/null | head -n 1 | cut -d':' -f3)
        if [ -n "$cnt" ]; then
            echo "[OK]   AS${asn} -> ${dest}${src_ip:+ [Src: $src_ip]} (${cnt} subnets)"; ok=$((ok + 1))
        else
            echo "[FAIL] AS${asn} -> ${dest} (0 subnets found)"; fail=$((fail + 1))
        fi
    done < "$ASN_FILE"
    echo "Rules applied: ${ok} OK, ${fail} failed."
    tmark "summary"
    ep_guard_sync >/dev/null 2>&1
    fo_round_safe >/dev/null 2>&1
    tmark "tunnel protection, failover"
    # the routing check only looks and repairs (its result is for the page): in the background, the Apply is done
    ( DNSMASQ_DEFER=""; rc_check >/dev/null 2>&1; [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1 ) </dev/null >/dev/null 2>&1 &
    { dnsf_on || dnsd_on; } && dnsf_sync >/dev/null 2>&1
    tmark "DNS follows the route / DNS per device"
}

cli_schedule() {
    case "$1" in ''|*[!0-9]*) echo "Interval must be 1-30 days"; return 1 ;; esac
    [ "$1" -ge 1 ] && [ "$1" -le 30 ] || { echo "Interval must be 1-30 days"; return 1; }
    echo "$2" | grep -qE '^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$' || { echo "Time must be HH:MM (24h)"; return 1; }
    echo "INTERVAL=$1" > "$SCHEDULE_FILE"
    echo "TIME=$2" >> "$SCHEDULE_FILE"
    apply_schedule
    echo "Auto-refresh set: every $1 day(s) at $2."
}

# IPv4 addresses of a name. Ignores 0.0.0.0 / 127.x answers from ad blockers and retries with public DNS.
resolve_ipv4() {
    if is_valid_ip "$1"; then echo "$1"; return 0; fi
    for srv in "" 1.1.1.1 8.8.8.8; do
        r=$(nsl "$1" $srv 2>/dev/null | nsl_v4 | grep -vE '^(0\.|127\.)' | awk '!s[$0]++' | head -n 4)
        [ -n "$r" ] && { echo "$r"; return 0; }
    done
    return 1
}

# "AS<num> <holder>" for an IP, with fallbacks if ip-api.com is unreachable or rate-limited
asn_of_ip() {
    r=$(curl -fsSk --connect-timeout 5 -m 8 "http://ip-api.com/line/$1?fields=as" 2>/dev/null | head -n 1)
    echo "$r" | grep -qE '^AS[0-9]+' || r=$(curl -fsSk --connect-timeout 5 -m 8 "https://ipinfo.io/$1/org" 2>/dev/null | head -n 1)
    if ! echo "$r" | grep -qE '^AS[0-9]+'; then
        n=$(curl -fsSk --connect-timeout 5 -m 10 "https://stat.ripe.net/data/network-info/data.json?resource=$1" 2>/dev/null \
            | grep -oE '"asns": *\[ *"?[0-9]+' | grep -oE '[0-9]+$' | head -n 1)
        [ -n "$n" ] && r="AS$n"
    fi
    echo "$r" | grep -qE '^AS[0-9]+' || return 1
    echo "$r" | tr -cd 'A-Za-z0-9 .,&()+/_-' | cut -c1-80
}

cli_lookup() {
    target=$(echo "$1" | sed -E 's#https?://##' | cut -d'/' -f1 | cut -d':' -f1)
    is_valid_host "$target" || { echo "Invalid domain or IP"; return 1; }
    ips=$(resolve_ipv4 "$target") || { echo "Could not resolve $target"; return 1; }
    found=""
    for ip in $ips; do
        info=$(asn_of_ip "$ip") || { echo "$ip -> lookup failed"; continue; }
        num=$(echo "$info" | grep -oE '^AS[0-9]+' | sed 's/^AS//')
        holder=$(echo "$info" | sed -E 's/^AS[0-9]+ ?//')
        [ -n "$holder" ] && grep -q "^${num}:" "$ASN_FILE" 2>/dev/null && name_set "$num" "$holder"
        in_list=$(grep "^${num}:" "$ASN_FILE" 2>/dev/null | head -n 1 | cut -d':' -f2)
        echo "$ip -> AS${num} ${holder}${in_list:+ [in list: $in_list]}"
        case " $found " in *" AS$num "*) ;; *) found="$found AS$num" ;; esac
    done
    [ -z "$found" ] && { echo "Lookup failed for $target"; return 1; }
    echo "Result:$found"
}

cli_trace() {
    is_valid_host "$1" || { echo "Invalid domain or IP"; return 1; }
    traceroute -n -m 15 -q 1 -w 2 "$1" 2>&1 &
    tr_pid=$!
    ( sleep 45; kill "$tr_pid" 2>/dev/null ) &
    killer=$!
    wait "$tr_pid"
    kill "$killer" 2>/dev/null
    return 0
}

# ---------- WebUI data export ----------
json_esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr -d '\r\n\t'; }

web_export() {
    [ -d "$(dirname "$WEB_DIR")" ] || return 0
    mkdir -p "$WEB_DIR" || return 1
    cs_export
    lang_sync
    load_schedule
    # failover.js carries the kill switch and the VPN Director switch: it lives in RAM and was written only by the
    # failover round (cron only while a chain exists) - after a reboot without chains the page showed both as "off"
    [ -f "$WEB_DIR/failover.js" ] || fo_export >/dev/null 2>&1
    sets_tmp="/tmp/asnm_sets.$$"
    fail_tmp="/tmp/asnm_fail.$$"
    pend_tmp="/tmp/asnm_pend.$$"
    ipset list -n 2>/dev/null | grep '^ASN_' > "$sets_tmp"
    [ -f "$STATS_FILE" ] || : > "$STATS_FILE"
    cat /tmp/asn_failed.txt > "$fail_tmp" 2>/dev/null || : > "$fail_tmp"

    last_apply=$(cat "$ADDON_DIR/last_apply" 2>/dev/null); case "$last_apply" in ''|*[!0-9]*) last_apply=0 ;; esac
    # The worker also runs from cron, at boot and from the original menu -> its stats file counts as "applied" too
    stats_mtime=0; [ -s "$STATS_FILE" ] && stats_mtime=$(date -r "$STATS_FILE" +%s 2>/dev/null)
    case "$stats_mtime" in ''|*[!0-9]*) stats_mtime=0 ;; esac
    [ "$stats_mtime" -gt "$last_apply" ] && last_apply=$stats_mtime
    if [ -f "$ADDON_DIR/pending" ]; then
        p_mtime=$(date -r "$ADDON_DIR/pending" +%s 2>/dev/null); case "$p_mtime" in ''|*[!0-9]*) p_mtime=0 ;; esac
        [ "$stats_mtime" -gt "$p_mtime" ] && rm -f "$ADDON_DIR/pending"
    fi
    list_mtime=$(date -r "$ASN_FILE" +%s 2>/dev/null); case "$list_mtime" in ''|*[!0-9]*) list_mtime=0 ;; esac
    pending=0
    if [ -s "$ADDON_DIR/pending" ]; then
        pending=1
    elif [ "$last_apply" -gt 0 ] && [ "$list_mtime" -gt "$last_apply" ]; then
        pending=1
    fi
    cat "$ADDON_DIR/pending" > "$pend_tmp" 2>/dev/null || : > "$pend_tmp"
    nm_tmp="/tmp/asnm_names.$$"; nt_tmp="/tmp/asnm_notes.$$"
    cat "$NAMES_FILE" > "$nm_tmp" 2>/dev/null || : > "$nm_tmp"
    cat "$NOTES_FILE" > "$nt_tmp" 2>/dev/null || : > "$nt_tmp"
    cron=0; cru l 2>/dev/null | grep -q "#ASN_Worker#" && cron=1
    worker=0; [ -x "$WORKER_SCRIPT" ] && worker=1

    # own file per run: two exports at the same time (Apply + its background routing check - a ( ) subshell has the same $$)
    out="$WEB_DIR/data.js.tmp.$(cut -c1-8 /proc/sys/kernel/random/uuid 2>/dev/null)$$"
    {
        printf '{"version":"%s","generated":%s,"last_apply":%s,"pending":%s,"cron":%s,"worker":%s,' \
            "$SCRIPT_VERSION" "$(date +%s)" "$last_apply" "$pending" "$cron" "$worker"
        printf '"schedule":{"interval":%s,"time":"%s"},' "$INTERVAL" "$(json_esc "$TIME_VAL")"
        printf '"rules":"%s",' "$(rules_mode)"
        printf '"exclude":[%s],' "$(ex_list | awk '{ printf "%s\"%s\"", (NR > 1 ? "," : ""), $1 }')"
        printf '"devlines":[%s],' "$(dl_json)"
        sm_json

        printf '"entries":['
        awk -F':' '
            FILENAME == ARGV[1] { cnt[$1 ":" $2] = $3; next }
            FILENAME == ARGV[2] { sets[$0] = 1; next }
            FILENAME == ARGV[3] { fail[$1 ":" $2] = 1; next }
            FILENAME == ARGV[4] { pend[$1] = 1; next }
            FILENAME == ARGV[5] { split($0, nn, "\t"); nmv[nn[1]] = nn[2]; next }
            FILENAME == ARGV[6] { split($0, nn, "\t"); ntv[nn[1]] = nn[2]; next }
            {
                sub(/\r$/, "")
                asn = $1; dest = $2; src = $3
                if (asn !~ /^[0-9]+$/ || length(asn) > 10) next
                if (dest !~ /^(WAN|WAN1|WAN2|OVPN[1-5]|WGC[1-5])$/) next
                if (src !~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(,[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)*$/) src = ""      # one device or several (comma list)
                k = asn ":" dest
                c = (k in cnt) ? cnt[k] + 0 : -1
                l = (("ASN_" dest "_" asn) in sets) ? 1 : 0
                f = ((k in fail) && !(k in cnt)) ? 1 : 0
                nw = (asn in pend) ? 1 : 0
                printf "%s{\"asn\":\"%s\",\"dest\":\"%s\",\"src\":\"%s\",\"subnets\":%d,\"loaded\":%d,\"failed\":%d,\"new\":%d,\"name\":\"%s\",\"note\":\"%s\"}", (n++ ? "," : ""), asn, dest, src, c, l, f, nw, nmv[asn], ntv[asn]
            }' "$STATS_FILE" "$sets_tmp" "$fail_tmp" "$pend_tmp" "$nm_tmp" "$nt_tmp" "$ASN_FILE"
        printf '],'
        cu_json "$pend_tmp"
        off_json
        df_json

        printf '"ifaces":['
        first=1
        for d in $VALID_DESTS; do
            dev=$(get_ifname "$d" | tr -cd 'A-Za-z0-9._-')
            exists=0; [ -n "$dev" ] && ip link show "$dev" >/dev/null 2>&1 && exists=1
            up=0; check_iface_up "$d" && up=1
            [ $first -eq 1 ] && first=0 || printf ','
            printf '{"id":"%s","dev":"%s","exists":%s,"up":%s}' "$d" "$dev" "$exists" "$up"
        done
        printf '],'

        printf '"lanip":"%s","lanmask":"%s",' "$(nvram get lan_ipaddr 2>/dev/null)" "$(nvram get lan_netmask 2>/dev/null)"
        printf '"devices":['
        export_devices
        printf '],'

        printf '"removed":{'
        awk -F'\t' 'NF >= 3 && $1 ~ /^C[0-9]+$/ && $2 ~ /^(dom|ip)$/ { gsub(/["\\]/, "", $3); printf "%s\"%s\":[\"%s\",\"%s\"]", (n++ ? "," : ""), $1, $2, $3 }' "$CU_GONE" 2>/dev/null
        printf '},'
        printf '"presets":['
        preset_all | awk -F'|' '{ gsub(/["\\]/, "", $2); printf "%s{\"cat\":\"%s\",\"name\":\"%s\",\"items\":\"%s\",\"wide\":%d,\"own\":%d,\"file\":\"%s\"}", (NR > 1 ? "," : ""), $1, $2, $3, ($4 == "wide"), ($5 == "own"), $6 }'
        printf ']'
        dnsf_json
        mail_json
        printf ',"pfiles":["/jffs/addons/asnmanager/presets.txt"'
        for pf_d in /tmp/mnt/*/ASNmanager; do [ -d "$pf_d" ] && printf ',"%s"' "$pf_d/presets.txt" | tr -d '\\'; done
        printf ']}\n'
    } > "$out" && chmod 644 "$out" && mv -f "$out" "$WEB_DIR/data.js"; rm -f "$out"
    rm -f "$sets_tmp" "$fail_tmp" "$pend_tmp" "$nm_tmp" "$nt_tmp"
    dns_export >/dev/null 2>&1
    ts_export >/dev/null 2>&1
}

pubip_export() {
    mkdir -p "$WEB_DIR" || return 1
    tmpd="/tmp/asnm_pubip.$$"; mkdir -p "$tmpd"
    for d in $VALID_DESTS; do
        check_iface_up "$d" || continue
        dev=$(get_ifname "$d")
        [ -z "$dev" ] && continue
        (
            ip=$(curl -s -k --interface "$dev" --connect-timeout 4 -m 6 https://api.ipify.org 2>/dev/null)
            is_valid_ip "$ip" || exit 0
            geo=$(curl -s -k --connect-timeout 4 -m 6 "http://ip-api.com/json/$ip?fields=country,countryCode" 2>/dev/null)
            cc=$(echo "$geo" | grep -oE '"countryCode":"[A-Z]{2}"' | cut -d'"' -f4)
            cn=$(echo "$geo" | grep -oE '"country":"[^"]*"' | cut -d'"' -f4 | tr -cd 'A-Za-z .()-' | cut -c1-40)
            # Round flags (circle-flags, MIT) cached on JFFS and delivered inline in pubip.js;
            # the old rectangular PNG from flagcdn.com is only used as a fallback
            flag=0; svg=""
            if [ -n "$cc" ]; then
                lc=$(echo "$cc" | tr 'A-Z' 'a-z')
                fs="$ADDON_DIR/flags/$lc.svg"; fl="$ADDON_DIR/flags/$lc.png"
                mkdir -p "$ADDON_DIR/flags"
                if [ ! -s "$fs" ]; then
                    for u in "https://raw.githubusercontent.com/HatScripts/circle-flags/gh-pages/flags/$lc.svg" \
                             "https://cdn.jsdelivr.net/gh/HatScripts/circle-flags@gh-pages/flags/$lc.svg"; do
                        if curl -fsSk --connect-timeout 5 -m 10 "$u" -o "$fs.tmp" 2>/dev/null && \
                           head -c 5 "$fs.tmp" | grep -q '<svg' && ! grep -qi '<script\|javascript:' "$fs.tmp" && \
                           [ "$(wc -c < "$fs.tmp")" -le 8192 ]; then
                            mv -f "$fs.tmp" "$fs"; break
                        fi
                    done
                    rm -f "$fs.tmp"
                fi
                if [ -s "$fs" ]; then
                    svg=$(tr -d '\r\n\t' < "$fs" | sed 's/\\/\\\\/g; s/"/\\"/g')
                    flag=2
                else
                    if [ ! -s "$fl" ]; then
                        curl -fsSk --connect-timeout 5 -m 10 "https://flagcdn.com/w40/$lc.png" -o "$fl.tmp" 2>/dev/null && \
                            [ -s "$fl.tmp" ] && mv -f "$fl.tmp" "$fl"
                        rm -f "$fl.tmp"
                    fi
                    [ -s "$fl" ] && flag=1
                fi
            fi
            printf '"%s":{"ip":"%s","cc":"%s","country":"%s","flag":%s,"svg":"%s"}' "$d" "$ip" "$cc" "$cn" "$flag" "$svg" > "$tmpd/$d"
        ) &
    done
    wait
    if [ -d "$ADDON_DIR/flags" ]; then
        mkdir -p "$WEB_DIR/flags" && cp -f "$ADDON_DIR/flags/"*.png "$WEB_DIR/flags/" 2>/dev/null
    fi
    {
        printf '{"ts":%s,"ips":{' "$(date +%s)"
        first=1
        for f in "$tmpd"/*; do
            [ -s "$f" ] || continue
            [ $first -eq 1 ] && first=0 || printf ','
            cat "$f"
        done
        printf '}}\n'
    } > "$WEB_DIR/pubip.js.tmp" && mv "$WEB_DIR/pubip.js.tmp" "$WEB_DIR/pubip.js"
    rm -rf "$tmpd"
}

# Devices for the source picker:
#  LAN  - DHCP clients (custom names from the ASUS client list win over DHCP hostnames)
#  WG   - WireGuard server peers (nvram wgs1_cN_*, plus live peers from "wg show")
#  OVPN - connected OpenVPN server clients (status files)
export_devices() {
    {
        nvram get custom_clientlist 2>/dev/null | tr '<' '\n' | awk -F'>' 'NF >= 2 && $2 != "" { print "C|" toupper($2) "||" $1 }'
        nvram get dhcp_hostnames 2>/dev/null | tr '<' '\n' | awk -F'>' 'NF >= 2 && $1 != "" { print "H|" toupper($1) "||" $2 }'
        nvram get dhcp_staticlist 2>/dev/null | tr '<' '\n' | awk -F'>' 'NF >= 2 && $1 != "" { n = $NF; if (n ~ /^[0-9.]*$/) n = ""; print "S|" toupper($1) "|" $2 "|" n }'
        [ -f /var/lib/misc/dnsmasq.leases ] && awk '{ n = $4; if (n == "*") n = ""; print "L|" toupper($2) "|" $3 "|" n }' /var/lib/misc/dnsmasq.leases

        for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do
            addr=$(nvram get "wgs1_c${i}_addr" 2>/dev/null)
            [ -z "$addr" ] && continue
            wip=$(echo "$addr" | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | head -n 1)
            [ -n "$wip" ] && echo "W|WGS1C${i}|${wip}|$(nvram get "wgs1_c${i}_name" 2>/dev/null)"
        done
        if command -v wg >/dev/null 2>&1; then
            for wif in $(wg show interfaces 2>/dev/null); do
                case "$wif" in wgs*) ;; *) continue ;; esac
                wg show "$wif" allowed-ips 2>/dev/null | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}/32' | sed 's#/32##' | \
                    while read -r wip; do echo "W|${wif}|${wip}|"; done
            done
        fi

        for st in /etc/openvpn/server*/status; do
            [ -f "$st" ] || continue
            awk -F'[,\t]' '$1 == "CLIENT_LIST" && $4 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ { print "O|OVPN|" $4 "|" $2 }' "$st"
        done
    } | awk -F'|' '
        function add(key, ip, nm, kd) {
            if (ip in seen) { if (nm != "" && !(seen[ip] in lname)) lname[seen[ip]] = nm; return }
            seen[ip] = key; order[++cnt] = key; mip[key] = ip; kind[key] = kd
            if (nm != "") lname[key] = nm
        }
        {
            t = $1; id = $2; ip = $3; nm = $4
            gsub(/[^A-Za-z0-9 ._()+-]/, "", nm)
            if (t == "C" || t == "H" || t == "S" || t == "L") { id = toupper(id); gsub(/[^0-9A-F:]/, "", id) }
            if (id == "") next
            if (t == "C") { if (nm != "") cname[id] = nm; next }
            if (t == "H") { if (nm != "") hname[id] = nm; next }
            if (ip !~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) next
            if (t == "W") { add("W" ip, ip, nm, "wg"); next }
            if (t == "O") { add("O" ip, ip, nm, "ovpn"); next }
            if (id in mac) { if (nm != "" && !(id in lname)) lname[id] = nm; next }
            if (ip in seen) next
            mac[id] = id; add(id, ip, nm, "lan")
        }
        END {
            for (i = 1; i <= cnt; i++) {
                k = order[i]
                n = (k in cname) ? cname[k] : ((k in hname) ? hname[k] : ((k in lname) ? lname[k] : ""))
                printf "%s{\"ip\":\"%s\",\"mac\":\"%s\",\"name\":\"%s\",\"kind\":\"%s\"}", (i > 1 ? "," : ""), mip[k], mac[k], n, kind[k]
            }
        }'
}

job_status() { # id action state msg [done total]
    mkdir -p "$WEB_DIR" 2>/dev/null
    pd="${5:-0}"; ptot="${6:-0}"
    case "$pd$ptot" in *[!0-9]*) pd=0; ptot=0 ;; esac
    printf '{"id":"%s","action":"%s","state":"%s","msg":"%s","done":%s,"total":%s,"ts":%s,"busy":"%s","busyid":"%s"}\n' \
        "$1" "$2" "$3" "$(json_esc "$4")" "$pd" "$ptot" "$(date +%s)" "$(echo "$5" | tr -cd 'a-z')" "$(echo "$6" | tr -cd '0-9')" > "$WEB_DIR/job.js.tmp" && mv "$WEB_DIR/job.js.tmp" "$WEB_DIR/job.js"
}

# A job still runs only if its process is alive, really is ASN Manager (a process id can be reused after a job
# was killed) and the job is younger than 60 minutes. Lock content: "<pid> <action> <start> <job id>".
job_alive() {
    [ -n "$1" ] && kill -0 "$1" 2>/dev/null || return 1
    tr '\0' ' ' < "/proc/$1/cmdline" 2>/dev/null | grep -q "ASNmanager" || return 1
    case "$2" in ''|*[!0-9]*) return 0 ;; esac
    [ $(( $(date +%s) - $2 )) -lt 3600 ]
}

job_lock() {
    LOCK_ACT=""; LOCK_SINCE=""; LOCK_ID=""
    if ! mkdir "$LOCK_DIR" 2>/dev/null; then
        lk_pid=""; [ -f "$LOCK_DIR/pid" ] && read -r lk_pid LOCK_ACT LOCK_SINCE LOCK_ID < "$LOCK_DIR/pid"
        job_alive "$lk_pid" "$LOCK_SINCE" && return 1
        rm -rf "$LOCK_DIR"                                   # left over from a job that no longer runs
        mkdir "$LOCK_DIR" 2>/dev/null || return 1
    fi
    echo "$$ ${JOB_NEXT_ACT:-cli} $(date +%s) ${JOB_NEXT_ID:-0}" > "$LOCK_DIR/pid"
    return 0
}

# job [clear] - show the running WebUI job / remove its lock by hand
cli_job() {
    if [ "$1" = "clear" ]; then rm -rf "$LOCK_DIR"; echo "Job lock removed."; return 0; fi
    [ -d "$LOCK_DIR" ] || { echo "No ASN Manager job is running."; return 0; }
    lk_pid=""; lk_act=""; lk_t=""; [ -f "$LOCK_DIR/pid" ] && read -r lk_pid lk_act lk_t lk_id < "$LOCK_DIR/pid"
    lk_when=""; case "$lk_t" in ''|*[!0-9]*) ;; *) lk_when=" since $(date -d "@$lk_t" '+%H:%M:%S' 2>/dev/null)" ;; esac
    if job_alive "$lk_pid" "$lk_t"; then echo "Running: ${lk_act:-unknown job} (process $lk_pid${lk_when})."
    else echo "Left-over lock from ${lk_act:-an old job} (process $lk_pid${lk_when}) - the next job clears it automatically."; fi
}

# Payload from the WebUI: "<jobid>|<action>|<arg1>|<arg2>|<arg3>"
web_job() {
    set -f
    old_ifs=$IFS; IFS='|'
    set -- $1
    IFS=$old_ifs
    set +f
    id="$1"; act="$2"; a1="$3"; a2="$4"; a3="$5"; a4="$6"; a5="$7"; a6="$8"; a7="$9"
    # "<id>q": a job of a queue with more jobs after it - the page data is written after the last one only
    case "$id" in ''|q*|*[!0-9q]*) return 1 ;; esac
    case "$act" in ''|*[!a-z]*) return 1 ;; esac

    JOB_NEXT_ACT="$act"; JOB_NEXT_ID="$id"
    if ! job_lock; then
        lk_when=""; case "$LOCK_SINCE" in ''|*[!0-9]*) ;; *) lk_when=" (since $(date -d "@$LOCK_SINCE" '+%H:%M:%S' 2>/dev/null))" ;; esac
        job_status "$id" "$act" "error" "Another ASN Manager job is still running: ${LOCK_ACT:-unknown}${lk_when}." "$LOCK_ACT" "$LOCK_ID"
        return 1
    fi
    trap 'rm -rf "$LOCK_DIR"' EXIT
    JOB_ID="$id"; JOB_ACT="$act"
    job_status "$id" "$act" "running" ""
    OUT="$WEB_DIR/output.htm"
    : > "$OUT"

    case "$act" in
        add)
            a3=$(echo "$a3" | tr ',' ' ')
            set -f
            if [ -n "$a2" ]; then cli_add "$a1" $a3 --src "$a2" --note "$(url_dec "$a4")"; else cli_add "$a1" $a3 --note "$(url_dec "$a4")"; fi > "$OUT" 2>&1
            rc_add=$?; set +f; [ $rc_add -eq 0 ] ;;
        preset)
            if [ -n "$a3" ]; then cli_preset "$a1" "$a2" --src "$a3"; else cli_preset "$a1" "$a2"; fi > "$OUT" 2>&1 ;;
        remove)   cli_remove "$a1" > "$OUT" 2>&1 ;;
        off)      cli_off "$a1" > "$OUT" 2>&1 ;;
        on)       cli_on "$a1" > "$OUT" 2>&1 ;;
        offimport) cli_offimport "$a1" "$a2" > "$OUT" 2>&1 ;;
        clear)    cli_clear > "$OUT" 2>&1 ;;
        apply)    cli_apply smart > "$OUT" 2>&1 ;;
        reload)   cli_apply force > "$OUT" 2>&1 ;;
        retry)    cli_apply cache > "$OUT" 2>&1 ;;
        edit)     cli_edit "$a1" "$a2" "$a3" > "$OUT" 2>&1 ;;
        note)     cli_note "$a1" "$(url_dec "$a2")" > "$OUT" 2>&1 ;;
        nimport)  cli_nimport "$a1" "$a2" > "$OUT" 2>&1 ;;
        pimport)  cli_pimport "$a1" "$a2" > "$OUT" 2>&1 ;;
        pedit)    cli_pedit "$a1" "$a2" "$a3" "$a4" "$a5" "$a6" "$a7" > "$OUT" 2>&1 ;;
        import)   cli_import "$a1" "$a2" > "$OUT" 2>&1 ;;
        cimport)  cli_cimport "$a1" "$a2" > "$OUT" 2>&1 ;;
        schedule) cli_schedule "$a1" "$a2" > "$OUT" 2>&1 ;;
        status)   ipset_status_report > "$OUT" 2>&1 ;;
        ifaces)   iface_ips_report > "$OUT" 2>&1 ;;
        lookup)   cli_lookup "$a1" > "$OUT" 2>&1 ;;
        test)     if is_valid_host "$a1"; then route_test "$a1"; else echo "Invalid domain or IP"; false; fi > "$OUT" 2>&1 ;;
        trace)    cli_trace "$a1" > "$OUT" 2>&1 ;;
        refresh)  echo "Data refreshed." > "$OUT" ;;
        update)   cli_update > "$OUT" 2>&1 ;;
        statssave) ts_save_mode "$a1" > "$OUT" 2>&1 ;;
        sghide)   sg_hide "$a1" "$a2" > "$OUT" 2>&1 ;;
        explain)  cli_explain "$a1" "$a2" > "$OUT" 2>&1 ;;
        device)   cli_device "$a1" > "$OUT" 2>&1 ;;
        devices)  cli_devices > "$OUT" 2>&1 ;;
        dnschain) cli_dnschain > "$OUT" 2>&1 ;;
        diagpack) cli_diagpack "$a1" > "$OUT" 2>&1 ;;
        speedtest) st_run "$a1" > "$OUT" 2>&1 ;;
        setting)  rs_setting "$a1" "$a2" > "$OUT" 2>&1 ;;
        rsset)    rs_settings_batch "$a1" > "$OUT" 2>&1 ;;
        dnsfsrv)  dnsf_server_set "$a1" $(echo "$a2" | tr ',' ' ') > "$OUT" 2>&1 ;;
        mailtest) mail_test > "$OUT" 2>&1 ;;
        smoff)    cli_safemode off > "$OUT" 2>&1 ;;
        aghlogin) rm -f "$AGH_AUTH.refused"; agh_login "$a1" > "$OUT" 2>&1 ;;
        aghext)   aghext_set "$a1" "$a2" > "$OUT" 2>&1 ;;
        failover) fbs=""; [ -n "$a2" ] && fbs="$a2"; [ -n "$a3" ] && fbs="${fbs:+$fbs,}$a3"
                  fo_set "$a1" "$fbs" > "$OUT" 2>&1 ;;
        *)        echo "Unknown action '$act'" > "$OUT"; false ;;
    esac
    rc=$?
    case "$act" in setting|rsset|dnsfsrv|failover) sm_watch_start "$act" ;; esac
    esc=$(printf '\033')
    sed -i "s/${esc}\[[0-9;]*m//g" "$OUT"
    # after an update this process is still the OLD script (old version number in its data): the new script writes the data
    if [ "$act" = "update" ] && grep -q '^Updated to' "$OUT"; then "$SCRIPT_PATH" webui export >/dev/null 2>&1
    else case "$id" in *q) ;; *) web_export ;; esac; fi
    msg=$(grep . "$OUT" | tail -n 1)
    [ $rc -eq 0 ] && job_status "$id" "$act" "done" "$msg" || job_status "$id" "$act" "error" "${msg:-Failed}"
    rm -rf "$LOCK_DIR"; trap - EXIT
}

# =====================================================================
#  Traffic statistics (per ASN / per client)
#
#  Counting happens in own iptables chains (ASC_*) in mangle/FORWARD; the routing
#  rules of ASN Manager are never touched.
#    FORWARD -o <dev> -j ASC_U_<TARGET>          upload   (LAN -> internet)
#    FORWARD -i <dev> -j ASC_D_<TARGET>          download (internet -> LAN)
#    ASC_U_<TARGET>:        one rule per ASN (-m set --match-set ASN_<TARGET>_<ASN> -g ASC_U_<TARGET>_<ASN>),
#                           last rule = everything else (-g ASC_U_<TARGET>_O)
#    ASC_U_<TARGET>_<ASN|O>: one counting rule per client (-s <ip>/32)
#  "-g" returns to FORWARD, so every packet is counted exactly once.
#
#  Persistence: the totals are saved on the USB device, in the ASNmanager folder next to the .conf backups
#  (written at most hourly and only if something changed, plus on disable / shutdown). Nothing is written to
#  /jffs. The working copy lives in /tmp/asnmanager-stats/. "Counting is on" = the hook line in services-start.
# =====================================================================
TS_RT="/tmp/${WEBUI_NS}-stats"
TS_LEGACY="$ADDON_DIR/stats"        # v2.1.0 kept the numbers here (flash): migrated to the USB device once
TS_FILE="asn_manager_traffic_stats.txt"
TS_LIGHT="$ADDON_DIR/stats.light"      # exists = count per interface and device only (no rule per ASN: much cheaper)
TS_NOSAVE="$ADDON_DIR/stats.nosave"   # exists = saving to the USB device is turned off (numbers in RAM only)
TS_MOUNTS=${TS_MOUNTS:-/proc/mounts}
TS_HOOK="ASNmanager-Stats"
TS_SERVICES_STOP="/jffs/scripts/services-stop"
TS_INTERVAL=${TS_INTERVAL:-10}
TS_SAVE_EVERY=${TS_SAVE_EVERY:-3600}
TS_MAX=96
TS_TAB=$(printf '\t')

ts_state() { [ -f "$TS_RT/enabled" ] && echo enabled || echo disabled; }
ts_set_state() { mkdir -p "$TS_RT"; if [ "$1" = "enabled" ]; then : > "$TS_RT/enabled"; else rm -f "$TS_RT/enabled"; fi; }
ts_nd() { [ "$1" = "WAN" ] && echo "WAN1" || echo "$1"; }

# lines of file $2 that are not in file $1 (exact match). BusyBox "grep -vxF -f <empty file>" prints nothing,
# GNU grep prints everything - so grep -f is not used for this.
ts_not_in() { awk 'FILENAME == ARGV[1] { s[$0] = 1; next } !($0 in s)' "$1" "$2"; }

# Is this path below a really mounted USB partition? (the leftover mount-point directory of an unplugged stick
# lives in RAM and must never receive the file)
ts_mounted() {
    mp=$(echo "$1" | sed 's#^/mnt/#/tmp/mnt/#' | cut -d/ -f1-4)
    mpe=$(echo "$mp" | sed 's/ /\\040/g')
    [ -n "$mp" ] && grep -qF " $mpe " "$TS_MOUNTS" 2>/dev/null
}

# Folder for the numbers: the ASNmanager folder of the USB device, next to the .conf backups. Empty result = no USB storage.
# Order: where the numbers already are, where the backups are, first mounted USB partition (same default as the backup menu).
ts_store_dir() {
    if [ -f "$TS_RT/usbdir" ]; then
        d=$(cat "$TS_RT/usbdir")
        ts_mounted "$d" && { echo "$d"; return 0; }
        rm -f "$TS_RT/usbdir"
    fi
    d=$(find /tmp/mnt /mnt -maxdepth 4 -name "$TS_FILE" 2>/dev/null | head -n 1)
    [ -z "$d" ] && d=$(find /tmp/mnt /mnt -maxdepth 4 -name 'asn_manager_backup_*.conf' 2>/dev/null | head -n 1)
    if [ -n "$d" ]; then d=$(dirname "$d")
    else
        d=$(ls -d /tmp/mnt/* 2>/dev/null | grep -v '\*' | head -n 1)
        [ -n "$d" ] && d="$d/ASNmanager"
    fi
    [ -n "$d" ] || return 1
    d=$(echo "$d" | sed 's#^/mnt/#/tmp/mnt/#')
    ts_mounted "$d" || return 1
    mkdir -p "$TS_RT" 2>/dev/null; echo "$d" > "$TS_RT/usbdir"
    echo "$d"
}

# Merges the saved numbers into the working copy - once per boot, as soon as the USB device is there.
# Saving is only allowed after this, so numbers on the USB device are never overwritten by an unmerged copy.
ts_saving() { [ ! -f "$TS_NOSAVE" ]; }
ts_mode() { [ -f "$TS_LIGHT" ] && echo iface || echo asn; }

ts_try_load() {
    [ -f "$TS_RT/loaded" ] && return 0
    if ! ts_saving; then mkdir -p "$TS_RT"; : > "$TS_RT/loaded"; return 0; fi     # saving off: nothing is read from the USB device
    dir=$(ts_store_dir) || return 1
    f="$dir/$TS_FILE"
    if [ -f "$TS_RT/reset_pending" ]; then            # a reset happened while the USB device was missing
        rm -f "$f" "$TS_RT/reset_pending"
    elif [ -s "$f" ]; then
        awk -F'\t' 'NF == 3' "$f" > "$TS_RT/saved.tmp"
        [ -s "$TS_RT/saved.tmp" ] && { ts_sum "$TS_RT/base.txt" "$TS_RT/saved.tmp" > "$TS_RT/base.new" && mv -f "$TS_RT/base.new" "$TS_RT/base.txt"; }
        rm -f "$TS_RT/saved.tmp"
        sv=$(sed -n 's/^# since=//p' "$f" | head -n 1)
        case "$sv" in ''|*[!0-9]*) ;; *)
            cur=$(cat "$TS_RT/since" 2>/dev/null)
            { [ -z "$cur" ] || [ "$sv" -lt "$cur" ]; } && echo "$sv" > "$TS_RT/since" ;;
        esac
    fi
    : > "$TS_RT/loaded"
}

ts_ensure_rt() {
    mkdir -p "$TS_RT" 2>/dev/null
    ts_try_load >/dev/null 2>&1
    return 0
}

ts_lock() {
    mkdir -p "$TS_RT" 2>/dev/null
    tl_i=0
    while ! mkdir "$TS_RT/lock" 2>/dev/null; do
        tl_o=$(cat "$TS_RT/lock/pid" 2>/dev/null)
        if [ -n "$tl_o" ]; then
            ts_pid_alive "$tl_o" || { rm -rf "$TS_RT/lock"; continue; }              # the owner is gone (killed)
        elif [ $tl_i -ge 3 ]; then rm -rf "$TS_RT/lock"; continue; fi               # never got an owner: left over
        tl_i=$((tl_i + 1)); [ $tl_i -ge 40 ] && { rm -rf "$TS_RT/lock"; mkdir "$TS_RT/lock" 2>/dev/null; break; }
        sleep 1
    done
    echo $$ > "$TS_RT/lock/pid" 2>/dev/null
}
ts_unlock() { rm -rf "$TS_RT/lock"; }

# a process that really runs (a finished one waiting to be collected - "zombie" - does not count)
ts_pid_alive() { [ -n "$1" ] && kill -0 "$1" 2>/dev/null && ! grep -q ') Z' "/proc/$1/stat" 2>/dev/null; }

ts_worker_running() {
    ps w 2>/dev/null | grep -q '[s]h /jffs/scripts/asn-bypass-worker.sh' && return 0
    rm -f /tmp/asn_progress.txt          # no worker is running: a progress file is left over from a killed one
    return 1
}

ts_egress_devs() { for d in $VALID_DESTS; do get_ifname "$d"; done | tr '\n' ' '; }

# Client IPs that get their own counter rule (private addresses only, deduplicated). Sources:
#   1. devices of the WebUI export (LAN, WireGuard / OpenVPN server peers)
#   2. live neighbour table (ARP) of all interfaces except WAN / VPN clients -> devices that just connected
#   3. DHCP leases
ts_client_ips() {
    excl=" $(ts_egress_devs) lo "
    {
        [ -f "$WEB_DIR/data.js" ] && sed -n 's/.*"devices":\[\([^]]*\)\].*/\1/p' "$WEB_DIR/data.js" | grep -oE '"ip":"[0-9]{1,3}(\.[0-9]{1,3}){3}"' | cut -d'"' -f4
        ip -4 neigh show 2>/dev/null | awk -v excl="$excl" '$2 == "dev" && index(excl, " " $3 " ") == 0 && $1 ~ /^[0-9.]+$/ && $0 !~ /FAILED|INCOMPLETE/ { print $1 }'
        [ -f /var/lib/misc/dnsmasq.leases ] && awk '{ print $3 }' /var/lib/misc/dnsmasq.leases
    } 2>/dev/null | awk '/^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)/ && !s[$0]++' | head -n "$TS_MAX"
}

# Which network a client IP belongs to (longest matching connected route, WAN / VPN clients excluded).
# Output: "ip<TAB>code"  code = lan | g24 | g5 | g6 | wgs | ovs | dev:<interface>
ts_net_codes() {
    ts_client_ips > "$TS_RT/nets.ips"
    ip route show 2>/dev/null > "$TS_RT/nets.routes"
    awk -v excl=" $(ts_egress_devs) lo " -v b0="$(nvram get wl0_nband 2>/dev/null)" -v b1="$(nvram get wl1_nband 2>/dev/null)" -v b2="$(nvram get wl2_nband 2>/dev/null)" '
        function ip2n(s,   a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
        function code(dev,   u, nb) {
            if (dev == "br0") return "lan"
            if (dev ~ /^wgs[0-9]+$/) return "wgs"
            if (dev ~ /^tun2[0-9]+$/) return "ovs"
            if (dev ~ /^wl[0-9]+\.[0-9]+$/) {
                u = dev; sub(/^wl/, "", u); sub(/\..*/, "", u)
                nb = (u == 0) ? b0 : ((u == 1) ? b1 : b2)
                if (nb == "") nb = (u == 0) ? "2" : "1"
                return (nb == "2") ? "g24" : ((nb == "4") ? "g6" : "g5")
            }
            gsub(/[^A-Za-z0-9._-]/, "", dev); return "dev:" dev
        }
        FILENAME == ARGV[1] {
            if ($1 !~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(\/[0-9]+)?$/ || $0 ~ / via /) next
            dev = ""; for (i = 2; i < NF; i++) if ($i == "dev") dev = $(i + 1)
            if (dev == "" || index(excl, " " dev " ") > 0) next
            len = 32; base = $1; if (index($1, "/") > 0) { split($1, p, "/"); base = p[1]; len = p[2] + 0 }
            if (len < 8) next
            q = 1; for (j = 0; j < 32 - len; j++) q *= 2     # 2^(32-len) without "^": BusyBox awk may be built without math support
            n++; rb[n] = ip2n(base); rl[n] = len; rq[n] = q; rd[n] = dev
            next
        }
        {
            v = ip2n($1); best = -1; bl = -1
            for (i = 1; i <= n; i++) if (int(v / rq[i]) == int(rb[i] / rq[i]) && rl[i] > bl) { bl = rl[i]; best = i }
            if (best > 0) printf "%s\t%s\n", $1, code(rd[best])
        }' "$TS_RT/nets.routes" "$TS_RT/nets.ips"
    rm -f "$TS_RT/nets.ips" "$TS_RT/nets.routes"
}

# live counters of our chains -> "dir|TARGET|X|ip<TAB>packets<TAB>bytes"  (X = ASN or O = not assigned; ip empty = row total)
ts_live() {
    iptables-save -t mangle -c 2>/dev/null | awk '
        $2 == "-A" && $3 ~ /^ASC_[UD]_/ {
            cnt = $1; gsub(/[][]/, "", cnt); split(cnt, c, ":")
            n = split($3, p, "_"); tgt = ""; ip = ""
            for (i = 4; i <= NF; i++) { if ($i == "-g" || $i == "-j") tgt = $(i + 1); if ($i == "-s" || $i == "-d") ip = $(i + 1) }
            sub(/\/32$/, "", ip)
            if (n == 3 && tgt ~ /^ASC_[UD]_/) { m = split(tgt, q, "_"); if (m == 4) printf "%s|%s|%s|\t%s\t%s\n", p[2], p[3], q[4], c[1], c[2] }
            else if (n == 4 && ip != "") printf "%s|%s|%s|%s\t%s\t%s\n", p[2], p[3], p[4], ip, c[1], c[2]
        }' | awk -F'\t' '{ if (!($1 in pk)) o[++n] = $1; pk[$1] += $2; by[$1] += $3 } END { for (i = 1; i <= n; i++) if (pk[o[i]] < 1e15 && by[o[i]] < 1e15) printf "%s\t%.0f\t%.0f\n", o[i], pk[o[i]], by[o[i]] }'
}

# sums counter lines by key; zero lines of clients are dropped, rows ("...|") stay so every ASN is listed
ts_sum() { cat "$@" 2>/dev/null | awk -F'\t' 'NF == 3 && $2 < 1e15 && $3 < 1e15 { p[$1] += $2; b[$1] += $3 } END { for (k in p) if (p[k] > 0 || b[k] > 0 || k ~ /\|$/) printf "%s\t%.0f\t%.0f\n", k, p[k], b[k] }'; }

ts_bank() { # add counter lines from stdin to the working base file (zero lines are not stored)
    awk -F'\t' 'NF == 3 && ($2 > 0 || $3 > 0) && $2 < 1e15 && $3 < 1e15' > "$TS_RT/bank.tmp"
    [ -s "$TS_RT/bank.tmp" ] || { rm -f "$TS_RT/bank.tmp"; return 0; }
    ts_sum "$TS_RT/base.txt" "$TS_RT/bank.tmp" > "$TS_RT/base.new" && mv -f "$TS_RT/base.new" "$TS_RT/base.txt"
    rm -f "$TS_RT/bank.tmp"
}

# rules of one row: TARGET KEY SET SOURCES  (KEY = ASN number or custom entry id C<n>; uses $clients)
ts_plan_row() {
    tpr_srcs=""
    for x in $(echo "$4" | tr ',' ' '); do echo "$x" | grep -qE '^[0-9]{1,3}(\.[0-9]{1,3}){3}$' && tpr_srcs="$tpr_srcs $x"; done
    echo "ASC_U_${1}_${2}" >> "$TS_RT/plan.chains"; echo "ASC_D_${1}_${2}" >> "$TS_RT/plan.chains"
    if [ -n "$tpr_srcs" ]; then
        for x in $tpr_srcs; do
            printf 'U|%s|%s|\t-A ASC_U_%s -s %s/32 -m set --match-set %s dst -g ASC_U_%s_%s\n' "$1" "$2" "$1" "$x" "$3" "$1" "$2"
            printf 'D|%s|%s|\t-A ASC_D_%s -d %s/32 -m set --match-set %s src -g ASC_D_%s_%s\n' "$1" "$2" "$1" "$x" "$3" "$1" "$2"
            printf 'U|%s|%s|%s\t-A ASC_U_%s_%s -s %s/32\n' "$1" "$2" "$x" "$1" "$2" "$x"
            printf 'D|%s|%s|%s\t-A ASC_D_%s_%s -d %s/32\n' "$1" "$2" "$x" "$1" "$2" "$x"
        done
    else
        printf 'U|%s|%s|\t-A ASC_U_%s -m set --match-set %s dst -g ASC_U_%s_%s\n' "$1" "$2" "$1" "$3" "$1" "$2"
        printf 'D|%s|%s|\t-A ASC_D_%s -m set --match-set %s src -g ASC_D_%s_%s\n' "$1" "$2" "$1" "$3" "$1" "$2"
        for ip in $clients; do
            printf 'U|%s|%s|%s\t-A ASC_U_%s_%s -s %s/32\n' "$1" "$2" "$ip" "$1" "$2" "$ip"
            printf 'D|%s|%s|%s\t-A ASC_D_%s_%s -d %s/32\n' "$1" "$2" "$ip" "$1" "$2" "$ip"
        done
    fi
}

# ---------- build the wanted rule set (plan.rules / plan.chains / plan.jumps) ----------
ts_build_plan() {
    sets=$(ipset list -n 2>/dev/null | grep -E '^ASNC?_')
    clients=$(ts_client_ips)
    tmode=$(ts_mode); okey=O; [ "$tmode" = "iface" ] && okey=ALL
    : > "$TS_RT/plan.rules"; : > "$TS_RT/plan.chains"; : > "$TS_RT/plan.jumps"

    used=$( { [ -f "$ASN_FILE" ] && awk -F':' '$1 ~ /^[0-9]+$/ { d = ($2 == "WAN") ? "WAN1" : $2; print d }' "$ASN_FILE"
              [ -f "$CUSTOM_FILE" ] && awk -F':' '$1 ~ /^C[0-9]+$/ { d = ($2 == "WAN") ? "WAN1" : $2; print d }' "$CUSTOM_FILE"; } | sort -u )
    for d in $VALID_DESTS; do
        dev=$(get_ifname "$d")
        [ -z "$dev" ] && continue
        echo " $used " | tr '\n' ' ' | grep -q " $d " || {
            case "$d" in WAN1) ;; *) [ -d "/sys/class/net/$dev" ] || continue ;; esac
        }
        echo "-A FORWARD -o $dev -j ASC_U_$d" >> "$TS_RT/plan.jumps"
        echo "-A FORWARD -i $dev -j ASC_D_$d" >> "$TS_RT/plan.jumps"
        echo "ASC_U_$d" >> "$TS_RT/plan.chains"; echo "ASC_D_$d" >> "$TS_RT/plan.chains"

        # custom entries first (their marking rules come first as well), then the ASN rules in list order
        # (first match wins) - not in the light mode
        if [ -s "$CUSTOM_FILE" ] && [ "$tmode" = "asn" ]; then
            while IFS=':' read -r cid cdest csrc ckind cval; do
                case "$cid" in C[0-9]*) ;; *) continue ;; esac
                [ "$(ts_nd "$cdest")" = "$d" ] || continue
                echo "$sets" | grep -qx "ASNC_$cid" || continue
                ts_plan_row "$d" "$cid" "ASNC_$cid" "$csrc"
            done < "$CUSTOM_FILE" >> "$TS_RT/plan.rules"
        fi
        if [ -f "$ASN_FILE" ] && [ "$tmode" = "asn" ]; then
            while IFS=':' read -r asn rdest src; do
                case "$asn" in ''|*[!0-9]*) continue ;; esac
                [ "$(ts_nd "$rdest")" = "$d" ] || continue
                set_name="ASN_${rdest}_${asn}"
                echo "$sets" | grep -qx "$set_name" || continue
                ts_plan_row "$d" "$asn" "$set_name" "$src"
            done < "$ASN_FILE" >> "$TS_RT/plan.rules"
        fi

        # everything else on this interface = "not assigned to an ASN"
        echo "ASC_U_${d}_${okey}" >> "$TS_RT/plan.chains"; echo "ASC_D_${d}_${okey}" >> "$TS_RT/plan.chains"
        {
            printf 'U|%s|%s|\t-A ASC_U_%s -g ASC_U_%s_%s\n' "$d" "$okey" "$d" "$d" "$okey"
            printf 'D|%s|%s|\t-A ASC_D_%s -g ASC_D_%s_%s\n' "$d" "$okey" "$d" "$d" "$okey"
            for ip in $clients; do
                printf 'U|%s|%s|%s\t-A ASC_U_%s_%s -s %s/32\n' "$d" "$okey" "$ip" "$d" "$okey" "$ip"
                printf 'D|%s|%s|%s\t-A ASC_D_%s_%s -d %s/32\n' "$d" "$okey" "$ip" "$d" "$okey" "$ip"
            done
        } >> "$TS_RT/plan.rules"
    done
}

# ---------- apply the plan, keep all counters ----------
ts_sync() {
    ts_worker_running && return 1
    ts_ensure_rt
    ts_build_plan
    ts_live > "$TS_RT/live.txt"

    # 1) chains vanished or were reset from outside (e.g. firewall restart): keep the last seen values
    if [ -s "$TS_RT/last_live.txt" ]; then
        awk -F'\t' 'FILENAME == ARGV[1] { lp[$1] = $2; lb[$1] = $3; next } { if (($1 in lp) && $3 >= lb[$1]) delete lb[$1] }
                    END { for (k in lb) printf "%s\t%s\t%s\n", k, lp[k], lb[k] }' "$TS_RT/last_live.txt" "$TS_RT/live.txt" | ts_bank
    fi
    # 2) rules that are no longer wanted (ASN removed, client gone): bank their counters
    awk -F'\t' 'FILENAME == ARGV[1] { want[$1] = 1; next } !($1 in want)' "$TS_RT/plan.rules" "$TS_RT/live.txt" | ts_bank

    # 3) write our chains in one atomic step, existing counters carried over
    {
        echo "*mangle"
        awk '!s[$0]++ { print ":" $0 " - [0:0]" }' "$TS_RT/plan.chains"
        awk -F'\t' 'FILENAME == ARGV[1] { c[$1] = "[" $2 ":" $3 "]"; next } { k = $1; if (k in c) { print c[k] " " $2; delete c[k] } else print "[0:0] " $2 }' \
            "$TS_RT/live.txt" "$TS_RT/plan.rules"
        echo "COMMIT"
    } > "$TS_RT/restore.txt"
    if ! iptables-restore -n -c < "$TS_RT/restore.txt" 2>"$TS_RT/restore.err"; then
        echo "iptables-restore failed: $(head -n 2 "$TS_RT/restore.err")"
        return 1
    fi

    # 4) remove FORWARD jumps / chains that are not part of the plan any more
    iptables-save -t mangle 2>/dev/null | grep -E '^-A FORWARD .*-j ASC_[UD]_' > "$TS_RT/jumps.now"
    ts_not_in "$TS_RT/plan.jumps" "$TS_RT/jumps.now" | sed 's/^-A /-D /' | while read -r r; do iptables -t mangle $r 2>/dev/null; done
    iptables-save -t mangle 2>/dev/null | sed -n 's/^:\(ASC_[UD]_[^ ]*\) .*/\1/p' > "$TS_RT/chains.all"
    ts_not_in "$TS_RT/plan.chains" "$TS_RT/chains.all" > "$TS_RT/chains.old"
    while read -r c; do iptables -t mangle -F "$c" 2>/dev/null; done < "$TS_RT/chains.old"
    while read -r c; do iptables -t mangle -X "$c" 2>/dev/null; done < "$TS_RT/chains.old"

    # 5) add missing jumps (position 1: we only count, the packet continues in FORWARD)
    ts_not_in "$TS_RT/jumps.now" "$TS_RT/plan.jumps" | sed 's/^-A FORWARD /-I FORWARD 1 /' | while read -r r; do iptables -t mangle $r; done

    # 6) ASN sets the worker could not destroy because our rules still referenced them
    for s in $(ipset list -n 2>/dev/null | grep '^ASN_'); do
        a=${s##*_}; d=${s#ASN_}; d=${d%_*}
        grep -q "^${a}:${d}:" "$ASN_FILE" 2>/dev/null && continue
        iptables-save 2>/dev/null | grep -q -- "--match-set $s " || ipset destroy "$s" 2>/dev/null
    done
    for s in $(ipset list -n 2>/dev/null | grep '^ASNC_'); do
        grep -q "^${s#ASNC_}:" "$CUSTOM_FILE" 2>/dev/null || asnm_set_drop "$s"
    done

    ts_net_codes > "$TS_RT/nets.txt"
    ts_live > "$TS_RT/last_live.txt"
    rm -f "$TS_RT/live.txt" "$TS_RT/restore.txt" "$TS_RT/restore.err" "$TS_RT/jumps.now" "$TS_RT/chains.old" "$TS_RT/chains.all"
    return 0
}

ts_remove_rules() {
    iptables-save -t mangle 2>/dev/null | grep -E '^-A FORWARD .*-j ASC_[UD]_' | sed 's/^-A /-D /' | while read -r r; do iptables -t mangle $r 2>/dev/null; done
    chains=$(iptables-save -t mangle 2>/dev/null | sed -n 's/^:\(ASC_[UD]_[^ ]*\) .*/\1/p')
    for c in $chains; do iptables -t mangle -F "$c" 2>/dev/null; done
    for c in $chains; do iptables -t mangle -X "$c" 2>/dev/null; done
}

# what the counting rules depend on, one labelled line each ("stats diag" shows what changed at the last rebuild)
ts_signature_parts() {
    echo "list: $(date -r "$ASN_FILE" +%s 2>/dev/null) $(date -r "$CUSTOM_FILE" +%s 2>/dev/null)"
    ipset list -n 2>/dev/null | grep -E '^ASNC?_' | sort | sed 's/^/set: /'
    ts_client_ips | sort | sed 's/^/client: /'
    for d in $VALID_DESTS; do dev=$(get_ifname "$d"); [ -n "$dev" ] && [ -d "/sys/class/net/$dev" ] && echo "iface: $d=$dev"; done
    echo "routes: $(ip route show 2>/dev/null | md5sum | cut -d' ' -f1)"
    echo "jumps: $(iptables -t mangle -S FORWARD 2>/dev/null | grep -c 'ASC_[UD]_')"
    echo "mode: $(ts_mode)"
}
ts_signature() {
    mkdir -p "$TS_RT" 2>/dev/null
    ts_signature_parts > "$TS_RT/sig.parts.new" 2>/dev/null
    md5sum < "$TS_RT/sig.parts.new" | cut -d' ' -f1
}

# ---------- persistence ----------
# Writes base + live counters to the USB device - only if the content changed. Returns 1 if there is no USB device.
ts_save() {
    ts_ensure_rt
    ts_saving || return 1
    [ -f "$TS_RT/loaded" ] || return 1
    dir=$(ts_store_dir) || return 1
    mkdir -p "$dir" 2>/dev/null || return 1
    if [ "$(ts_state)" = "enabled" ]; then ts_live > "$TS_RT/live.save"; else : > "$TS_RT/live.save"; fi
    ts_sum "$TS_RT/base.txt" "$TS_RT/live.save" | awk -F'\t' '$2 > 0 || $3 > 0' | sort > "$TS_RT/data.new"
    rm -f "$TS_RT/live.save"
    f="$dir/$TS_FILE"
    if [ -s "$TS_RT/data.new" ]; then
        {
            echo "# ASN Manager traffic statistics - do not edit"
            sv=$(cat "$TS_RT/since" 2>/dev/null); [ -n "$sv" ] && echo "# since=$sv"
            cat "$TS_RT/data.new"
        } > "$TS_RT/save.new"
        if ! cmp -s "$TS_RT/save.new" "$f" 2>/dev/null; then
            cp "$TS_RT/save.new" "$f.tmp" 2>/dev/null && mv -f "$f.tmp" "$f" 2>/dev/null || { rm -f "$f.tmp"; rm -f "$TS_RT/data.new" "$TS_RT/save.new"; return 1; }
        fi
    fi
    # nothing counted (e.g. a moment without counters): the saved file stays - only "stats reset" deletes it
    rm -f "$TS_RT/data.new" "$TS_RT/save.new"
    return 0
}

ts_hooks_add() {
    ensure_script "$SERVICES_START"
    sed -i "/# ${TS_HOOK}\$/d" "$SERVICES_START"
    echo "$SCRIPT_PATH stats boot >/dev/null 2>&1 & # ${TS_HOOK}" >> "$SERVICES_START"
    ensure_script "$TS_SERVICES_STOP"
    sed -i "/# ${TS_HOOK}\$/d" "$TS_SERVICES_STOP"
    echo "$SCRIPT_PATH stats save >/dev/null 2>&1 # ${TS_HOOK}" >> "$TS_SERVICES_STOP"
}

ts_hooks_del() {
    for f in "$SERVICES_START" "$TS_SERVICES_STOP"; do
        [ -f "$f" ] || continue
        sed -i "/# ${TS_HOOK}\$/d" "$f"
        [ -z "$(grep -v '^#!/bin/sh$' "$f" | grep -v '^[[:space:]]*$')" ] && rm -f "$f"
    done
    return 0
}

# test builds of the statistics (/tmp/asnstats) used the same chain names: stop them so they do not fight with us
# menu start: if counting is enabled but the background loop is gone, start it again
ts_ensure_loop() {
    ts_migrate_legacy
    [ "$(ts_state)" = "enabled" ] || return 0
    p=$(cat "$TS_RT/loop.pid" 2>/dev/null)
    ts_pid_alive "$p" && return 0
    # not more often than every 20 s (a loop that ends at once must not be started in a circle)
    el_now=$(date +%s); el_t=$(cat "$TS_RT/loop.try" 2>/dev/null)
    [ -n "$el_t" ] && [ $((el_now - el_t)) -lt 20 ] && return 0
    echo "$el_now" > "$TS_RT/loop.try"
    [ -n "$p" ] && logger -t ASNmanager "Counting loop (pid $p) was not running although the statistics are on - started again"
    ts_start_loop
}

ts_legacy_cleanup() {
    if [ -f /tmp/asnstats/loop.pid ]; then
        kill "$(cat /tmp/asnstats/loop.pid 2>/dev/null)" 2>/dev/null
        rm -rf /tmp/asnstats
    fi
    [ -f "$SERVICE_EVENT" ] && sed -i '/# ASNstats-Test$/d' "$SERVICE_EVENT" 2>/dev/null
    return 0
}

# ---------- export for the WebUI (RAM only) ----------
ts_export() {
    [ -d "$(dirname "$WEB_DIR")" ] || return 0
    mkdir -p "$WEB_DIR" 2>/dev/null || return 0
    ts_ensure_rt
    st=$(ts_state); since=$(cat "$TS_RT/since" 2>/dev/null); case "$since" in ''|*[!0-9]*) since=0 ;; esac
    lp=0; lpid=$(cat "$TS_RT/loop.pid" 2>/dev/null); ts_pid_alive "$lpid" && lp=1
    chn=$(iptables -t mangle -S FORWARD 2>/dev/null | grep -c 'ASC_[UD]_')
    sv=1; store=""
    if ts_saving; then store=$(ts_store_dir 2>/dev/null | tr -cd 'A-Za-z0-9._/ -'); else sv=0; fi
    saved=0; [ -n "$store" ] && saved=$(date -r "$store/$TS_FILE" +%s 2>/dev/null); case "$saved" in ''|*[!0-9]*) saved=0 ;; esac
    [ -f "$TS_RT/nets.txt" ] || ts_net_codes > "$TS_RT/nets.txt"
    nets=$(awk -F'\t' '$2 != "" { printf "%s\"%s\":\"%s\"", (n++ ? "," : ""), $1, $2 }' "$TS_RT/nets.txt" 2>/dev/null)
    if [ "$st" != "enabled" ]; then : > "$TS_RT/live.out"
    elif [ "$1" = "reuse" ] && [ -f "$TS_RT/last_live.txt" ]; then cp "$TS_RT/last_live.txt" "$TS_RT/live.out"   # loop: counters were just read
    else ts_live > "$TS_RT/live.out"; fi
    rf=/dev/null; rok=0
    if [ "$st" = "enabled" ] && [ -f "$TS_RT/rates.txt" ]; then
        rage=$(( $(date +%s) - $(date -r "$TS_RT/rates.txt" +%s 2>/dev/null || echo 0) ))
        [ "$rage" -le $((TS_INTERVAL * 3 + 5)) ] && { rf="$TS_RT/rates.txt"; rok=1; }
    fi
    tm=$(ts_mode)
    if [ "$rf" != "/dev/null" ]; then
        awk -F'\t' -v m="$tm" '{ split($1, k, "|"); if (m == "iface") { if (k[3] != "ALL") next; sub(/\|ALL\|/, "|O|") } else if (k[3] == "ALL") next; print }' "$rf" > "$TS_RT/rates.view" 2>/dev/null; rf="$TS_RT/rates.view"
    fi
    ts_sum "$TS_RT/base.txt" "$TS_RT/live.out" | awk -F'\t' -v m="$tm" '{ split($1, k, "|"); if (m == "iface") { if (k[3] != "ALL") next; sub(/\|ALL\|/, "|O|") } else if (k[3] == "ALL") next; print }' | sort | awk -F'\t' -v mode="$tm" -v ts="$(date +%s)" -v st="$st" -v since="$since" -v saved="$saved" -v store="$store" -v sv="$sv" -v lp="$lp" -v chn="$chn" -v iv="$TS_INTERVAL" -v nets="$nets" -v rok="$rok" '
        FILENAME == ARGV[1] {
            split($1, r, "|"); rid = r[2] "|" r[3]
            if (r[4] == "") { if (r[1] == "U") ru[rid] += $2; else rd[rid] += $2 }
            else { rc = rid "|" r[4]; if (r[1] == "U") cru[rc] += $2; else crd[rc] += $2 }
            next
        }
        {
            split($1, k, "|"); d = k[1]; dest = k[2]; x = k[3]; ip = k[4]
            if (dest !~ /^[A-Z0-9]+$/ || x !~ /^([0-9]+|C[0-9]+|O)$/) next
            id = dest "|" x
            if (!(id in seen)) { seen[id] = 1; order[++n] = id }
            if (ip == "") { if (d == "U") { ub[id] += $3; up[id] += $2 } else { db[id] += $3; dp[id] += $2 } ; next }
            if (ip !~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) next
            cid = id "|" ip
            if (!(cid in cs)) { cs[cid] = 1; cl[id] = cl[id] " " ip }
            if (d == "U") { cub[cid] += $3; cup[cid] += $2 } else { cdb[cid] += $3; cdp[cid] += $2 }
        }
        END {
            printf "{\"ts\":%s,\"state\":\"%s\",\"since\":%s,\"saved\":%s,\"store\":\"%s\",\"save\":%s,\"loop\":%s,\"chains\":%s,\"mode\":\"%s\",\"interval\":%s,\"rate\":%s,\"nets\":{%s},\"rows\":[", ts, st, since, saved, store, sv, lp, chn, mode, iv, rok, nets
            for (i = 1; i <= n; i++) {
                id = order[i]; split(id, q, "|")
                printf "%s{\"dest\":\"%s\",\"asn\":\"%s\",\"ub\":%.0f,\"up\":%.0f,\"db\":%.0f,\"dp\":%.0f,\"ru\":%.0f,\"rd\":%.0f,\"cl\":[", (i > 1 ? "," : ""), q[1], q[2], ub[id], up[id], db[id], dp[id], ru[id], rd[id]
                m = split(cl[id], ips, " "); f = 0
                for (j = 1; j <= m; j++) {
                    cid = id "|" ips[j]
                    if (cub[cid] + cdb[cid] <= 0) continue
                    printf "%s[\"%s\",%.0f,%.0f,%.0f,%.0f,%.0f,%.0f]", (f++ ? "," : ""), ips[j], cub[cid], cup[cid], cdb[cid], cdp[cid], cru[cid], crd[cid]
                }
                printf "]}"
            }
            printf "]}\n"
        }' "$rf" - > "$WEB_DIR/stats.js.tmp" && mv -f "$WEB_DIR/stats.js.tmp" "$WEB_DIR/stats.js"
    rm -f "$TS_RT/live.out"
}

# ---------- suggestions: where does the traffic without a rule go? ----------
# Every minute the loop reads the kernel's connection table (byte counters per connection, the
# "nf_conntrack_acct" switch is turned on while counting runs), adds the new bytes per destination address
# and device, looks up the ASN of the busiest destinations (asn_of_ip, at most SG_LOOKUPS per minute, cached
# per /24, in the background) and writes suggest.js with the ASNs that are not in the ASN list yet. RAM only.
SG_EVERY=${SG_EVERY:-60}
SG_LOOKUPS=${SG_LOOKUPS:-10}
SG_ACCT=/proc/sys/net/netfilter/nf_conntrack_acct

sg_acct_on() {
    [ -w "$SG_ACCT" ] || return 0
    if [ "$(cat "$SG_ACCT" 2>/dev/null)" = "0" ]; then
        [ -f "$TS_RT/acct_orig" ] || echo 0 > "$TS_RT/acct_orig"
        echo 1 > "$SG_ACCT" 2>/dev/null
    fi
}
sg_acct_restore() {
    [ -f "$TS_RT/acct_orig" ] && [ -w "$SG_ACCT" ] && cat "$TS_RT/acct_orig" > "$SG_ACCT" 2>/dev/null
    rm -f "$TS_RT/acct_orig"
}
sg_clear() {
    rm -f "$TS_RT/ct_prev.txt" "$TS_RT/ct_prev.txt.new" "$TS_RT/ct_add.txt" "$TS_RT/sg_pairs.txt" "$TS_RT/sg_pairs.new" \
          "$TS_RT/sg_asn.txt" "$TS_RT/sg_fail.txt" "$TS_RT/sg_todo.txt" "$TS_RT/sg_since" "$WEB_DIR/suggest.js" \
          "$TS_RT/sg_dns.txt"
    rm -rf "$TS_RT/sg_lock"
}

# new bytes per "destination|device" since the previous sample (connections that ended in between lose their last minute)
# all IPv4 addresses of the router itself (WAN - also a private one behind another router -, LAN, VPN ...)
sg_own_ips() { ip -4 -o addr show 2>/dev/null | awk '{ split($4, a, "/"); printf "%s ", a[1] }'; }

sg_sample() {
    [ -r /proc/net/nf_conntrack ] || return 0
    awk -v prevf="$TS_RT/ct_prev.txt" -v own="$(sg_own_ips)" '
        BEGIN {
            # no previous sample yet (just enabled): only remember where the counters stand, connections that
            # existed before must not bring their old bytes along
            r = (getline l < prevf); if (r >= 0) have = 1
            while (r > 0) { split(l, a, "\t"); prev[a[1]] = a[2]; r = (getline l < prevf) }
            n = split(own, o, " "); for (i = 1; i <= n; i++) self[o[i]] = 1
        }
        {
            src = ""; dst = ""; sp = ""; dp = ""; id = ""; b1 = -1; b2 = -1; ns = 0
            for (i = 1; i <= NF; i++) {
                if ($i ~ /^src=/) { ns++; if (ns == 1) src = substr($i, 5) }
                else if ($i ~ /^dst=/) { if (dst == "") dst = substr($i, 5) }
                else if ($i ~ /^sport=/) { if (sp == "") sp = substr($i, 7) }
                else if ($i ~ /^dport=/) { if (dp == "") dp = substr($i, 7) }
                else if ($i ~ /^id=/) { if (id == "") id = substr($i, 4) }
                else if ($i ~ /^bytes=/) { if (b1 < 0) b1 = substr($i, 7) + 0; else if (b2 < 0) b2 = substr($i, 7) + 0 }
            }
            if (b1 < 0) next
            if (src !~ /^(10|192\.168|172\.(1[6-9]|2[0-9]|3[01]))\./) next
            if (src in self) next                                   # the router itself, not a device
            if (dst ~ /^(0|10|127|192\.168|169\.254|172\.(1[6-9]|2[0-9]|3[01])|22[4-9]|2[3-5][0-9])\./) next
            if (dst ~ /^100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\./) next
            key = $3 "|" src "|" dst "|" sp "|" dp "|" id
            tot = b1 + (b2 > 0 ? b2 : 0)
            d = ((key in prev) && tot >= prev[key]) ? tot - prev[key] : tot
            cur[key] = tot
            if (d > 0 && have) add[dst "|" src] += d
        }
        END {
            out = prevf ".new"
            for (k in cur) printf "%s\t%.0f\n", k, cur[k] > out
            for (k in add) printf "%s\t%.0f\n", k, add[k]
        }' /proc/net/nf_conntrack > "$TS_RT/ct_add.txt" 2>/dev/null
    [ -f "$TS_RT/ct_prev.txt.new" ] && mv -f "$TS_RT/ct_prev.txt.new" "$TS_RT/ct_prev.txt" || : > "$TS_RT/ct_prev.txt"
    cat "$TS_RT/sg_pairs.txt" "$TS_RT/ct_add.txt" 2>/dev/null |
        awk -F'\t' '{ s[$1] += $2 } END { for (k in s) printf "%s\t%.0f\n", k, s[k] }' |
        sort -t "$(printf '\t')" -k2,2nr | head -n 3000 > "$TS_RT/sg_pairs.new" && mv -f "$TS_RT/sg_pairs.new" "$TS_RT/sg_pairs.txt"
    rm -f "$TS_RT/ct_add.txt"
}

# looks up the ASN of the busiest destinations that are not known yet (runs in the background, one at a time)
# lock of the background lookup; a lock older than 10 minutes is left over from an interrupted run
sg_lock() {
    mkdir "$TS_RT/sg_lock" 2>/dev/null && return 0
    [ -n "$(find "$TS_RT/sg_lock" -maxdepth 0 -mmin +10 2>/dev/null)" ] || return 1
    rm -rf "$TS_RT/sg_lock"; mkdir "$TS_RT/sg_lock" 2>/dev/null
}

# up to 100 addresses with one request (ip-api batch): prints "ip<TAB>AS<num> <name>" for every answered address
sg_batch() {
    sb_body=$(awk 'BEGIN { printf "[" } NF { printf "%s\"%s\"", (n++ ? "," : ""), $1 } END { printf "]" }' "$1")
    { curl -fsSk --connect-timeout 5 -m 20 -X POST "http://ip-api.com/batch?fields=status,as,query" -d "$sb_body" 2>/dev/null; echo; } |
        sed 's/},{/}\n{/g' | while read -r sb_l; do
            sb_q=$(echo "$sb_l" | sed -n 's/.*"query":"\([0-9.]*\)".*/\1/p')
            sb_a=$(echo "$sb_l" | sed -n 's/.*"as":"\(AS[0-9][^"]*\)".*/\1/p')
            [ -n "$sb_q" ] && [ -n "$sb_a" ] && printf '%s\t%s\n' "$sb_q" "$sb_a"
        done
}

# looks up the ASN of destinations that are not known yet - all of them over time, busiest first:
# one batch request for up to 100 networks, single look-ups (with fallbacks) for what the batch could not answer
sg_resolve() {
    sg_lock || return 0
    touch "$TS_RT/sg_asn.txt" "$TS_RT/sg_fail.txt"
    now=$(date +%s)
    awk -F'\t' '{ split($1, k, "|"); s[k[1]] += $2 } END { for (i in s) printf "%s\t%.0f\n", i, s[i] }' "$TS_RT/sg_pairs.txt" 2>/dev/null |
        sort -t "$(printf '\t')" -k2,2nr |
        awk -F'\t' -v cache="$TS_RT/sg_asn.txt" -v fails="$TS_RT/sg_fail.txt" -v now="$now" '
            BEGIN {
                while ((getline l < cache) > 0) { split(l, c, "\t"); have[c[1]] = 1 }
                while ((getline l < fails) > 0) { split(l, c, "\t"); if (now - c[2] < 3600) have[c[1]] = 1 }
            }
            { split($1, o, "."); net = o[1] "." o[2] "." o[3]; if (!(net in have)) { have[net] = 1; print $1 } }' |
        head -n 100 > "$TS_RT/sg_todo.txt"
    if [ -s "$TS_RT/sg_todo.txt" ]; then
        sg_batch "$TS_RT/sg_todo.txt" > "$TS_RT/sg_got.txt"
        while IFS="$(printf '\t')" read -r sr_ip sr_as; do
            sr_a=$(echo "$sr_as" | sed -n 's/^AS\([0-9][0-9]*\).*/\1/p'); [ -n "$sr_a" ] || continue
            printf '%s\t%s\t%s\n' "${sr_ip%.*}" "$sr_a" "$(echo "$sr_as" | sed 's/^AS[0-9]* *//' | tr -cd 'A-Za-z0-9 .,&()+/_-' | cut -c1-60)" >> "$TS_RT/sg_asn.txt"
        done < "$TS_RT/sg_got.txt"
        # not answered by the batch: single look-ups with fallbacks, a few per run
        awk -F'\t' 'FILENAME == ARGV[1] { got[$1] = 1; next } !($1 in got)' "$TS_RT/sg_got.txt" "$TS_RT/sg_todo.txt" | head -n "$SG_LOOKUPS" |
        while read -r sr_ip; do
            r=$(asn_of_ip "$sr_ip")
            sr_a=$(echo "$r" | sed -n 's/^AS\([0-9][0-9]*\).*/\1/p')
            if [ -n "$sr_a" ]; then
                printf '%s\t%s\t%s\n' "${sr_ip%.*}" "$sr_a" "$(echo "$r" | sed 's/^AS[0-9]* *//' | tr -cd 'A-Za-z0-9 .,&()+/_-' | cut -c1-60)" >> "$TS_RT/sg_asn.txt"
            else
                printf '%s\t%s\n' "${sr_ip%.*}" "$(date +%s)" >> "$TS_RT/sg_fail.txt"     # try again in an hour
            fi
        done
    fi
    rm -f "$TS_RT/sg_todo.txt" "$TS_RT/sg_got.txt"
    sg_export
    rm -rf "$TS_RT/sg_lock"
}

# suggest.js: ASNs (not in the ASN list) by bytes, with the devices that use them most
sg_export() {
    [ -d "$WEB_DIR" ] || return 0
    touch "$TS_RT/sg_asn.txt" "$TS_RT/sg_pairs.txt"
    acct=0; [ "$(cat "$SG_ACCT" 2>/dev/null)" = "1" ] && acct=1
    sg_now=$(date +%s); fails=$(awk -F'\t' -v now="$sg_now" 'now - $2 < 3600' "$TS_RT/sg_fail.txt" 2>/dev/null | wc -l)
    since=$(cat "$TS_RT/sg_since" 2>/dev/null); case "$since" in ''|*[!0-9]*) since=0 ;; esac
    awk -F'\t' -v ts="$(date +%s)" -v acct="$acct" -v since="$since" -v own="$(sg_own_ips)" -v fails="$fails" '
        BEGIN { n = split(own, o, " "); for (i = 1; i <= n; i++) self[o[i]] = 1 }
        FILENAME == ARGV[1] {
            # an ASN for all devices is fully assigned; with a device list only those devices are
            n3 = split($0, a, ":"); if (a[1] !~ /^[0-9]+$/) next
            if (n3 < 3 || a[3] == "") { listed[a[1]] = 1; next }
            on[a[1]] = a[2]; osrc[a[1]] = a[3]
            m3 = split(a[3], ss, ","); for (j = 1; j <= m3; j++) cov[a[1] "|" ss[j]] = 1
            next
        }
        FILENAME == ARGV[2] { asn[$1] = $2; nm[$1] = $3; next }
        {
            split($1, k, "|"); ip = k[1]; cl = k[2]; b = $2
            if (cl in self) next                                    # collected before v2.6.3: the router itself
            split(ip, o, "."); net = o[1] "." o[2] "." o[3]
            if (!(net in asn)) { pend += b; pips[ip] = 1; next }
            a = asn[net]
            if (a in listed) next
            if ((a "|" cl) in cov) next                              # this device already uses the rule
            tot[a] += b; name[a] = nm[net]
            if (!((a "|" ip) in sip)) { sip[a "|" ip] = 1; nip[a]++ }
            if (!((a "|" cl) in scl)) { scl[a "|" cl] = 1; cls[a] = cls[a] " " cl }
            cb[a "|" cl] += b
        }
        END {
            n = 0; for (a in tot) ka[++n] = a
            for (i = 1; i <= n; i++) for (j = i + 1; j <= n; j++) if (tot[ka[j]] > tot[ka[i]]) { t = ka[i]; ka[i] = ka[j]; ka[j] = t }
            np = 0; for (p in pips) np++
            printf "{\"ts\":%s,\"acct\":%s,\"since\":%s,\"pending\":%d,\"pendb\":%.0f,\"fails\":%d,\"total\":%d,\"list\":[", ts, acct, since, np, pend, fails, n
            for (i = 1; i <= n && i <= 100; i++) {
                a = ka[i]
                printf "%s{\"asn\":\"%s\",\"name\":\"%s\",\"b\":%.0f,\"ips\":%d,\"on\":\"%s\",\"osrc\":\"%s\",\"cl\":[", (i > 1 ? "," : ""), a, name[a], tot[a], nip[a], on[a], osrc[a]
                m = split(cls[a], cc, " ")
                for (x = 1; x <= m; x++) for (y = x + 1; y <= m; y++) if (cb[a "|" cc[y]] > cb[a "|" cc[x]]) { t = cc[x]; cc[x] = cc[y]; cc[y] = t }
                for (x = 1; x <= m && x <= 40; x++) printf "%s[\"%s\",%.0f]", (x > 1 ? "," : ""), cc[x], cb[a "|" cc[x]]
                printf "],\"ncl\":%d}", m
            }
            printf "]"
        }' "$ASN_FILE" "$TS_RT/sg_asn.txt" "$TS_RT/sg_pairs.txt" > "$WEB_DIR/suggest.js.tmp" 2>/dev/null && sgd_export >> "$WEB_DIR/suggest.js.tmp" &&
        mv -f "$WEB_DIR/suggest.js.tmp" "$WEB_DIR/suggest.js"
}

# ---------- suggestions by domain: which name did a device look up for the address it talks to? ----------
# Optional (off by default): dnsmasq writes every answered lookup into a file in RAM ("log-queries=extra",
# "log-facility"). Once a minute the counting loop reads the new lines, keeps "address -> names" (RAM, 2 days)
# and empties the file. When another add-on (e.g. Diversion) already has dnsmasq write such a file, that file
# is only read (never emptied) and nothing is changed in dnsmasq. No look-ups on the internet are needed.
SGD_LOG=/tmp/asnmanager-dnsq.log
SGD_BEGIN="# ASNmanager dnslog begin"
SGD_END="# ASNmanager dnslog end"
SGD_KEEP=${SGD_KEEP:-172800}       # addresses not looked up again for 2 days are forgotten
SGD_MAX=${SGD_MAX:-20000}          # at most this many addresses are kept

sgd_on() { [ -f "$ADDON_DIR/sg_domains" ]; }
# a lookup log of someone else: "log-queries" plus "log-facility=/file" outside our block
sgd_foreign() {
    [ -f /etc/dnsmasq.conf ] || return 1
    sed "/^${SGD_BEGIN}\$/,/^${SGD_END}\$/d" /etc/dnsmasq.conf | grep -q '^log-queries' || return 1
    sgf_f=$(sed "/^${SGD_BEGIN}\$/,/^${SGD_END}\$/d" /etc/dnsmasq.conf | sed -n 's/^log-facility=\(\/.*\)$/\1/p' | tail -n 1)
    [ -n "$sgf_f" ] && echo "$sgf_f"
}
# off | on (our file) | ext (the file of another add-on)
sgd_state() {
    sgd_on || { echo off; return; }
    if [ -n "$(sgd_foreign)" ]; then echo ext; else echo on; fi
}
sgd_file() { case "$(sgd_state)" in on) echo "$SGD_LOG" ;; ext) sgd_foreign ;; esac; }

# writes or removes our two lines in dnsmasq.conf.add; dnsmasq is restarted only when they changed
sgd_write() {
    sgw_new=/tmp/asnmanager-dnslog.new
    : > "$sgw_new.l"
    if ! sm_on && sgd_on && [ -z "$(sgd_foreign)" ]; then printf 'log-queries=extra\nlog-facility=%s\n' "$SGD_LOG" > "$sgw_new.l"; fi
    dm_block "$SGD_BEGIN" "$SGD_END" "$sgw_new.l" > "$sgw_new"; rm -f "$sgw_new.l"
    if [ -f "$DNSMASQ_ADD" ]; then sgw_cur="$DNSMASQ_ADD"; else sgw_cur=/dev/null; fi
    if cmp -s "$sgw_new" "$sgw_cur"; then rm -f "$sgw_new"; return 0; fi
    if [ -s "$sgw_new" ]; then mkdir -p "$(dirname "$DNSMASQ_ADD")" && cp "$sgw_new" "$DNSMASQ_ADD"; else rm -f "$DNSMASQ_ADD"; fi
    rm -f "$sgw_new"
    dnsmasq_restart
    logger -t ASNmanager "Suggestions by domain: dnsmasq lookup log $(sgd_on && echo 'turned on' || echo 'turned off'), dnsmasq restarted"
}

sgd_set() {
    case "$1" in
        on)  # the 5-minute check (set up with the WebUI) keeps the log file small while counting is off
             [ -f "$ADDON_DIR/webui_page" ] || { echo "Suggestions by domain need the WebUI (webui install)."; return 1; }
             mkdir -p "$ADDON_DIR"; : > "$ADDON_DIR/sg_domains"; sgd_write
             case "$(sgd_state)" in
                 ext) echo "Suggestions by domain: on - the lookup log of another add-on is read ($(sgd_foreign)), dnsmasq is left as it is." ;;
                 *)   echo "Suggestions by domain: on - dnsmasq writes its lookups to $SGD_LOG (RAM, emptied every minute)." ;;
             esac
             [ "$(ts_state)" = "enabled" ] || echo "Note: the suggestions need the traffic statistics (stats enable)." ;;
        off) rm -f "$ADDON_DIR/sg_domains"; sgd_write
             rm -f "$SGD_LOG" "$TS_RT/sg_dns.txt" "$TS_RT/sgd_off"
             echo "Suggestions by domain: off." ;;
        *)   echo "Suggestions by domain: $(sgd_state)   (usage: suggest domains on | off)"; return 0 ;;
    esac
    [ -d "$WEB_DIR" ] && [ -d "$TS_RT" ] && sg_export
    return 0
}

# while counting is off nobody reads our log file: the 5-minute check does (passes the DHCP messages on to
# the system log and keeps the file small); a file left over from "off" is removed
sgd_trim() {
    if ! sgd_on; then rm -f "$SGD_LOG"; return 0; fi
    [ "$(ts_state)" = "enabled" ] && return 0
    mkdir -p "$TS_RT" && sgd_collect
    return 0
}

# reads the new lines of the lookup log into $TS_RT/sg_dns.txt ("address <TAB> name[,name...] <TAB> last seen")
sgd_collect() {
    sgd_on || return 0
    # the lookup log of dnsmasq may be missing (dnsmasq has not written yet, safemode took the lines out): the query
    # log of AdGuard Home is read anyway - with DNS per device most lookups never reach dnsmasq
    sgc_f=$(sgd_file); [ -n "$sgc_f" ] && [ -r "$sgc_f" ] || sgc_f=/dev/null
    sgc_own=0; [ "$sgc_f" = "$SGD_LOG" ] && sgc_own=1
    sgc_size=$(wc -c < "$sgc_f" 2>/dev/null); case "$sgc_size" in ''|*[!0-9]*) sgc_size=0 ;; esac
    sgc_off=$(cat "$TS_RT/sgd_off" 2>/dev/null); case "$sgc_off" in ''|*[!0-9]*) sgc_off=0 ;; esac
    [ "$sgc_size" -lt "$sgc_off" ] && sgc_off=0            # emptied or rotated meanwhile
    [ "$sgc_off" -eq 0 ] && [ "$sgc_own" -eq 0 ] && [ ! -f "$TS_RT/sgd_off" ] && sgc_off=$sgc_size   # someone else's file: from now on
    : > "$TS_RT/sgd_new.txt"; : > "$TS_RT/sgd_fwd.txt"
    if [ "$sgc_size" -gt "$sgc_off" ]; then
        tail -c +"$((sgc_off + 1))" "$sgc_f" 2>/dev/null | head -c "$((sgc_size - sgc_off))" |
        awk -v own="$sgc_own" -v mapf="$TS_RT/sgd_new.txt" -v fwdf="$TS_RT/sgd_fwd.txt" '
            # "Oct 22 18:40:01 dnsmasq[123]: 64 127.0.0.1/35565 query[A] example.com from 127.0.0.1" (log-queries=extra)
            {
                t = 0; for (i = 1; i <= NF; i++) if ($i ~ /^dnsmasq(-dhcp)?\[[0-9]+\]:$/ || $i ~ /^dnsmasq(-dhcp)?:$/) { t = i; break }
                if (!t) next
                tag = $t; sub(/\[[0-9]+\]:$/, "", tag); sub(/:$/, "", tag)
                p = t + 1; ser = ""
                if ($p ~ /^[0-9]+$/ && $(p + 1) ~ /\//) { ser = $p; p += 2 }
                w = $p
                if (w ~ /^query\[/) { if (w == "query[A]" && ser != "") root[ser] = tolower($(p + 1)); chain = 0; next }
                if (w == "reply" || w == "cached") {
                    nm = tolower($(p + 1)); v = $(p + 3)
                    if (ser != "" && (ser in root)) r = root[ser]
                    else if (chain && cur != "") r = cur
                    else r = nm
                    if (v == "<CNAME>") { cur = r; chain = 1; next }
                    if (v ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ && r ~ /\./) print v "\t" r > mapf
                    next
                }
                chain = 0
                if (w ~ /^(forwarded|config|validation|query|dnssec-query|\/)/ || tag == "dnsmasq" && w ~ /^(reply|cached)$/) next
                # everything else (DHCP, start-up, errors) went to syslog before the log file took it over
                if (own && nf++ < 300) { m = ""; for (i = t + 1; i <= NF; i++) m = m (i > t + 1 ? " " : "") $i; print tag "\t" m > fwdf }
            }'
        if [ "$sgc_own" -eq 1 ] && [ -s "$TS_RT/sgd_fwd.txt" ]; then
            while IFS="$(printf '\t')" read -r sgc_tag sgc_msg; do logger -t "$sgc_tag" "$sgc_msg"; done < "$TS_RT/sgd_fwd.txt"
        fi
        sgc_off=$sgc_size
        if [ "$sgc_own" -eq 1 ] && [ "$sgc_size" -gt 524288 ]; then : > "$sgc_f"; sgc_off=0; fi
    fi
    [ "$sgc_f" = /dev/null ] || echo "$sgc_off" > "$TS_RT/sgd_off"
    # AdGuard Home answers some devices itself (DNS per device): its query log knows those names too
    sgd_agh_collect >> "$TS_RT/sgd_new.txt" 2>/dev/null
    # merge: newest name first, up to 3 names per address; forget what was not seen for SGD_KEEP seconds
    touch "$TS_RT/sg_dns.txt"
    awk -F'\t' -v now="$(date +%s)" -v keep="$SGD_KEEP" '
        FILENAME == ARGV[1] { if (now - $3 > keep) next; nm[$1] = $2; ts[$1] = $3; next }
        {
            ip = $1; n = $2; old = (ip in nm) ? nm[ip] : ""
            k = split(old, o, ","); s = n; c = 1
            for (i = 1; i <= k && c < 3; i++) if (o[i] != n && o[i] != "") { s = s "," o[i]; c++ }
            nm[ip] = s; ts[ip] = now
        }
        END { for (ip in nm) printf "%s\t%s\t%s\n", ip, nm[ip], ts[ip] }' "$TS_RT/sg_dns.txt" "$TS_RT/sgd_new.txt" |
        sort -t "$(printf '\t')" -k3,3nr | head -n "$SGD_MAX" > "$TS_RT/sg_dns.new" && mv -f "$TS_RT/sg_dns.new" "$TS_RT/sg_dns.txt"
    rm -f "$TS_RT/sgd_new.txt" "$TS_RT/sgd_fwd.txt"
}

# ---------- DNS follows the route ("DNS über dasselbe Ziel") ----------
# A name routed to another target than the one the normal DNS uses is also looked up through that target:
# dnsmasq gets "server=/name/<DNS server of the target>" (servers-file, re-read with SIGHUP) and an
# "ip rule iif lo to <DNS server> lookup <table of the target>" sends the router's own lookup there.
# Names: domain entries (for all devices) + names learned for ASN entries (lookup log, no name in two targets).
DNSF_FLAG="$ADDON_DIR/dns_follow"
DNSF_CONF="$ADDON_DIR/dns_follow.conf"           # optional: TARGET=ip [ip] (own DNS servers per target)
DNSF_SERVERS="$ADDON_DIR/dnsf_servers.conf"      # read by dnsmasq (servers-file): the lines of ASN Manager + the replaced file
DNSF_OWN="$ADDON_DIR/dnsf_servers.own"           # the lines of ASN Manager
DNSF_BASEF=/tmp/asnmanager-dnsf.basefile         # the servers file dnsmasq had before ours (firmware: /tmp/resolv.dnsmasq)
DNSMASQ_POSTCONF=/jffs/scripts/dnsmasq.postconf
DP_HOOK="ASNmanager-Dnsmasq"
DNSF_STATE=/tmp/asnmanager-dnsf.state            # last result, for the WebUI / status
DNSF_RULES=/tmp/asnmanager-dnsf.rules            # the rules set last time
DNSF_PRIO=10500                                  # before the VPN Director (11xxx), after the ASN marks (99xx)
# one DNS address on several VPN lines (one provider, a server at the end of each of its tunnels): every line gets a
# stand-in address 198.18.53.x (a range for tests only, never on the internet); lookups to it get the mark of the
# line, are rewritten to the real address and leave through that line only (rule before the ASN marks and failover)
DNSF_VPRIO=9860
DNSF_VNET=198.18.53
DNSF_VMAP=/tmp/asnmanager-dnsf.vmap
# copies for the early step at boot (flash, written only when they change): the DNS rules and stand-in addresses are
# set before AdGuard Home / dnsmasq pass on the first lookups - otherwise every device on a VPN line had no DNS for
# about 30 s after a reboot (20 s timeouts to the stand-in addresses until dnsf_sync ran)
DNSF_RULES_BOOT="$ADDON_DIR/dnsf.rules.boot"
DNSF_VMAP_BOOT="$ADDON_DIR/dnsf.vmap.boot"
DNSF_MAX=${DNSF_MAX:-2000}                       # at most this many learned names
DNSF_BEGIN="# ASNmanager dnsfollow begin"
DNSF_END="# ASNmanager dnsfollow end"
DNSF_UBCONF=/opt/var/lib/unbound/unbound.conf
DNSF_POOL="1.1.1.1,1.0.0.1 8.8.8.8,8.8.4.4 94.140.14.140,94.140.14.141 208.67.222.222,208.67.220.220 185.222.222.222,45.11.45.11 76.76.2.0,76.76.10.0"

dnsf_on() { [ -f "$DNSF_FLAG" ]; }
# encrypted DNS (DNS over TLS) for WAN targets: the router's DNS to the server of a WAN target is otherwise readable for the provider
DNSF_TLS_FLAG="$ADDON_DIR/dns_tls"
DNSF_UBSTATE="$ADDON_DIR/dnsf_unbound.txt"     # zones ASN Manager added to Unbound (forward over TLS)
dnsf_tls_on() { [ -f "$DNSF_TLS_FLAG" ]; }
# unbound-control with its full path (scripts started by the router or cron do not have /opt/sbin in PATH)
ubc() {
    for ubc_p in /opt/sbin/unbound-control /opt/bin/unbound-control /usr/sbin/unbound-control $(which unbound-control 2>/dev/null); do
        [ -x "$ubc_p" ] && { "$ubc_p" "$@"; return $?; }
    done
    return 127
}
ubc_ok() { ubc status >/dev/null 2>&1; }
# TLS name of a known public DNS server (empty = unknown, stays unencrypted)
dnsf_tls_name() {
    case "$1" in
        9.9.9.11|149.112.112.11) echo dns11.quad9.net ;;
        9.9.9.9|149.112.112.112) echo dns.quad9.net ;;
        9.9.9.10|149.112.112.10) echo dns10.quad9.net ;;
        1.1.1.1|1.0.0.1)         echo cloudflare-dns.com ;;
        1.1.1.2|1.0.0.2)         echo security.cloudflare-dns.com ;;
        8.8.8.8|8.8.4.4)         echo dns.google ;;
        94.140.14.140|94.140.14.141) echo unfiltered.adguard-dns.com ;;
        94.140.14.14|94.140.15.15)   echo dns.adguard-dns.com ;;
        185.222.222.222|45.11.45.11) echo dot.sb ;;
        76.76.2.0|76.76.10.0)    echo p0.freedns.controld.com ;;
        *) echo "" ;;
    esac
}
dnsf_tls_set() {
    case "$1" in
        on)  mkdir -p "$ADDON_DIR"; : > "$DNSF_TLS_FLAG"
             dnsf_on || { : > "$DNSF_FLAG"; echo "\"DNS follows the route\" turned on as well."; } ;;
        off) rm -f "$DNSF_TLS_FLAG" ;;
        *)   dnsf_status; return 0 ;;
    esac
    dnsf_sync
    echo "Encrypted DNS for WAN: $1."
}
# Unbound zones forwarded over TLS: $1 = file "name <TAB> addr@853#tlsname ..." (empty file = remove ours)
dnsf_ub_sync() {
    ubc_ok || return 1
    dus_t=/tmp/asnmanager-ub.$$; mkdir -p "$dus_t"
    ubc list_forwards 2>/dev/null | awk '{ n = $1; sub(/\.$/, "", n); print n }' | sort -u > "$dus_t/cur"
    touch "$DNSF_UBSTATE"; sort -u "$1" > "$dus_t/want"
    # ours that are no longer wanted (or with other servers): removed
    awk -F'\t' 'FILENAME == ARGV[1] { w[$0] = 1; next } !($0 in w) { print $1 }' "$dus_t/want" "$DNSF_UBSTATE" | sort -u > "$dus_t/del"
    while read -r dus_n; do
        grep -qxF "$dus_n" "$dus_t/cur" || continue
        ubc forward_remove "$dus_n" >/dev/null 2>&1; ubc flush_zone "$dus_n" >/dev/null 2>&1
        grep -vxF "$dus_n" "$dus_t/cur" > "$dus_t/c2"; mv -f "$dus_t/c2" "$dus_t/cur"
    done < "$dus_t/del"
    # wanted: added when missing (new, changed, or lost by an Unbound restart); a forward-zone of the user with the
    # same name that is not ours is left alone
    : > "$dus_t/state"; dus_add=0
    while IFS="$(printf '\t')" read -r dus_n dus_a; do
        [ -n "$dus_n" ] || continue
        if grep -qxF "$dus_n" "$dus_t/cur"; then
            cut -f1 "$DNSF_UBSTATE" | grep -qxF "$dus_n" && printf '%s\t%s\n' "$dus_n" "$dus_a" >> "$dus_t/state"
            continue
        fi
        if ubc forward_add +t "$dus_n" $dus_a >/dev/null 2>&1; then
            ubc flush_zone "$dus_n" >/dev/null 2>&1
            printf '%s\t%s\n' "$dus_n" "$dus_a" >> "$dus_t/state"; dus_add=$((dus_add + 1))
        fi
    done < "$dus_t/want"
    if [ -s "$dus_t/state" ]; then cmp -s "$dus_t/state" "$DNSF_UBSTATE" || cp -f "$dus_t/state" "$DNSF_UBSTATE"; else rm -f "$DNSF_UBSTATE"; fi
    rm -rf "$dus_t"
    [ $dus_add -gt 0 ] && logger -t ASNmanager "DNS follows the route: $dus_add name(s) forwarded over TLS by Unbound"
    return 0
}
dnsf_dest_of_dev() {
    for dd_t in $VALID_DESTS; do [ -n "$1" ] && [ "$(get_ifname "$dd_t")" = "$1" ] && { echo "$dd_t"; return 0; }; done
    return 1
}
# the upstream DNS servers dnsmasq uses (no domain-specific ones)
dnsf_upstreams() {
    { sed -n 's/^server=\([0-9][0-9.]*\)\([#@].*\)\{0,1\}$/\1/p' /etc/dnsmasq.conf 2>/dev/null
      rf=$(sed -n 's/^resolv-file=//p' /etc/dnsmasq.conf 2>/dev/null | tail -n 1)
      grep -q '^no-resolv' /etc/dnsmasq.conf 2>/dev/null || sed -n 's/^nameserver \([0-9.]*\).*/\1/p' "${rf:-/tmp/resolv.conf}" 2>/dev/null
      sed -n 's/^nameserver \([0-9.]*\).*/\1/p' /etc/resolv.conf 2>/dev/null
      fw_dot_on && fw_dot_ips | tr ' ' '\n'; } | grep . | sort -u | tr '\n' ' '
}
# "<mode> <target>": which way the normal DNS goes. mode unbound = dnsmasq asks Unbound, which asks from its outgoing-interface
# DNS over TLS of the firmware (WAN > DNS Privacy Protocol, Stubby on 127.0.1.1): on? and its servers
fw_dot_on() { [ "$(nvram get dnspriv_enable 2>/dev/null)" = "1" ]; }
fw_dot_ips() { nvram get dnspriv_rulelist 2>/dev/null | tr '<' '\n' | cut -d'>' -f1 | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | tr '\n' ' '; }
# the local DNS program dnsmasq hands everything to (server=127.0.0.1#port): unbound, dnscrypt-proxy, other or none
dnsf_local_up() {
    dlu_p=$(sed -n 's/^server=127\.0\.0\.1#\([0-9][0-9]*\)$/\1/p' /etc/dnsmasq.conf 2>/dev/null | head -n 1)
    [ -n "$dlu_p" ] || return 1
    dlu_n=$(netstat -lnup 2>/dev/null | awk -v p="$dlu_p" '{ m = split($4, q, ":"); if (q[m] == p) { n = split($NF, a, "/"); print a[2]; exit } }')
    case "$dlu_n" in unbound*) echo unbound ;; dnscrypt*) echo dnscrypt ;; *) echo "${dlu_n:-other}" ;; esac
}
dnsf_base() {
    db_l=$(dnsf_local_up)
    if [ "$db_l" = "unbound" ] || { [ -z "$db_l" ] && grep -qE '^server=127\.0\.0\.1#[0-9]+' /etc/dnsmasq.conf 2>/dev/null && pidof unbound >/dev/null 2>&1; }; then
        db_src=$(sed -n 's/^[[:space:]]*outgoing-interface:[[:space:]]*\([0-9][0-9.]*\).*/\1/p' "$DNSF_UBCONF" 2>/dev/null | head -n 1)
        db_dev=$(ip route get 198.41.0.4 ${db_src:+from $db_src} 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p' | head -n 1)
        echo "unbound $(dnsf_dest_of_dev "$db_dev" || echo WAN1)"
    elif [ "$db_l" = "dnscrypt" ]; then
        # dnscrypt-proxy picks its servers itself: its lookups go where the router sends its own traffic
        db_dev=$(ip route get 198.41.0.4 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p' | head -n 1)
        echo "dnscrypt $(dnsf_dest_of_dev "$db_dev" || echo WAN1)"
    else
        db_up=$(dnsf_upstreams | cut -d' ' -f1)
        # dnsmasq asks Stubby of the firmware: its servers decide the way
        case "$db_up" in 127.*) fw_dot_on && db_up=$(fw_dot_ips | cut -d' ' -f1) ;; esac
        db_dev=$(ip route get "${db_up:-198.41.0.4}" 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p' | head -n 1)
        echo "dnsmasq $(dnsf_dest_of_dev "$db_dev" || echo WAN1)"
    fi
}
# the DNS servers of a target (comma separated): own setting, else the one of the WAN / WireGuard client, else from the pool
dnsf_servers_of() {
    ds_v=$(sed -n "s/^$1=//p" "$DNSF_CONF" 2>/dev/null | head -n 1 | tr ' ;' ',,')
    if [ -z "$ds_v" ]; then
        case "$1" in
            WAN1) ds_v=$(nvram get wan0_dns 2>/dev/null) ;;
            WAN2) ds_v=$(nvram get wan1_dns 2>/dev/null) ;;
            WGC*) ds_v=$(nvram get "wgc${1#WGC}_dns" 2>/dev/null) ;;
        esac
        ds_v=$(echo "$ds_v" | tr ', ' '\n\n' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | head -n 2 | tr '\n' ',')
    fi
    echo "${ds_v%,}"
}

# DNS servers of a VPN line, set by the user (the DNS of the VPN provider): dnsf_server_set TARGET [ip [ip]]
# (no address = automatic again). In the VPN client of the router this DNS would make the firmware send the lookups of
# the devices straight to the provider - past AdGuard Home and its filters; here it is used by dnsmasq / AdGuard Home.
dnsf_server_set() {
    dss_t=$1; shift
    case "$dss_t" in OVPN[1-5]|WGC[1-5]) ;; *) echo "Only for VPN lines (WGC1-5, OVPN1-5) - WAN uses the DNS of the WAN settings."; return 1 ;; esac
    [ "$dss_t" = "$(dnsf_base | cut -d' ' -f2)" ] && [ $# -gt 0 ] && { echo "$dss_t carries your normal DNS - it keeps it ($(dnsf_base | cut -d' ' -f1))."; return 1; }
    dss_ips=""
    for dss_i in "$@"; do
        [ -n "$dss_i" ] || continue
        is_valid_ip "$dss_i" || { echo "'$dss_i' is not an IPv4 address."; return 1; }
        case "$dss_i" in 127.*|0.*) echo "$dss_i cannot be a DNS server of a VPN."; return 1 ;; esac
        case " $dss_ips " in *" $dss_i "*) ;; *) dss_ips="$dss_ips $dss_i" ;; esac
    done
    dss_ips=$(echo $dss_ips | cut -d' ' -f1-2)
    for dss_i in $dss_ips; do
        dss_o=$(sed -n 's/^srv //p' "$DNSF_STATE" 2>/dev/null | awk -v t="$dss_t" -v i="$dss_i" '$1 != t { for (k = 2; k <= NF; k++) if ($k == i) print $1 }' | head -n 1)
        case "$dss_o" in ''|OVPN*|WGC*) ;; *) echo "$dss_i is already the DNS server of $dss_o - it cannot go through $dss_t as well."; return 1 ;; esac
        case " $(dnsf_upstreams) " in *" $dss_i "*) echo "$dss_i is used by your normal DNS - it cannot go through $dss_t."; return 1 ;; esac
    done
    mkdir -p "$ADDON_DIR"; touch "$DNSF_CONF"
    grep -v "^$dss_t=" "$DNSF_CONF" > "$DNSF_CONF.new"; [ -n "$dss_ips" ] && echo "$dss_t=$dss_ips" >> "$DNSF_CONF.new"
    mv -f "$DNSF_CONF.new" "$DNSF_CONF"; [ -s "$DNSF_CONF" ] || rm -f "$DNSF_CONF"
    dnsf_sync
    if [ -n "$dss_ips" ]; then echo "DNS of $dss_t: $dss_ips."; else echo "DNS of $dss_t: chosen automatically again."; fi
}

dnsf_set() {
    case "$1" in
        on)  mkdir -p "$ADDON_DIR"; : > "$DNSF_FLAG"
             sgd_on || echo "Note: without \"suggestions by domain\" (suggest domains on) only domain entries follow - names of ASN entries are not known." ;;
        off) rm -f "$DNSF_FLAG" ;;
        *)   dnsf_status; return 0 ;;
    esac
    dnsf_sync
    echo "DNS follows the route: $1."
    return 0
}

# sets the DNS routing rules of a rules file (lines: "<ip> <table|unreachable>" or "m:<mark> <ip> <table|unreachable>")
dnsf_rules_apply() {
    for dra_p in $DNSF_PRIO $((DNSF_PRIO + 1)) $DNSF_VPRIO $((DNSF_VPRIO + 1)); do
        while ip rule show 2>/dev/null | grep -q "^${dra_p}:"; do ip rule del prio "$dra_p" 2>/dev/null || break; done
    done
    while read -r dra_a dra_b dra_c; do
        case "$dra_a" in
            m:*) if [ "$dra_c" = "unreachable" ]; then ip rule add iif lo fwmark "${dra_a#m:}/$MARK_MASK" to "$dra_b/32" unreachable prio $((DNSF_VPRIO + 1)) 2>/dev/null
                 else ip rule add iif lo fwmark "${dra_a#m:}/$MARK_MASK" to "$dra_b/32" lookup "$dra_c" prio "$DNSF_VPRIO" 2>/dev/null; fi ;;
            *)   if [ "$dra_b" = "unreachable" ]; then ip rule add iif lo to "$dra_a/32" unreachable prio $((DNSF_PRIO + 1)) 2>/dev/null
                 else ip rule add iif lo to "$dra_a/32" lookup "$dra_b" prio "$DNSF_PRIO" 2>/dev/null; fi ;;
        esac
    done < "$1"
    cp "$1" "$DNSF_RULES"
    ip route flush cache 2>/dev/null
}

# early step at boot: the DNS rules and stand-in addresses of the last run, before dnsmasq / AdGuard Home answer
dnsf_early() {
    { dnsf_on || dnsd_on; } || return 0
    [ -s "$DNSF_RULES_BOOT" ] && dnsf_rules_apply "$DNSF_RULES_BOOT"
    [ -s "$DNSF_VMAP_BOOT" ] && dnsf_vnat "$DNSF_VMAP_BOOT"
    return 0
}

# removes everything: rules, servers file, our dnsmasq block
# stand-in DNS addresses (see DNSF_VPRIO): mark (mangle OUTPUT) and rewrite to the real address (nat OUTPUT), only for
# the router itself; rebuilt when the list changed or a firewall restart removed the chains
dnsf_vnat() {
    dv_ok=1
    for dv_tb in nat mangle; do iptables -t $dv_tb -C OUTPUT -j ASNM_DNSV 2>/dev/null || dv_ok=0; done
    if [ -s "$1" ]; then
        # the copy for the early step at boot - also when nothing else changed (written only when it differs)
        [ "$1" = "$DNSF_VMAP_BOOT" ] || cmp -s "$1" "$DNSF_VMAP_BOOT" 2>/dev/null || { mkdir -p "$ADDON_DIR"; cp "$1" "$DNSF_VMAP_BOOT"; }
        cmp -s "$1" "$DNSF_VMAP" && [ $dv_ok -eq 1 ] && return 0
        for dv_tb in nat mangle; do
            iptables -t $dv_tb -N ASNM_DNSV 2>/dev/null; iptables -t $dv_tb -F ASNM_DNSV
            iptables -t $dv_tb -C OUTPUT -j ASNM_DNSV 2>/dev/null || iptables -t $dv_tb -I OUTPUT -j ASNM_DNSV
        done
        while read -r dv_v dv_r dv_t; do
            dv_m=$(get_target_info "$dv_t" | cut -d' ' -f2); [ -n "$dv_m" ] || continue
            iptables -t mangle -A ASNM_DNSV -d "$dv_v/32" -j MARK --set-xmark "$dv_m/$MARK_MASK"
            for dv_p in udp tcp; do iptables -t nat -A ASNM_DNSV -d "$dv_v/32" -p $dv_p --dport 53 -j DNAT --to-destination "$dv_r"; done
        done < "$1"
        cp "$1" "$DNSF_VMAP"
        logger -t ASNmanager "DNS follows the route: $(wc -l < "$1") stand-in DNS address(es) for servers on several VPN lines"
    else
        [ -s "$DNSF_VMAP" ] || iptables -t nat -L ASNM_DNSV -n >/dev/null 2>&1 || return 0
        for dv_tb in nat mangle; do
            while iptables -t $dv_tb -D OUTPUT -j ASNM_DNSV 2>/dev/null; do :; done
            iptables -t $dv_tb -F ASNM_DNSV 2>/dev/null; iptables -t $dv_tb -X ASNM_DNSV 2>/dev/null
        done
        rm -f "$DNSF_VMAP" "$DNSF_VMAP_BOOT"
    fi
    return 0
}
dnsf_clear() {
    : > /tmp/asnmanager-dnsf.novmap; dnsf_vnat /tmp/asnmanager-dnsf.novmap; rm -f /tmp/asnmanager-dnsf.novmap
    for dc_p in $DNSF_PRIO $((DNSF_PRIO + 1)) $DNSF_VPRIO $((DNSF_VPRIO + 1)); do
        while ip rule show 2>/dev/null | grep -q "^${dc_p}:"; do ip rule del prio "$dc_p" 2>/dev/null || break; done
    done
    rm -f "$DNSF_RULES" "$DNSF_STATE" "$DNSF_RULES_BOOT" "$DNSF_VMAP_BOOT"
    [ -s "$DNSF_UBSTATE" ] && { : > /tmp/asnmanager-ub.none; dnsf_ub_sync /tmp/asnmanager-ub.none; rm -f /tmp/asnmanager-ub.none "$DNSF_UBSTATE"; }
    [ -f "$DNSF_SERVERS" ] && { rm -f "$DNSF_SERVERS" "$DNSF_OWN"; dnsf_conf_write; }
}

# dnsmasq reads only ONE servers-file - the last one. The firmware has its own (/tmp/resolv.dnsmasq, the normal DNS
# servers) and unbound_manager deletes every servers-file line. So the last line of dnsmasq.postconf (dp_hook_sync)
# notes the other file, takes all servers-file lines out and adds ours at the end; ours carries the lines of the other.
# Written (flash) only when it changed; 0 = changed
dnsf_servers_write() {
    [ -f "$DNSF_OWN" ] || { [ -f "$DNSF_SERVERS" ] || return 1; cp "$DNSF_SERVERS" "$DNSF_OWN"; }   # file of an older version
    dsw_b=$(cat "$DNSF_BASEF" 2>/dev/null)
    { [ -n "$dsw_b" ] && grep -E '^(server|rev-server)=' "$dsw_b" 2>/dev/null; cat "$DNSF_OWN"; } > /tmp/asnmanager-dnsf.srv
    if cmp -s /tmp/asnmanager-dnsf.srv "$DNSF_SERVERS"; then rm -f /tmp/asnmanager-dnsf.srv; return 1; fi
    cp /tmp/asnmanager-dnsf.srv "$DNSF_SERVERS"; rm -f /tmp/asnmanager-dnsf.srv
    return 0
}
# called by dnsmasq.postconf with the dnsmasq configuration (dnsmasqconf <file>)
cli_dnsmasq_conf() {
    dc_c=$1; [ -f "$dc_c" ] || return 0
    agh_ipset_guard
    # AdGuard Home holds port 53, but its start script left "port=553" out (its hand-off marker was missing): dnsmasq
    # would want port 53 too and stop at once ("Address already in use") - no DNS, no DHCP, and the start script
    # restarts everything again every minute. While AdGuard Home itself has port 53, dnsmasq can only use 553.
    if ! grep -q '^port=' "$dc_c" && netstat -lnup 2>/dev/null | awk '{ n = split($4, q, ":"); if (q[n] == "53" && $NF ~ /AdGuardHome/) f = 1 } END { exit !f }'; then
        # the same lines its start script writes: with a port other than 53 dnsmasq no longer gives itself out as
        # DNS server by DHCP (option 6) - without the dhcp-option line the devices get no DNS server at all
        dc_ip=$(nvram get lan_ipaddr)
        grep -q '^dhcp-option=lan,6[,[:space:]]' "$dc_c" || [ -z "$dc_ip" ] || echo "dhcp-option=lan,6,$dc_ip" >> "$dc_c"
        grep -q '^add-mac' "$dc_c" || echo "add-mac" >> "$dc_c"
        echo "port=553" >> "$dc_c"
        logger -t ASNmanager "dnsmasq: AdGuard Home holds port 53 but the dnsmasq configuration had no port line (hand-off of its start script missing) - port=553 and DNS server $dc_ip for DHCP added, so dnsmasq can start and the devices get DNS"
    fi
    sed -n 's/^servers-file=//p' "$dc_c" | grep -vxF "$DNSF_SERVERS" | tail -n 1 > "$DNSF_BASEF"
    sm_on && return 0
    { dnsf_on && [ -f "$DNSF_SERVERS" ]; } || return 0
    sed -i '/^servers-file=/d' "$dc_c"
    echo "servers-file=$DNSF_SERVERS" >> "$dc_c"
    dnsf_servers_write
    return 0
}
# our line has to be the last one of dnsmasq.postconf (after unbound_manager, AdGuard Home, ...)
dp_hook_sync() {
    [ -f "$SCRIPT_PATH" ] || return 0
    dp_l="$SCRIPT_PATH dnsmasqconf \"\$1\" # ${DP_HOOK}"
    [ "$(tail -n 1 "$DNSMASQ_POSTCONF" 2>/dev/null)" = "$dp_l" ] && return 0
    ensure_script "$DNSMASQ_POSTCONF"
    sed -i "/# ${DP_HOOK}\$/d" "$DNSMASQ_POSTCONF"
    echo "$dp_l" >> "$DNSMASQ_POSTCONF"
    # dnsmasq runs with the old configuration until it starts again
    if dnsf_on && ! sm_on && ! grep -qxF "servers-file=$DNSF_SERVERS" /etc/dnsmasq.conf 2>/dev/null; then
        logger -t ASNmanager "DNS follows the route: dnsmasq did not read the servers file of ASN Manager - dnsmasq restarted"
        dnsmasq_restart
    fi
}

# our block in dnsmasq.conf.add: "servers-file=..." while on; dnsmasq restarts only when the block changed
dnsf_conf_write() {
    dw_new=/tmp/asnmanager-dnsf.add
    : > "$dw_new.l"; ! sm_on && dnsf_on && [ -f "$DNSF_SERVERS" ] && printf 'servers-file=%s\n' "$DNSF_SERVERS" > "$dw_new.l"
    dm_block "$DNSF_BEGIN" "$DNSF_END" "$dw_new.l" > "$dw_new"; rm -f "$dw_new.l"
    if [ -f "$DNSMASQ_ADD" ]; then dw_cur="$DNSMASQ_ADD"; else dw_cur=/dev/null; fi
    if cmp -s "$dw_new" "$dw_cur"; then rm -f "$dw_new"; return 1; fi
    if [ -s "$dw_new" ]; then mkdir -p "$(dirname "$DNSMASQ_ADD")" && cp "$dw_new" "$DNSMASQ_ADD"; else rm -f "$DNSMASQ_ADD"; fi
    rm -f "$dw_new"
    dnsmasq_restart
    logger -t ASNmanager "DNS follows the route: dnsmasq configuration changed, dnsmasq restarted"
    return 0
}

# builds the names per target, the servers file and the rules
# one sync at a time (the VPN Director hook, the 5-minute check and the user may start one at the same moment - two of
# them would both restart AdGuard Home); a second one waits for the first and then runs with the new state
DNSF_LOCK=/tmp/asnmanager-dnsf.lock
dnsf_sync() {
    # several settings in a row (restore): one sync at the end instead of one per setting (each one may restart
    # dnsmasq / AdGuard Home)
    if [ "$DNSF_DEFER" = "1" ]; then : > /tmp/asnmanager-dnsf.deferred; return 0; fi
    dsl_i=0
    while ! mkdir "$DNSF_LOCK" 2>/dev/null; do
        dsl_p=$(cat "$DNSF_LOCK/pid" 2>/dev/null)
        if [ -n "$dsl_p" ] && ! kill -0 "$dsl_p" 2>/dev/null; then rm -rf "$DNSF_LOCK"; continue; fi   # left by a killed run
        [ $dsl_i -ge 400 ] && { echo "Another DNS sync is still running."; return 1; }
        sleep 1; dsl_i=$((dsl_i + 1))
    done
    echo $$ > "$DNSF_LOCK/pid"
    dnsf_sync_run; dsl_r=$?
    rm -rf "$DNSF_LOCK"
    return $dsl_r
}
dnsf_sync_run() {
    if sm_on || { ! dnsf_on && ! dnsd_on; }; then dnsf_clear; agh_present && grep -qE "^ +(- )?$DNSD_OURS" "$(agh_yaml)" 2>/dev/null && dnsd_apply "" ""; return 0; fi
    set -- $(dnsf_base); ds_mode=$1; ds_base=$2
    ds_tmp=/tmp/asnmanager-dnsf.$$; mkdir -p "$ds_tmp"
    # 1) which set routes to which target: marking rules for all devices (no "-s")
    : > "$ds_tmp/sets"
    iptables -t mangle -S PREROUTING 2>/dev/null | grep -- '--match-set ' | grep -v -- ' -s ' |
        sed -n 's/.*--match-set \([^ ]*\) dst.*--set-[x]*mark \(0x[0-9a-f]*\)\/.*/\1 \2/p' | sort -u |
        while read -r ds_set ds_mark; do
            for ds_t in $VALID_DESTS; do
                [ "$(get_target_info "$ds_t" | cut -d' ' -f2)" = "$ds_mark" ] && { echo "$ds_set $ds_t" >> "$ds_tmp/sets"; break; }
            done
        done
    # 2) members of those sets: "prefix target"
    : > "$ds_tmp/nets"
    while read -r ds_set ds_t; do
        ipset list "$ds_set" 2>/dev/null | awk -v t="$ds_t" 'm && $1 ~ /^[0-9]/ { print $1, t } /^Members:/ { m = 1 }' >> "$ds_tmp/nets"
    done < "$ds_tmp/sets"
    # 3) learned names (lookup log) whose addresses lie in exactly one target; newest first
    : > "$ds_tmp/learned"
    if [ -s "$TS_RT/sg_dns.txt" ] && [ -s "$ds_tmp/nets" ]; then
        awk -v max="$DNSF_MAX" '
            function ipn(s,   a) { split(s, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
            FNR == NR {
                n = split($1, p, "/"); len = (n > 1) ? p[2] + 0 : 32
                v = ipn(p[1]); m = 2 ^ (32 - len); k = len "/" sprintf("%.0f", int(v / m) * m)
                if (k in net) { if (net[k] != $2) net[k] = "*" } else net[k] = $2
                L[len] = 1; next
            }
            {
                v = ipn($1); t = ""
                # longest prefix first would be exact, but one target per address is all that is needed
                for (len in L) { m = 2 ^ (32 - len); k = len "/" sprintf("%.0f", int(v / m) * m); if (k in net) { t = net[k]; break } }
                if (t == "") next
                c = split($2, nm, ",")
                for (i = 1; i <= c; i++) {
                    x = nm[i]; if (x !~ /^[a-z0-9_.-]+\.[a-z0-9-]+$/) continue
                    if (!(x in dest)) { dest[x] = t; ts[x] = $3; order[++no] = x }
                    else if (dest[x] != t) dest[x] = "*"
                    if ($3 > ts[x]) ts[x] = $3
                }
            }
            END { for (i = 1; i <= no; i++) { x = order[i]; if (dest[x] != "*") print ts[x] "\t" x "\t" dest[x] } }' "$ds_tmp/nets" "$TS_RT/sg_dns.txt" |
            sort -t "$(printf '\t')" -k1,1nr | head -n "$DNSF_MAX" | cut -f2- > "$ds_tmp/learned"
    fi
    # 4) domain entries for all devices: "name target"
    awk -F: '$4 == "dom" && $3 == "" && $1 ~ /^C[0-9]+$/ { print $5 "\t" $2 }' "$CUSTOM_FILE" 2>/dev/null > "$ds_tmp/doms"
    # 4b) domain entries for single devices (only DNS per device can give them their own DNS): "name target ip,ip"
    : > "$ds_tmp/ddoms"
    dnsd_on && awk -F: '$4 == "dom" && $3 != "" && $1 ~ /^C[0-9]+$/ { print $5 "\t" $2 "\t" $3 }' "$CUSTOM_FILE" 2>/dev/null > "$ds_tmp/ddoms"
    # 4c) failover: a target that is down and whose traffic goes via another one (failover of ASN Manager) is looked up
    #     through the DNS of that one: "target active" (its own servers stay blocked; "BLOCK" keeps them blocked)
    fo_active_map > "$ds_tmp/act"
    # 5) DNS servers per target (none for the target the normal DNS uses); a server may serve one target only and,
    #    for a VPN, must not be one dnsmasq / the router use anyway (their lookups would follow it)
    ds_used=" $(dnsf_upstreams)"; : > "$ds_tmp/srv"; : > "$ds_tmp/srcs"
    # without "DNS follows the route" only the device part runs: no names, but DNS servers for the device targets
    dnsf_on || { : > "$ds_tmp/doms"; : > "$ds_tmp/learned"; }
    for ds_t in $( { cut -f2 "$ds_tmp/doms" "$ds_tmp/learned" "$ds_tmp/ddoms"; dnsd_on && dnsd_targets "$ds_base"; awk '$2 != "BLOCK" { print $2 }' "$ds_tmp/act"; } | sort -u); do
        [ "$ds_t" = "$ds_base" ] && continue
        echo " $VALID_DESTS " | grep -q " $ds_t " || continue
        ds_s=$(dnsf_servers_of "$ds_t"); ds_ok=1
        # where the servers come from: own (dns_follow.conf), router (WAN / VPN client settings), auto (free public ones)
        ds_src=router; grep -q "^$ds_t=" "$DNSF_CONF" 2>/dev/null && ds_src=own
        for ds_ip in $(echo "$ds_s" | tr ',' ' '); do
            # the same own server on several VPN lines: each gets a stand-in address (5c)
            if [ "$ds_src" = own ] && case "$ds_t" in OVPN*|WGC*) true ;; *) false ;; esac; then
                grep -E "^(WAN[0-9]*) " "$ds_tmp/srv" | grep -q " $ds_ip\$\| $ds_ip " && ds_ok=0
            else
                grep -q " $ds_ip\$\| $ds_ip " "$ds_tmp/srv" && ds_ok=0
            fi
            case "$ds_t" in WAN*) ;; *) case "$ds_used " in *" $ds_ip "*) ds_ok=0 ;; esac ;; esac
        done
        if [ -z "$ds_s" ] || [ $ds_ok -eq 0 ]; then
            ds_s=""
            for ds_p in $DNSF_POOL; do
                ds_ok=1
                for ds_ip in $(echo "$ds_p" | tr ',' ' '); do
                    grep -q " $ds_ip\$\| $ds_ip " "$ds_tmp/srv" && ds_ok=0
                    case "$ds_used " in *" $ds_ip "*) ds_ok=0 ;; esac
                done
                [ $ds_ok -eq 1 ] && { ds_s=$ds_p; break; }
            done
            ds_src=auto
        fi
        [ -n "$ds_s" ] && { echo "$ds_t $(echo "$ds_s" | tr ',' ' ')" >> "$ds_tmp/srv"; echo "$ds_t $ds_src" >> "$ds_tmp/srcs"; }
    done
    # 5c) stand-in addresses for a server on more than one VPN line: srv_v (used for dnsmasq, AdGuard Home and the
    #     rules) and vmap "stand-in real target"; srv keeps the real ones (status)
    : > "$ds_tmp/vmap"
    awk -v vnet="$DNSF_VNET" -v vmapf="$ds_tmp/vmap" '
        { line[NR] = $0; if ($1 ~ /^(OVPN|WGC)[1-5]$/) for (i = 2; i <= NF; i++) c[$i]++ }
        END { for (r = 1; r <= NR; r++) { n = split(line[r], a, " "); t = a[1]; o = t
                for (i = 2; i <= n; i++) { ip = a[i]
                    if (t ~ /^(OVPN|WGC)[1-5]$/ && c[ip] > 1) {
                        k = (t ~ /^WGC/ ? 10 : 0) + substr(t, length(t)) + (i - 2) * 20; v = vnet "." k
                        print v, ip, t > vmapf; ip = v }
                    o = o " " ip }
                print o } }' "$ds_tmp/srv" > "$ds_tmp/srv_v"
    # 5a) is the normal DNS encrypted? tunnel = a VPN carries it, fw = DNS over TLS of the firmware, ub = Unbound asks the
    #     name servers itself over WAN (not encrypted), plain = dnsmasq asks the WAN DNS without encryption
    ds_btls=""
    if dnsf_tls_on; then
        case "$ds_base" in
            WAN*) if [ "$ds_mode" = "unbound" ]; then ds_btls=ub
                  elif [ "$ds_mode" = "dnscrypt" ]; then ds_btls=dc; fw_dot_on && ds_btls=dcfw
                  elif fw_dot_on; then ds_btls=fw; else ds_btls=plain; fi ;;
            *)    ds_btls=tunnel ;;
        esac
    fi
    # 5b) encrypted: WAN targets whose servers all have a TLS name; with Unbound their names go to Unbound (DNS over
    #     TLS, port 853 - routed by the same rules), AdGuard Home gets tls://name
    : > "$ds_tmp/tlst"; cp "$ds_tmp/srv_v" "$ds_tmp/srv_agh"; ds_tls=""
    if dnsf_tls_on; then
        while read -r ds_t ds_ips; do
            case "$ds_t" in WAN*) ;; *) continue ;; esac
            ds_ub=""; ds_ag=""; ds_ok=1
            for ds_ip in $ds_ips; do
                ds_n=$(dnsf_tls_name "$ds_ip"); [ -n "$ds_n" ] || { ds_ok=0; break; }
                ds_ub="$ds_ub $ds_ip@853#$ds_n"; case " $ds_ag " in *" tls://$ds_n "*) ;; *) ds_ag="$ds_ag tls://$ds_n" ;; esac
            done
            [ $ds_ok -eq 1 ] || { ds_tls="$ds_tls $ds_t:unknown"; continue; }
            awk -v t="$ds_t" -v a="$ds_ag" '$1 == t { print t a; next } { print }' "$ds_tmp/srv_agh" > "$ds_tmp/sa2" && mv -f "$ds_tmp/sa2" "$ds_tmp/srv_agh"
            if [ "$ds_mode" = "unbound" ] && ubc_ok; then echo "$ds_t$ds_ub" >> "$ds_tmp/tlst"; ds_tls="$ds_tls $ds_t:on"
            elif [ "$ds_mode" = "unbound" ]; then ds_tls="$ds_tls $ds_t:noubc"
            elif fw_dot_on; then ds_tls="$ds_tls $ds_t:nofw"
            else ds_tls="$ds_tls $ds_t:agh"; fi
        done < "$ds_tmp/srv"
    fi
    # 6) servers file: domain entries win over learned names; a learned name of the normal target below a domain
    #    of another target gets "#" (= the normal servers); names of an encrypted WAN target go to Unbound instead
    : > "$ds_tmp/ubf"
    awk -F'\t' -v base="$ds_base" -v srvf="$ds_tmp/srv_v" -v sf="$ds_tmp/servers" -v stf="$ds_tmp/state" -v tlsf="$ds_tmp/tlst" -v ubf="$ds_tmp/ubf" -v actf="$ds_tmp/act" '
        BEGIN { while ((getline l < srvf) > 0) { n = split(l, a, " "); s[a[1]] = l }
                while ((getline l < actf) > 0) { split(l, a, " "); if (a[2] != "BLOCK") act[a[1]] = a[2] }
                while ((getline l < tlsf) > 0) { t = l; sub(/ .*/, "", t); u = l; sub(/^[^ ]* /, "", u); tls[t] = u } }
        function covered(x,   y) { y = x; while (1) { if (y in dom) return dom[y]; if (index(y, ".") == 0) return ""; sub(/^[^.]*\./, "", y) } }
        FILENAME == ARGV[1] { dom[$1] = $2; next }
        { if (!($1 in dom) && !($1 in lr)) lr[$1] = $2 }
        END {
            for (x in dom) put(x, dom[x], "d")
            for (x in lr) { c = covered(x); if (c == lr[x]) continue; if (c == "" && lr[x] == base) continue; put(x, lr[x], "l") }
            for (t in cnt) printf "%s %d %d\n", t, cnt[t, "d"], cnt[t, "l"] > stf
        }
        function put(x, t, k,   n, a, i, e) {
            if (t == base) { print "server=/" x "/#" > sf; return }
            e = t; if ((t in act) && (act[t] == base || (act[t] in s))) e = act[t]        # failover: DNS of the line in use
            if (e == base) { print "server=/" x "/#" > sf; cnt[t]++; cnt[t, k]++; return }
            if (!(e in s)) return
            if (e in tls) print x "\t" tls[e] > ubf
            else { n = split(s[e], a, " "); for (i = 2; i <= n; i++) print "server=/" x "/" a[i] > sf }
            cnt[t]++; cnt[t, k]++
        }' "$ds_tmp/doms" "$ds_tmp/learned"
    touch "$ds_tmp/servers" "$ds_tmp/state" "$ds_tmp/ubf"
    # 7) rules: router lookups to the DNS server of a target go through its table; a VPN that is down blocks them (no leak over WAN)
    : > "$ds_tmp/rules"
    while read -r ds_t ds_ips; do
        ds_tab=$(get_target_info "$ds_t" | cut -d' ' -f1)
        case "$ds_t" in OVPN*|WGC*)
            ds_dev=$(get_ifname "$ds_t")
            if [ -n "$ds_dev" ] && check_iface_up "$ds_t" >/dev/null 2>&1 && ! ip route show table "$ds_tab" 2>/dev/null | grep -q '^default'; then
                ip route add default dev "$ds_dev" table "$ds_tab" 2>/dev/null
            fi ;;
        esac
        for ds_ip in $ds_ips; do
            echo "$ds_ip $ds_tab" >> "$ds_tmp/rules"
            case "$ds_t" in WAN*) ;; *) echo "$ds_ip unreachable" >> "$ds_tmp/rules" ;; esac
        done
    done < "$ds_tmp/srv_v"
    # stand-in addresses: after the rewrite the lookup goes to the real address with the mark of its line
    while read -r ds_v ds_r ds_t; do
        ds_tab=$(get_target_info "$ds_t" | cut -d' ' -f1); ds_m=$(get_target_info "$ds_t" | cut -d' ' -f2)
        echo "m:$ds_m $ds_r $ds_tab" >> "$ds_tmp/rules"; echo "m:$ds_m $ds_r unreachable" >> "$ds_tmp/rules"
    done < "$ds_tmp/vmap"
    ds_nrules=$(ip rule show 2>/dev/null | grep -c "^${DNSF_PRIO}:\|^$((DNSF_PRIO + 1)):\|^${DNSF_VPRIO}:\|^$((DNSF_VPRIO + 1)):")
    if ! cmp -s "$ds_tmp/rules" "$DNSF_RULES" || [ "$ds_nrules" -ne "$(wc -l < "$ds_tmp/rules")" ]; then
        dnsf_rules_apply "$ds_tmp/rules"
    fi
    cmp -s "$ds_tmp/rules" "$DNSF_RULES_BOOT" 2>/dev/null || { mkdir -p "$ADDON_DIR"; cp "$ds_tmp/rules" "$DNSF_RULES_BOOT"; }
    dnsf_vnat "$ds_tmp/vmap"
    # 8) servers file: written (flash) only when it changed; dnsmasq reads it again on SIGHUP
    dnsf_on || : > "$ds_tmp/servers"
    ds_changed=0
    cmp -s "$ds_tmp/servers" "$DNSF_OWN" || cp "$ds_tmp/servers" "$DNSF_OWN"
    dnsf_servers_write && ds_changed=1
    if ! dnsf_conf_write && [ $ds_changed -eq 1 ]; then killall -HUP dnsmasq 2>/dev/null; fi
    if [ -s "$ds_tmp/ubf" ] || [ -s "$DNSF_UBSTATE" ]; then dnsf_ub_sync "$ds_tmp/ubf"; fi
    # 10) last: AdGuard Home clients per device (or their removal) - its restart also restarts dnsmasq, nothing else may run then
    if dnsd_on || [ -f "$DNSD_SUM" ] || grep -qE "^ +(- )?$DNSD_OURS" "$(agh_yaml)" 2>/dev/null; then agh_present && dnsd_apply "$ds_tmp/srv_agh" "$ds_base" "$ds_tmp/ddoms" "$ds_tmp/act"; fi
    { echo "mode=$ds_mode"; echo "base=$ds_base"; echo "names=$(wc -l < "$ds_tmp/learned")"; echo "tls=$(echo $ds_tls)"; echo "btls=$ds_btls"
      while read -r ds_t ds_ips; do echo "srv $ds_t $ds_ips"; done < "$ds_tmp/srv"
      sed 's/^/cnt /' "$ds_tmp/state"; sed 's/^/src /' "$ds_tmp/srcs"; sed 's/^/act /' "$ds_tmp/act"; sed 's/^/vip /' "$ds_tmp/vmap"
      cut -f2 "$ds_tmp/ddoms" | sort | uniq -c | awk '{ print "ddom", $2, $1 }' 
      if dnsd_on; then dnsd_groups | awk '{ n[$1]++ } END { for (t in n) print "dev", t, n[t] }'; echo "lan $(dnsd_lan)"; fi
      [ -s "$DNSD_ERR" ] && echo "derr $(head -n 1 "$DNSD_ERR")"; } > "$DNSF_STATE"
    rm -rf "$ds_tmp"
    return 0
}

dnsf_status() {
    if ! dnsf_on && ! dnsd_on; then echo "DNS follows the route: off, DNS per device: off   (dnsfollow on|off|sync|status, dnsdevice on|off)"; return 0; fi
    [ -f "$DNSF_STATE" ] || dnsf_sync
    echo "DNS follows the route: $(dnsf_on && echo on || echo off), DNS per device (AdGuard Home): $(dnsd_on && echo on || echo off), encrypted WAN DNS: $(dnsf_tls_on && echo on || echo off)"
    st_b=""; case "$(sed -n 's/^btls=//p' "$DNSF_STATE")" in
        tunnel) st_b=", encrypted by the VPN tunnel" ;;
        dc)     st_b=", encrypted by dnscrypt-proxy" ;;
        dcfw)   st_b=", encrypted by dnscrypt-proxy - the DNS over TLS of the firmware is on as well, one of the two is enough" ;;
        fw)     st_b=", encrypted by the firmware (DNS over TLS)" ;;
        ub)     st_b=", Unbound asks the name servers itself over WAN - NOT encrypted. Either send Unbound through a VPN (outgoing-interface + VPN Director, or the VPN option of unbound_manager) or turn on DNS over TLS forwarding in Unbound" ;;
        plain)  st_b=", NOT encrypted - turn on WAN > Internet Connection > DNS Privacy Protocol > DNS-over-TLS" ;;
    esac
    echo "  normal DNS: $(sed -n 's/^mode=//p' "$DNSF_STATE") via $(sed -n 's/^base=//p' "$DNSF_STATE") - unchanged$st_b"
    sed -n 's/^srv //p' "$DNSF_STATE" | while read -r st_t st_ips; do
        st_c=$(sed -n "s/^cnt $st_t //p" "$DNSF_STATE"); [ -n "$st_c" ] || st_c="0 0"
        st_e=""; case " $(sed -n 's/^tls=//p' "$DNSF_STATE") " in
            *" $st_t:on "*) st_e=" (encrypted, DNS over TLS via Unbound)" ;; *" $st_t:agh "*) st_e=" (encrypted for devices only - no Unbound)" ;; *" $st_t:nofw "*) st_e=" (encrypted for devices only - names: the firmware DNS over TLS would move the normal DNS too)" ;; *" $st_t:noubc "*) st_e=" (encrypted for devices only - unbound-control does not answer: $(ubc status 2>&1 | head -n 1))" ;; *" $st_t:unknown "*) st_e=" (NOT encrypted: no TLS name known for this server)" ;; esac
        echo "  $st_t: DNS $st_ips$st_e - $(echo "$st_c" | cut -d' ' -f1) domain entries, $(echo "$st_c" | cut -d' ' -f2) learned names$(st_dd=$(sed -n "s/^ddom $st_t //p" "$DNSF_STATE"); [ -n "$st_dd" ] && echo ", $st_dd for single devices")"
    done
    sed -n 's/^vip //p' "$DNSF_STATE" | while read -r st_v st_r st_t; do echo "  $st_t: $st_r is on several VPN lines - asked as $st_v (rewritten, leaves through $st_t only)"; done
    sed -n 's/^act //p' "$DNSF_STATE" | while read -r st_t st_a; do
        if [ "$st_a" = "BLOCK" ]; then echo "  FAILOVER: $st_t is down and blocked - its lookups stay blocked"
        else echo "  FAILOVER: $st_t is down - its names and devices are looked up through the DNS of $st_a"; fi
    done
    echo "  rules: $(ip rule show 2>/dev/null | grep -c "^${DNSF_PRIO}:\|^$((DNSF_PRIO + 1)):\|^${DNSF_VPRIO}:\|^$((DNSF_VPRIO + 1)):") (prio $DNSF_PRIO/$((DNSF_PRIO + 1))$([ -s "$DNSF_VMAP" ] && echo ", stand-ins $DNSF_VPRIO/$((DNSF_VPRIO + 1))")), servers file: $(grep -c . "$DNSF_OWN" 2>/dev/null || echo 0) lines"
    if dnsf_on && ! sm_on; then
        if grep -qxF "servers-file=$DNSF_SERVERS" /etc/dnsmasq.conf 2>/dev/null; then
            st_bf=$(cat "$DNSF_BASEF" 2>/dev/null)
            echo "  dnsmasq reads the servers file: yes$([ -n "$st_bf" ] && echo " (with the servers of $st_bf)")"
        else
            echo "  dnsmasq reads the servers file: NO - another script took the line out; the routing check puts it back (or: service restart_dnsmasq)"
        fi
    fi
    if dnsd_on; then
        sed -n 's/^dev //p' "$DNSF_STATE" | while read -r st_t st_n; do echo "  devices on $st_t (VPN Director): $st_n"; done
        echo "  other devices ($(sed -n 's/^lan //p' "$DNSF_STATE")): WAN1"
        echo "  AdGuard Home clients: $(grep -cE "^ +(- )?$DNSD_OURS" "$(agh_yaml)" 2>/dev/null), cache of the clients with their own DNS: $(dnsd_cache_mb | sed 's/^0$/off (dnsdevice cache <MB>)/;s/^[1-9][0-9]*$/& MB each/')"
    fi
    sed -n 's/^derr /  ERROR: /p' "$DNSF_STATE"
}
# for data.js: ,"dnsf":{...}
dnsf_json() {
    printf ',"dnsf":{"on":%d,"dev":%d,"agh":%d,"tls":%d,"tlsst":"%s"' "$(dnsf_on && echo 1 || echo 0)" "$(dnsd_on && echo 1 || echo 0)" "$(agh_present && echo 1 || echo 0)" "$(dnsf_tls_on && echo 1 || echo 0)" "$(sed -n 's/^tls=//p' "$DNSF_STATE" 2>/dev/null) base:$(sed -n 's/^btls=//p' "$DNSF_STATE" 2>/dev/null)"
    printf ',"dcache":%d' "$(dnsd_cache_mb)"
    printf ',"aghlogin":%d,"aghrefused":%d,"aghapi":"%s"' "$([ -s "$AGH_AUTH" ] && echo 1 || echo 0)" "$([ -s "$AGH_AUTH.refused" ] && echo 1 || echo 0)" "$(head -n 1 "$AGH_API_ST" 2>/dev/null | tr -d '"\\' | cut -c1-200)"
    if [ -f "$DNSF_STATE" ]; then
        printf ',"lan":"%s","derr":"%s","devs":{' "$(sed -n 's/^lan //p' "$DNSF_STATE")" "$(sed -n 's/^derr //p' "$DNSF_STATE" | tr -d '"\\')"
        sed -n 's/^dev //p' "$DNSF_STATE" | awk '{ printf "%s\"%s\":%d", (NR > 1 ? "," : ""), $1, $2 }'
        printf '}'
    fi
    if { dnsf_on || dnsd_on; } && [ -f "$DNSF_STATE" ]; then
        printf ',"mode":"%s","base":"%s","list":[' "$(sed -n 's/^mode=//p' "$DNSF_STATE")" "$(sed -n 's/^base=//p' "$DNSF_STATE")"
        awk '/^srv / { t = $2; d = ""; for (i = 3; i <= NF; i++) d = d (d == "" ? "" : " ") $i; s[t] = d; o[++n] = t }
             /^cnt / { cd[$2] = $3; cl[$2] = $4 }
             /^src / { sr[$2] = $3 }
             /^ddom / { dd[$2] = $3 }
             /^act / { fo[$2] = $3 }
             END { for (i = 1; i <= n; i++) printf "%s{\"t\":\"%s\",\"dns\":\"%s\",\"d\":%d,\"l\":%d,\"dd\":%d,\"src\":\"%s\",\"fo\":\"%s\"}", (i > 1 ? "," : ""), o[i], s[o[i]], cd[o[i]], cl[o[i]], dd[o[i]], sr[o[i]], fo[o[i]] }' "$DNSF_STATE"
        printf ']'
    fi
    printf '}'
}

# ---------- DNS per device (AdGuard Home) ----------
# Every device gets the DNS of the target the VPN Director sends it to: AdGuard Home (the only one that still sees the
# device) gets one persistent client per device, "<device name> (ASNM <target>)", with own upstreams - local names and the domains of ASN Manager
# still go to dnsmasq (learning, "DNS follows the route"), the rest to the DNS server of the target (routed by the
# rules of "DNS follows the route"). Devices not in the VPN Director use WAN. AdGuard Home is restarted only when
# the result changed; a backup of its configuration is kept and restored when it does not start again.
DNSD_FLAG="$ADDON_DIR/dns_device"
DNSD_SUM="$ADDON_DIR/dns_device.sum"
DNSD_BAK="$ADDON_DIR/AdGuardHome.yaml.asnm-bak"
DNSD_ERR=/tmp/asnmanager-dnsd.err
AGH_INIT=/opt/etc/init.d/S99AdGuardHome
VPND_FILE=/jffs/openvpn/vpndirector_rulelist
DNSD_NAMES="$ADDON_DIR/dns_device.names"
DNSD_CACHE="$ADDON_DIR/dns_device.cache"         # MB of AdGuard Home cache per client with own upstreams (none = off)
# our clients in AdGuardHome.yaml: "<name> (ASNM <target>)" (before 3.9.20 test 2: "ASNM <target>")
DNSD_OURS='name: .?(ASNM |.*[(]ASNM [A-Za-z0-9]+[)].?[[:space:]]*$)'

dnsd_on() { [ -f "$DNSD_FLAG" ]; }
# clients with their own upstreams do not use the global cache of AdGuard Home; each can get its own (MB, 0 = off)
dnsd_cache_mb() { dcm_v=$(cat "$DNSD_CACHE" 2>/dev/null); case "$dcm_v" in [1-9]|[1-5][0-9]|6[0-4]) echo "$dcm_v" ;; *) echo 0 ;; esac; }
dnsd_cache_set() {
    dcs_old=$(dnsd_cache_mb)
    case "$1" in
        off|0)                 rm -f "$DNSD_CACHE" ;;
        [1-9]|[1-5][0-9]|6[0-4]) mkdir -p "$ADDON_DIR"; echo "$1" > "$DNSD_CACHE" ;;
        *) echo "Usage: dnsdevice cache off | <MB 1-64>   (now: $(dnsd_cache_mb | sed 's/^0$/off/;s/^[1-9][0-9]*$/& MB/'))"; return 1 ;;
    esac
    { dnsf_on || dnsd_on; } && dnsf_sync >/dev/null 2>&1
    # AdGuard Home takes the new cache of a client over its API but builds it only when it starts
    if dnsd_on && [ "$dcs_old" != "$(dnsd_cache_mb)" ] && [ -x "$AGH_INIT" ] && pidof AdGuardHome >/dev/null 2>&1; then
        "$AGH_INIT" restart >/dev/null 2>&1
        logger -t ASNmanager "DNS per device: cache of the device clients $(dnsd_cache_mb) MB - AdGuard Home restarted to build it"
    fi
    if [ "$(dnsd_cache_mb)" = "0" ]; then echo "Cache of the device clients: off."; else echo "Cache of the device clients: $(dnsd_cache_mb) MB each."; fi
    return 0
}
agh_yaml() { for ay in $DNS_AGH_YAML; do [ -r "$ay" ] && { echo "$ay"; return 0; }; done; return 1; }
# The installer of AdGuard Home copies the ipset= lines of dnsmasq into an ipset file of AdGuard Home (and can put an
# older copy back). AdGuard Home does not start when a set named there is missing ("unknown ipset"). So a domain set
# AdGuard Home still names is never destroyed (only emptied), and a missing one is created empty.
agh_ipset_names() {
    ain_y=$(agh_yaml) || return 0
    ain_f=$(sed -n 's/^ *ipset_file: *//p' "$ain_y" | head -n 1 | tr -d "'\"")
    { [ -n "$ain_f" ] && cat "$ain_f" 2>/dev/null; awk '/^ *ipset:/ { f = 1; print; next } f && /^ *- / { print; next } { f = 0 }' "$ain_y"; } |
        grep -o 'ASN[CD]_[A-Za-z0-9_]*' | sort -u
}
# The installer of AdGuard Home can put back an older copy of its ipset file at any dnsmasq start - a set that is gone
# by then stops AdGuard Home. So domain sets (ASNC_ / ASND_) are only emptied, never destroyed; an empty set costs
# nothing and is gone after the next reboot.
asnm_set_drop() {
    case "$1" in
        ASNC_*|ASND_*) ipset flush "$1" 2>/dev/null ;;
        *)             ipset destroy "$1" 2>/dev/null ;;
    esac
}
agh_ipset_guard() {
    aig_have=$(ipset list -n 2>/dev/null)
    for aig_s in $(agh_ipset_names); do
        echo "$aig_have" | grep -qx "$aig_s" && continue
        case "$aig_s" in
            ASNC_*) ipset create "$aig_s" hash:net family inet hashsize 64 maxelem 1024 2>/dev/null ;;
            ASND_*) ipset create "$aig_s" hash:ip family inet hashsize 1024 maxelem 262144 timeout "$CU_TIMEOUT" 2>/dev/null ;;
        esac && logger -t ASNmanager "AdGuard Home names the set $aig_s that no longer exists - created empty, so AdGuard Home can start"
    done
    return 0
}
agh_present() { agh_yaml >/dev/null && [ -x "$AGH_INIT" ]; }
agh_up() { pidof AdGuardHome >/dev/null 2>&1 && netstat -lnu 2>/dev/null | grep -qE '[:.]53[[:space:]]'; }
# the start script of AdGuard Home works in steps through the router service (stop and start run for up to a minute,
# dnsmasq is moved in between): wait until it is really done before going on
# its steps end with a line in the system log ("action=stop_adguardhome ... result=completed"); an installer without
# those lines: wait until the state stays the same for 20 seconds
AGH_LOG=/tmp/syslog.log
# the start script of AdGuard Home is busy or stuck: an action holds its lock, more than one monitor runs, or the
# DNS hand-off marker is left while AdGuard Home does not run (a stop that failed) - then ASN Manager does not touch it
AGH_LOCK=/tmp/AdGuardHome-service-lock/action
AGH_HANDOFF=/tmp/AdGuardHome.dns-handoff/active
agh_monitors() { ps w 2>/dev/null | grep -c '[S]99AdGuardHome monitor-start'; }
agh_busy() {
    [ -d "$AGH_LOCK" ] && return 0
    [ "$(agh_monitors)" -gt 1 ] && return 0
    [ -e "$AGH_HANDOFF" ] && ! pidof AdGuardHome >/dev/null 2>&1 && return 0
    return 1
}
agh_stuck_msg() {
    echo "AdGuard Home's start script is busy or stuck (lock $AGH_LOCK, $(agh_monitors) monitor(s), hand-off marker $( [ -e "$AGH_HANDOFF" ] && echo present || echo none )) - ASN Manager changed nothing and tries again later. If AdGuard Home does not run: kill the S99AdGuardHome monitor-start processes (kill -9), rm -rf /tmp/AdGuardHome.dns-handoff /tmp/AdGuardHome-start-traps.* $AGH_LOCK, then /opt/etc/init.d/S99AdGuardHome start - or reboot the router."
}
agh_log_n() { an=$(grep -cE "$1" "$AGH_LOG" 2>/dev/null); echo "${an:-0}"; }
# AdGuard Home may be restarting by itself right now (its installer does that after a dnsmasq restart, e.g. after
# "apply"): wait until it runs, answers and its start script has written nothing for 10 seconds
agh_settle() {
    ase_i=0; ase_q=0; ase_l=$(agh_log_n 'S99AdGuardHome')
    while [ $ase_i -lt 180 ]; do
        sleep 2; ase_i=$((ase_i + 2))
        ase_n=$(agh_log_n 'S99AdGuardHome')
        if [ "$ase_n" = "$ase_l" ] && ! agh_busy && agh_up && nslookup router.asus.com 127.0.0.1 >/dev/null 2>&1; then
            ase_q=$((ase_q + 2)); [ $ase_q -ge 10 ] && return 0
        else ase_q=0; fi
        ase_l=$ase_n
    done
    return 1
}

# ---------- dnsmasq restart with AdGuard Home installed ----------
# The installer of AdGuard Home restarts AdGuard Home by itself about a second after every dnsmasq restart (it copies the ipset= lines).
# Two service requests within that second can collide: AdGuard Home was stopped, its start never came, a "monitor-start" process
# and its lock stay behind and DNS runs without AdGuard Home. After OUR dnsmasq restart a watcher (in the background, one at a time)
# checks that AdGuard Home comes back; if it is not running and its start script has been silent for 90 seconds it cleans up
# (the steps of "kill the monitor-start processes, remove the hand-off and the lock, start") once and writes it to the system log.
AGH_GUARD_PID=/tmp/asnmanager-aghguard.pid
agh_unstick() {
    logger -t ASNmanager "AdGuard Home: not running and its start script has been silent for ${AGH_GUARD_SILENT:-90}s after the dnsmasq restart - removing what it left behind (start monitor, hand-off, lock) and starting it"
    for au_p in $(ps w 2>/dev/null | grep '[S]99AdGuardHome monitor-start' | awk '{ print $1 }'); do kill -9 "$au_p" 2>/dev/null; done
    rm -rf /tmp/AdGuardHome.dns-handoff /tmp/AdGuardHome-start-traps.* "$AGH_LOCK"
    "$AGH_INIT" start >/dev/null 2>&1
    au_i=0
    while [ $au_i -lt 120 ]; do
        sleep 3; au_i=$((au_i + 3))
        if pidof AdGuardHome >/dev/null 2>&1 && ! agh_busy && agh_up; then
            logger -t ASNmanager "AdGuard Home: running again (clean-up done, $au_i seconds)"; return 0
        fi
    done
    logger -t ASNmanager "AdGuard Home: still not running after the clean-up - start it by hand (kill the monitor-start processes, then $AGH_INIT start) or restart the router"
    return 1
}
agh_guard_run() {
    sleep "${AGH_GUARD_DELAY:-15}"
    ag_i=0; ag_q=0; ag_ok=0; ag_l=$(agh_log_n 'S99AdGuardHome')
    while [ $ag_i -lt "${AGH_GUARD_MAX:-300}" ]; do
        sleep 5; ag_i=$((ag_i + 5))
        ag_n=$(agh_log_n 'S99AdGuardHome')
        if [ "$ag_n" = "$ag_l" ]; then ag_q=$((ag_q + 5)); else ag_q=0; ag_l=$ag_n; fi
        if pidof AdGuardHome >/dev/null 2>&1 && ! agh_busy && agh_up; then
            ag_ok=$((ag_ok + 1)); [ $ag_ok -ge 3 ] && return 0             # it runs and nothing is happening any more
        else ag_ok=0; fi
        if ! pidof AdGuardHome >/dev/null 2>&1 && [ $ag_q -ge "${AGH_GUARD_SILENT:-90}" ]; then agh_unstick; return $?; fi
    done
    pidof AdGuardHome >/dev/null 2>&1 || logger -t ASNmanager "AdGuard Home: not running ${AGH_GUARD_MAX:-300}s after the dnsmasq restart (its start script is still writing - ASN Manager does not wait any longer)"
    return 1
}
agh_guard_start() {
    ags_p=$(cat "$AGH_GUARD_PID" 2>/dev/null)
    [ -n "$ags_p" ] && [ -d "/proc/$ags_p" ] && return 0                   # one watcher is enough
    ( agh_guard_run ) </dev/null >/dev/null 2>&1 &
    echo $! > "$AGH_GUARD_PID"
}
# The start script of AdGuard Home needs about a minute after a dnsmasq restart (port guard, hand-off, start, checks);
# a second dnsmasq restart inside that minute makes it fail and start its own recovery - more restarts, DNS gone.
# So: during an Apply every restart is only noted and done once at the end (DNSMASQ_DEFER), and before a restart
# ASN Manager waits until that start script is quiet (no action lock, its log silent for 10 s; at most 2 minutes).
DNSMASQ_PENDING=/tmp/asnmanager-dnsmasq.pending
agh_quiet_wait() {
    [ -x "$AGH_INIT" ] || return 0
    aqw_i=0; aqw_q=0; aqw_l=$(agh_log_n 'S99AdGuardHome')
    while [ $aqw_i -lt 120 ]; do
        aqw_n=$(agh_log_n 'S99AdGuardHome')
        if [ "$aqw_n" = "$aqw_l" ] && ! agh_busy; then aqw_q=$((aqw_q + 2)); [ $aqw_q -ge 10 ] && return 0; else aqw_q=0; fi
        aqw_l=$aqw_n; sleep 2; aqw_i=$((aqw_i + 2))
    done
    logger -t ASNmanager "dnsmasq restart: the start script of AdGuard Home was still at work after 120s - restarting anyway"
    return 1
}
dnsmasq_pending_run() {
    [ -f "$DNSMASQ_PENDING" ] || return 0
    rm -f "$DNSMASQ_PENDING"
    DNSMASQ_DEFER="" dnsmasq_restart
    [ -x "$AGH_INIT" ] && agh_settle >/dev/null 2>&1
    return 0
}
# every restart of dnsmasq by ASN Manager goes through here
dnsmasq_restart() {
    if [ -n "$DNSMASQ_DEFER" ]; then : > "$DNSMASQ_PENDING"; return 0; fi
    agh_quiet_wait
    dr_up=0
    [ -x "$AGH_INIT" ] && pidof AdGuardHome >/dev/null 2>&1 && dr_up=1     # only when AdGuard Home was running
    service restart_dnsmasq >/dev/null 2>&1
    [ "$dr_up" = "1" ] && agh_guard_start
    return 0
}
agh_stop_wait() {
    asw_n0=$(agh_log_n 'action=stop_adguardhome.*result=completed')
    "$AGH_INIT" stop >/dev/null 2>&1
    asw_i=0; asw_q=0
    while [ $asw_i -lt 120 ]; do
        sleep 2; asw_i=$((asw_i + 2))
        asw_n=$(agh_log_n 'action=stop_adguardhome.*result=completed'); [ "$asw_n" -lt "$asw_n0" ] && asw_n0=0
        if pidof AdGuardHome >/dev/null 2>&1; then asw_q=0; continue; fi
        [ -d "$AGH_LOCK" ] && { asw_q=0; continue; }           # its stop is still at work
        asw_q=$((asw_q + 2))
        [ "$asw_n" -gt "$asw_n0" ] && [ $asw_q -ge 4 ] && return 0
        [ $asw_q -ge 20 ] && return 0
    done
    return 1
}
agh_start_wait() {
    asw_n0=$(agh_log_n 'action=start_adguardhome.*result=completed'); asw_f0=$(agh_log_n 'post_start_failure|Post-start hook failed')
    agh_ipset_prune
    "$AGH_INIT" start >/dev/null 2>&1
    asw_i=0; asw_q=0
    while [ $asw_i -lt 180 ]; do
        sleep 2; asw_i=$((asw_i + 2))
        asw_n=$(agh_log_n 'action=start_adguardhome.*result=completed'); [ "$asw_n" -lt "$asw_n0" ] && asw_n0=0
        asw_f=$(agh_log_n 'post_start_failure|Post-start hook failed'); [ "$asw_f" -lt "$asw_f0" ] && asw_f0=0
        [ "$asw_f" -gt "$asw_f0" ] && return 1
        if agh_up && nslookup router.asus.com 127.0.0.1 >/dev/null 2>&1; then asw_q=$((asw_q + 2)); else asw_q=0; continue; fi
        [ "$asw_n" -gt "$asw_n0" ] && [ $asw_q -ge 4 ] && return 0
        [ $asw_q -ge 20 ] && return 0
    done
    return 1
}

# ---------- AdGuard Home login: its clients are changed through its own API, without a restart ----------
# The login is kept on the router only (base64 of "user:password", readable by root only, not in backups). Without it,
# or when the API does not work, ASN Manager writes AdGuardHome.yaml and restarts AdGuard Home as before.
AGH_AUTH="$ADDON_DIR/agh_auth"
AGH_API_ST="$ADDON_DIR/agh_api.state"
# address of its web interface (http.address, older: bind_host / bind_port; https when it forces https)
agh_web() {
    aw_y=$(agh_yaml) || return 1
    awk '
        /^http:/ { s = "http"; next } /^tls:/ { s = "tls"; next } /^[a-z]/ { s = "" }
        s == "http" && /^  address:/ { v = $0; sub(/^  address: */, "", v); gsub(/["\047 ]/, "", v); addr = v }
        /^bind_host:/ { v = $0; sub(/^bind_host: */, "", v); gsub(/["\047 ]/, "", v); bh = v }
        /^bind_port:/ { v = $0; sub(/^bind_port: */, "", v); gsub(/["\047 ]/, "", v); bp = v }
        s == "tls" && /^  enabled:/ { te = ($2 == "true") }
        s == "tls" && /^  force_https:/ { fh = ($2 == "true") }
        s == "tls" && /^  port_https:/ { ph = $2 + 0 }
        END {
            if (addr == "" && bp != "") addr = (bh == "" ? "0.0.0.0" : bh) ":" bp
            if (addr == "") exit 1
            n = split(addr, a, ":"); port = a[n]; host = substr(addr, 1, length(addr) - length(port) - 1); gsub(/[][]/, "", host)
            if (host == "" || host == "0.0.0.0" || host == "::") host = "127.0.0.1"
            if (te && fh && ph > 0) print "https://" host ":" ph; else print "http://" host ":" port
        }' "$aw_y"
}
# agh_api <method> <path> [json] [output file] [auth file]: 0 = answered 2xx; AGH_HTTP = its status code
# (the login goes to curl on stdin, so it never shows up in the process list)
agh_api() {
    aa_f=${5:-$AGH_AUTH}
    [ -s "$aa_f" ] || { AGH_HTTP=nologin; return 2; }
    aa_u=$(agh_web) || { AGH_HTTP=noweb; return 3; }
    AGH_HTTP=$( { printf 'header = "Authorization: Basic %s"\n' "$(cat "$aa_f")"; [ -n "$3" ] && printf 'header = "Content-Type: application/json"\n'; } |
        if [ -n "$3" ]; then curl -sk --connect-timeout 5 -m 20 -K - -X "$1" --data-binary "$3" -o "${4:-/dev/null}" -w '%{http_code}' "$aa_u$2"
        else curl -sk --connect-timeout 5 -m 20 -K - -o "${4:-/dev/null}" -w '%{http_code}' "$aa_u$2"; fi 2>/dev/null)
    case "$AGH_HTTP" in 2??) return 0 ;; esac
    return 1
}
agh_api_why() {
    case "$AGH_HTTP" in
        401|403) echo "AdGuard Home refused the login (user name or password wrong)" ;;
        000|"")  echo "the web interface of AdGuard Home did not answer at $(agh_web 2>/dev/null)" ;;
        noweb)   echo "no address of the AdGuard Home web interface found in AdGuardHome.yaml" ;;
        nologin) echo "no login saved" ;;
        *)       echo "AdGuard Home answered HTTP $AGH_HTTP" ;;
    esac
}
agh_api_state() { printf '%s\n' "$1" > "$AGH_API_ST"; }
# agh_login <user> <password> | <base64 of user:password> (from the page) | off
agh_login() {
    case "$1" in
        off|"") rm -f "$AGH_AUTH" "$AGH_API_ST"; echo "AdGuard Home login removed - client changes restart AdGuard Home again."; return 0 ;;
    esac
    agh_present || { echo "AdGuard Home not found."; return 1; }
    if [ $# -ge 2 ]; then
        al_b=$(printf '%s:%s' "$1" "$2" | { base64 2>/dev/null || openssl base64 -A 2>/dev/null; } | tr -d '\n')
    else al_b=$1; fi
    case "$al_b" in ''|*[!A-Za-z0-9+/=]*) echo "Login not saved: invalid input."; return 1 ;; esac
    mkdir -p "$ADDON_DIR"
    ( umask 077; printf '%s' "$al_b" > "$AGH_AUTH.new" ); chmod 600 "$AGH_AUTH.new"
    if agh_api GET /control/clients "" "" "$AGH_AUTH.new"; then
        mv -f "$AGH_AUTH.new" "$AGH_AUTH"; agh_api_state ok
        echo "AdGuard Home login saved - its clients are now changed without restarting it."
        return 0
    fi
    rm -f "$AGH_AUTH.new"
    echo "Login not saved: $(agh_api_why)."
    return 1
}
agh_login_status() {
    if [ ! -s "$AGH_AUTH" ]; then echo "AdGuard Home login: not saved (client changes restart AdGuard Home)"; return 0; fi
    if agh_api GET /control/clients; then agh_api_state ok; echo "AdGuard Home login: saved, works ($(agh_web))"
    else echo "AdGuard Home login: saved, but $(agh_api_why)"; fi
}
# our client items (yaml lines as dnsd_apply builds them) as "name<TAB>json" lines for the API
dnsd_items_json() {
    awk -v csz="${DNSD_CSZ:-0}" '
        function q(s) { gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); return "\"" s "\"" }
        function out() {
            if (name == "") return
            printf "%s\t{\"name\":%s,\"ids\":[%s],\"tags\":[],\"upstreams\":[%s],\"use_global_settings\":true,\"filtering_enabled\":true,\"parental_enabled\":false,\"safebrowsing_enabled\":false,\"use_global_blocked_services\":true,\"ignore_querylog\":false,\"ignore_statistics\":false,\"upstreams_cache_enabled\":%s,\"upstreams_cache_size\":%d}\n", name, q(name), ids, ups, (ups != "" && csz > 0) ? "true" : "false", (ups != "" && csz > 0) ? csz : 0
            name = ""; ids = ""; ups = ""
        }
        /^    - name: / { out(); name = $0; sub(/^    - name: /, "", name); sec = ""; next }
        /^      ids:/ { sec = "ids"; next }
        /^      upstreams:/ { sec = "up"; next }
        /^      [a-z_]+:/ { sec = ""; next }
        /^        - / { v = $0; sub(/^        - /, "", v); if (v ~ /^\047.*\047$/) v = substr(v, 2, length(v) - 2)
                        if (sec == "ids") ids = ids (ids == "" ? "" : ",") q(v); else if (sec == "up") ups = ups (ups == "" ? "" : ",") q(v) }
        END { out() }' "$1"
}
# our clients as AdGuard Home has them now (it writes AdGuardHome.yaml itself after every change)
dnsd_have() {
    awk -v ours="$DNSD_OURS" '/^  persistent:/ { inb = 1; next } inb && /^  [a-z_]/ { inb = 0 }
        inb { l = $0; sub(/^    - /, "      ", l); if (l ~ ("^      " ours)) { sub(/^      name: */, "", l); gsub(/^["\047]|["\047][[:space:]]*$/, "", l); print l } }' "$1"
}
# the clients through the API: $1 = items file, $2 = yaml; 0 = done (no restart needed)
dnsd_api_apply() {
    [ -s "$AGH_AUTH" ] || return 1
    # AdGuard Home may be restarting right now (its start script does that after a dnsmasq restart): wait for it
    if ! agh_up || agh_busy; then agh_settle && ! agh_busy || return 1; fi
    dp_t=$(dirname "$1")
    DNSD_CSZ=$(( $(dnsd_cache_mb) * 1048576 )) dnsd_items_json "$1" > "$dp_t/json"
    cut -f1 "$dp_t/json" > "$dp_t/newn"
    dnsd_have "$2" > "$dp_t/have"
    dp_n=0
    # removed first (their addresses may belong to a new client), then changed, then new
    while IFS= read -r dp_x; do
        [ -n "$dp_x" ] || continue
        grep -qxF "$dp_x" "$dp_t/newn" && continue
        agh_api POST /control/clients/delete "{\"name\":\"$dp_x\"}" || { dp_err=$(agh_api_why); break; }
        dp_n=$((dp_n + 1))
    done < "$dp_t/have"
    if [ -z "$dp_err" ]; then
        while IFS="$(printf '\t')" read -r dp_x dp_j; do
            if grep -qxF "$dp_x" "$dp_t/have"; then agh_api POST /control/clients/update "{\"name\":\"$dp_x\",\"data\":$dp_j}"
            else agh_api POST /control/clients/add "$dp_j"; fi || { dp_err="$(agh_api_why) (client $dp_x)"; break; }
            dp_n=$((dp_n + 1))
        done < "$dp_t/json"
    fi
    if [ -n "$dp_err" ]; then
        agh_api_state "error: $dp_err"
        # a refused login is not tried again (AdGuard Home would lock its login after a few failures)
        case "$AGH_HTTP" in 401|403) mv -f "$AGH_AUTH" "$AGH_AUTH.refused" ;; esac
        logger -t ASNmanager "DNS per device: AdGuard Home API failed - $dp_err - writing its configuration and restarting it instead"
        return 1
    fi
    # it writes its configuration right away; check that ours are there
    dp_i=0
    while [ $dp_i -lt 10 ]; do
        [ "$(dnsd_have "$2" | sort)" = "$(sort "$dp_t/newn" | sed '/^$/d')" ] && break
        sleep 1; dp_i=$((dp_i + 1))
    done
    if [ $dp_i -ge 10 ]; then
        agh_api_state "error: AdGuard Home took the changes but its configuration file did not show them"
        logger -t ASNmanager "DNS per device: AdGuard Home API - the clients did not show up in $2 - writing it and restarting instead"
        return 1
    fi
    agh_api_state ok
    logger -t ASNmanager "DNS per device: $dp_n AdGuard Home client change(s) through its API - no restart"
    return 0
}

# "target ip" of the VPN Director: active rules for a device (source, no destination)
dnsd_groups() {
    # one address as "a.b.c.d/32" is the same device as "a.b.c.d"; the router itself (its own rule, e.g. for Unbound) is no device
    # v3.10.0: an active device line of ASN Manager wins over the VPN Director rule of the device (DNS takes the way of its traffic)
    { [ -r "$VPND_FILE" ] && tr '<' '\n' < "$VPND_FILE" | awk -F'>' -v rt="$(nvram get lan_ipaddr 2>/dev/null)" '$1 == "1" && $3 != "" && $4 == "" {
        t = toupper($5); if (t == "WAN") t = "WAN1"; ip = $3; sub(/\/32$/, "", ip); if (ip == rt) next; print t, ip }'
      dl_list | while read -r dgr_a dgr_t; do [ "$(dl_state "$dgr_a")" = "active" ] && echo "DL $dgr_t ${dgr_a%/32}"; done
    } | awk '$1 == "DL" { dl[$3] = $2; next } { vd[$2] = $1 } END { for (i in vd) if (!(i in dl)) print vd[i], i; for (i in dl) print dl[i], i }' | sort -u
}
# "ip<TAB>description" of the VPN Director rules for devices
dnsd_descs() {
    [ -r "$VPND_FILE" ] || return 0
    tr '<' '\n' < "$VPND_FILE" | awk -F'>' '$1 == "1" && $3 != "" && $4 == "" && $2 != "" { ip = $3; sub(/\/32$/, "", ip); print ip "\t" $2 }'
}
# a readable name for a device (as AdGuard Home showed it before): name set in the router client list, static DHCP
# name, DHCP host name, the name seen last time, the description of its VPN Director rule - the address otherwise.
# Names found are kept, so a device that is offline right now keeps its name (and AdGuard Home is not restarted).
dnsd_clean() { tr -cd 'A-Za-z0-9._ -' | sed 's/^[ .-]*//; s/[ ]*$//' | cut -c1-40; }
dnsd_name() {
    dn_ip=$1; dn_n=""
    case "$dn_ip" in */*) ;; *)
        dn_mac=$(awk -v i="$dn_ip" '$3 == i { print toupper($2); exit }' /var/lib/misc/dnsmasq.leases 2>/dev/null)
        [ -n "$dn_mac" ] || dn_mac=$(awk -v i="$dn_ip" '$1 == i && $4 != "00:00:00:00:00:00" { print toupper($4); exit }' /proc/net/arp 2>/dev/null)
        [ -n "$dn_mac" ] && dn_n=$(nvram get custom_clientlist 2>/dev/null | tr '<' '\n' | awk -F'>' -v m="$dn_mac" 'toupper($2) == m { print $1; exit }' | dnsd_clean)
        [ -n "$dn_n" ] || dn_n=$(awk -v i="$dn_ip" '$1 == i { print $2; exit }' /etc/hosts.dnsmasq /jffs/addons/YazDHCP.d/.hostnames 2>/dev/null | dnsd_clean)
        [ -n "$dn_n" ] || dn_n=$(awk -v i="$dn_ip" '$3 == i && $4 != "*" { print $4; exit }' /var/lib/misc/dnsmasq.leases 2>/dev/null | dnsd_clean)
        [ -n "$dn_n" ] || dn_n=$(wgs_name "$dn_ip" | dnsd_clean)
    esac
    if [ -n "$dn_n" ]; then
        if [ "$(awk -F'\t' -v i="$dn_ip" '$1 == i { print $2; exit }' "$DNSD_NAMES" 2>/dev/null)" != "$dn_n" ]; then
            { awk -F'\t' -v i="$dn_ip" '$1 != i' "$DNSD_NAMES" 2>/dev/null; printf '%s\t%s\n' "$dn_ip" "$dn_n"; } > "$DNSD_NAMES.new" && mv -f "$DNSD_NAMES.new" "$DNSD_NAMES"
        fi
    else
        dn_n=$(awk -F'\t' -v i="$dn_ip" '$1 == i { print $2; exit }' "$DNSD_NAMES" 2>/dev/null)
        [ -n "$dn_n" ] || dn_n=$(dnsd_descs | awk -F'\t' -v i="$dn_ip" '$1 == i { print $2; exit }' | dnsd_clean)
        [ -n "$dn_n" ] || dn_n=$dn_ip
    fi
    echo "$dn_n"
}
# addresses that already belong to a client of the user (AdGuard Home does not start when two clients share one)
dnsd_foreign_ids() {
    # ids per client, printed only for clients that are not ours
    awk -v ours="$DNSD_OURS" '
        function flush() { if (!mine) for (k in cur) print k; split("", cur) }
        /^  persistent:/ { inb = 1; next }
        inb && /^  [a-z_]/ { flush(); inb = 0 }
        !inb { next }
        /^    - / { flush(); mine = 0; ids = 0 }
        { l = $0; sub(/^    - /, "      ", l) }
        l ~ /^      name: / && l ~ ours { mine = 1 }
        l ~ /^      [a-z_]+:/ { ids = (l ~ /^      ids:/); next }
        ids && /^        - / { v = $0; sub(/^        - */, "", v); gsub(/["\047]/, "", v); cur[v] = 1 }
        END { if (inb) flush() }' "$1"
}
# the LAN as CIDR (devices that are not in the VPN Director)
dnsd_lan() {
    dl_ip=$(nvram get lan_ipaddr 2>/dev/null); dl_m=$(nvram get lan_netmask 2>/dev/null)
    [ -n "$dl_ip" ] && [ -n "$dl_m" ] || return 1
    echo "$dl_ip $dl_m" | awk '{ split($1, a, "."); split($2, m, "."); b = 0; n = ""
        for (i = 1; i <= 4; i++) {
            x = m[i] + 0; s = 256 - x                      # block size of this octet (mask octets are 255, 254, 252 ... 0)
            for (k = 128; k >= 1; k = int(k / 2)) if (x >= k) { b++; x -= k }
            n = n (i > 1 ? "." : "") (s >= 256 ? 0 : int(a[i] / s) * s)
        }
        print n "/" b }'
}
# targets (other than the normal DNS) that need a DNS server for devices
dnsd_targets() {
    { dnsd_groups | cut -d' ' -f1; echo WAN1; } | sort -u | grep -vx "$1"
}

dnsd_set() {
    case "$1" in
        on)  agh_present || { echo "DNS per device needs AdGuard Home ($AGH_INIT)."; return 1; }
             mkdir -p "$ADDON_DIR"; : > "$DNSD_FLAG"
             dnsf_on || { : > "$DNSF_FLAG"; echo "\"DNS follows the route\" turned on as well (DNS per device uses its rules)."; } ;;
        off) rm -f "$DNSD_FLAG" ;;
        *)   dnsf_status; return 0 ;;
    esac
    dnsf_sync
    if [ -s "$DNSD_ERR" ]; then cat "$DNSD_ERR"; return 1; fi
    echo "DNS per device: $1."
    return 0
}

# writes the persistent clients of AdGuard Home: $1 = file with our items (empty = remove ours); keeps all other clients
dnsd_yaml_write() {
    awk -v itemsf="$1" -v oursre="$DNSD_OURS" '
        BEGIN { while ((getline l < itemsf) > 0) add = add l "\n" }
        function endblock() {
            if (item != "" && !ours) kept = kept item
            if (kept == "" && add == "") print "  persistent: []"; else { print "  persistent:"; printf "%s%s", kept, add }
            inb = 0; item = ""; kept = ""
        }
        inb {
            if ($0 ~ /^    - /) { if (item != "" && !ours) kept = kept item; item = $0 "\n"; ours = 0; l = $0; sub(/^    - /, "      ", l); if (l ~ ("^      " oursre)) ours = 1; next }
            if ($0 ~ /^      / || $0 ~ /^[[:space:]]*$/) { item = item $0 "\n"; if ($0 ~ ("^      " oursre)) ours = 1; next }
            endblock()
        }
        /^  persistent:/ && !done {
            done = 1
            if ($0 ~ /\[\][[:space:]]*$/) { if (add == "") print "  persistent: []"; else { print "  persistent:"; printf "%s", add }; next }
            inb = 1; item = ""; ours = 0; kept = ""; next
        }
        { print }
        END { if (inb) endblock() }' "$2"
}

# upstreams of one device for the domain entries only for it: "[/a.com/b.com/]server" per server of their target
# ($1 = device ip, $2 = its own target, $3 = target of the normal DNS, $4 = servers file, $5 = entries file, $6 = dnsmasq,
#  $7 = ipset file of AdGuard Home). Only names AdGuard Home puts into the sets itself (its ipset copy) - otherwise the
#  entry would learn nothing, so dnsmasq keeps them. Prints "N name" lines for the names, then the upstream lines.
dnsd_spec() {
    [ -s "$5" ] && [ -n "$7" ] && [ -r "$7" ] || return 0
    awk -F'\t' -v ip="$1" -v own="$2" -v base="$3" -v srvf="$4" -v dm="$6" -v ipf="$7" -v actf="$8" '
        BEGIN { while ((getline l < srvf) > 0) { n = split(l, a, " "); k = a[1]; sub(/^[^ ]* /, "", l); srv[k] = l }
                if (actf != "") while ((getline l < actf) > 0) { split(l, a, " "); if (a[2] != "BLOCK") act[a[1]] = a[2] }
                # domains of the ipset copy of AdGuard Home ("a.com,b.com/set,set" or "/a.com/b.com/set,set")
                while ((getline l < ipf) > 0) { n = split(l, p, "/"); if (n < 2 || p[n] !~ /ASN[CD]_/) continue
                    for (i = 1; i < n; i++) { m = split(p[i], q, ","); for (j = 1; j <= m; j++) if (q[j] != "") fill[q[j]] = 1 } } }
        {
            n = split($3, d, ","); hit = 0; for (i = 1; i <= n; i++) if (d[i] == ip) hit = 1
            tg = $2; if ((tg in act) && (act[tg] == base || (act[tg] in srv))) tg = act[tg]     # failover: the line in use
            if (!hit || tg == own) next
            if (!($1 in fill)) next                                # AdGuard Home does not fill its set: leave it to dnsmasq
            if (tg == base) to = dm; else if (tg in srv) to = srv[tg]; else next
            print "N " $1; names[to] = names[to] $1 "/"
        }
        END { for (to in names) { n = split(to, s, " "); for (i = 1; i <= n; i++) print "        - '\''[/" names[to] "]" s[i] "'\''" } }' "$5"
}

# $1 = file "target ip ip" (DNS servers), $2 = target of the normal DNS, $3 = domain entries for single devices
dnsd_apply() {
    rm -f "$DNSD_ERR"
    da_y=$(agh_yaml) || { echo "AdGuard Home not found." > "$DNSD_ERR"; return 1; }
    da_tmp=/tmp/asnmanager-dnsd.$$; mkdir -p "$da_tmp"
    : > "$da_tmp/items"
    da_cmb=$(dnsd_cache_mb)
    if dnsd_on; then
        # the global upstreams: local zones ("[/lan/]...") as they are, the general one = dnsmasq
        awk '/^  upstream_dns:/ { f = 1; next } f && /^  [a-z_]+:/ { f = 0 } f && /^ *- / { v = $0; sub(/^ *- */, "", v); print v }' "$da_y" > "$da_tmp/up"
        grep "^'\[/" "$da_tmp/up" > "$da_tmp/local"
        da_dm=$(grep -v "^'\[/\|^\[/" "$da_tmp/up" | head -n 1 | tr -d "'\"")
        [ -n "$da_dm" ] || da_dm="127.0.0.1:553"
        da_doms=$(awk -F: '$4 == "dom" && $1 ~ /^C[0-9]+$/ { print $5 }' "$CUSTOM_FILE" 2>/dev/null | sort -u | tr '\n' '/')
        dnsd_groups > "$da_tmp/groups"
        da_lan=$(dnsd_lan)
        da_ipf=$(sed -n 's/^ *ipset_file: *//p' "$da_y" | tr -d "\"' " | head -n 1)
        # devices with domain entries only for them that are not in the VPN Director: their normal way is WAN
        [ -s "$3" ] && cut -f3 "$3" | tr ',' '\n' | grep -E '^[0-9.]+$' | sort -u | while read -r da_x; do
            awk -v i="$da_x" '$2 == i { f = 1 } END { exit !f }' "$da_tmp/groups" || echo "WAN1 $da_x"
        done >> "$da_tmp/groups"
        # one client per device (named like the device, so AdGuard Home keeps showing its name); devices of the normal
        # target get one without own upstreams (it must win over the LAN range); the LAN range catches all others
        dnsd_foreign_ids "$da_y" | sort -u > "$da_tmp/foreign"
        : > "$da_tmp/names"
        for da_t in $( { cut -d' ' -f1 "$da_tmp/groups"; echo WAN1; } | sort -u); do
            # failover: the devices of a target that is down look up through the DNS of the line in use - also when the
            # VPN Director does not follow (its devices then go over WAN or are blocked by the firmware; their DNS
            # still never goes over WAN and does not stay on the dead line). The client keeps its name.
            da_e=$da_t; da_a=$(awk -v t="$da_t" '$1 == t && $2 != "BLOCK" { print $2 }' "$4" 2>/dev/null)
            [ -n "$da_a" ] && { [ "$da_a" = "$2" ] || grep -q "^$da_a " "$1"; } && da_e=$da_a
            da_same=0; [ "$da_e" = "$2" ] && [ "$(echo "$2" | cut -c1-3)" = "WAN" ] && da_same=1   # normal DNS goes over WAN
            da_srv=""; [ "$da_e" != "$2" ] && da_srv=$(awk -v t="$da_e" '$1 == t { $1 = ""; print }' "$1")
            da_ids=$(awk -v t="$da_t" '$1 == t { print $2 }' "$da_tmp/groups")
            [ "$da_t" = "WAN1" ] && [ "$da_t" != "$2" ] && [ -n "$da_lan" ] && da_ids="$da_ids @LAN@"
            for da_i in $da_ids; do
                if [ "$da_i" = "@LAN@" ]; then da_i=$da_lan; da_n="Other devices"
                else
                    if grep -qxF "$da_i" "$da_tmp/foreign"; then
                        logger -t ASNmanager "DNS per device: $da_i already has its own client in AdGuard Home - left as it is"
                        continue
                    fi
                    da_n=$(dnsd_name "$da_i")
                fi
                # own DNS for the domain entries only for this device
                : > "$da_tmp/spec"; case "$da_i" in */*) ;; *) dnsd_spec "$da_i" "$da_e" "$2" "$1" "$3" "$da_dm" "$da_ipf" "$4" > "$da_tmp/spec" ;; esac
                [ $da_same -eq 1 ] && [ ! -s "$da_tmp/spec" ] && continue                            # nothing differs from the global upstreams
                da_ddoms=$da_doms
                if [ -s "$da_tmp/spec" ]; then
                    sed -n 's/^N //p' "$da_tmp/spec" > "$da_tmp/specn"
                    da_ddoms=$(echo "$da_doms" | tr '/' '\n' | grep -v '^$' | grep -vxF -f "$da_tmp/specn" | tr '\n' '/')
                fi
                grep -qxF "$da_n" "$da_tmp/names" && da_n="$da_n $da_i"
                echo "$da_n" >> "$da_tmp/names"
                {
                    echo "    - name: $da_n (ASNM $da_t)"
                    echo "      ids:"
                    echo "        - $da_i"
                    echo "      tags: []"
                    da_up=0; { [ -n "$(echo $da_srv)" ] || [ -s "$da_tmp/spec" ]; } && da_up=1
                    if [ $da_up -eq 1 ]; then
                        echo "      upstreams:"
                        sed 's/^/        - /' "$da_tmp/local"
                        [ -n "$da_ddoms" ] && echo "        - '[/${da_ddoms}]${da_dm}'"
                        grep -v '^N ' "$da_tmp/spec"
                        if [ -n "$(echo $da_srv)" ]; then for da_s in $da_srv; do echo "        - $da_s"; done
                        else echo "        - $da_dm"; fi                                             # the rest as everyone else
                    else
                        echo "      upstreams: []"
                    fi
                    echo "      uid: @UID@"
                    if [ $da_up -eq 1 ] && [ "$da_cmb" -gt 0 ]; then
                        echo "      upstreams_cache_size: $((da_cmb * 1048576))"
                        echo "      upstreams_cache_enabled: true"
                    else
                        echo "      upstreams_cache_size: 0"
                        echo "      upstreams_cache_enabled: false"
                    fi
                    echo "      use_global_settings: true"
                    echo "      filtering_enabled: true"
                    echo "      parental_enabled: false"
                    echo "      safebrowsing_enabled: false"
                    echo "      use_global_blocked_services: true"
                    echo "      ignore_querylog: false"
                    echo "      ignore_statistics: false"
                } >> "$da_tmp/items"
            done
        done
    fi
    da_sum=$(md5sum < "$da_tmp/items" | cut -c1-32)
    da_names=$(sed -n 's/^    - name: //p' "$da_tmp/items")
    # still the same clients in AdGuard Home (names as written, quotes ignored)?
    da_have=$(awk -v ours="$DNSD_OURS" '/^  persistent:/ { inb = 1; next } inb && /^  [a-z_]/ { inb = 0 }
        inb { l = $0; sub(/^    - /, "      ", l); if (l ~ ("^      " ours)) { sub(/^      name: */, "", l); gsub(/^["\047]|["\047][[:space:]]*$/, "", l); print l } }' "$da_y" | sort)
    da_ok=1; [ "$da_have" = "$(echo "$da_names" | sed '/^$/d' | sort)" ] || da_ok=0
    if [ "$(cat "$DNSD_SUM" 2>/dev/null)" = "$da_sum" ] && [ $da_ok -eq 1 ]; then rm -rf "$da_tmp"; return 0; fi
    # with the login of AdGuard Home: through its API, no restart
    if dnsd_api_apply "$da_tmp/items" "$da_y"; then
        if [ -s "$da_tmp/items" ]; then echo "$da_sum" > "$DNSD_SUM"; else rm -f "$DNSD_SUM"; fi
        rm -rf "$da_tmp"; return 0
    fi
    # write: a uid per client, backup first, AdGuard Home restarted and checked
    while grep -q '@UID@' "$da_tmp/items"; do
        da_u=$(cat /proc/sys/kernel/random/uuid 2>/dev/null || echo "$(date +%s)-$$-$RANDOM")
        awk -v u="$da_u" '!d && /@UID@/ { sub(/@UID@/, u); d = 1 } { print }' "$da_tmp/items" > "$da_tmp/i2" && mv -f "$da_tmp/i2" "$da_tmp/items"
    done
    dnsd_yaml_write "$da_tmp/items" "$da_y" > "$da_tmp/new.yaml"
    # sanity: every top-level section is still there and the clients list exists
    if ! grep -q '^  persistent:' "$da_tmp/new.yaml" || [ "$(grep -E '^[a-z_]+:' "$da_tmp/new.yaml")" != "$(grep -E '^[a-z_]+:' "$da_y")" ]; then
        echo "AdGuard Home configuration not changed: the result looked wrong." > "$DNSD_ERR"; rm -rf "$da_tmp"; return 1
    fi
    if ! agh_settle || agh_busy; then
        agh_stuck_msg > "$DNSD_ERR"; logger -t ASNmanager "DNS per device: $(cat "$DNSD_ERR")"; rm -rf "$da_tmp"; return 1
    fi
    cp -f "$da_y" "$DNSD_BAK"
    # stopped completely first (it may write its configuration while stopping), then written, then started and checked
    if ! agh_stop_wait || agh_busy; then
        # its stop did not finish: nothing written; its own monitor brings it back, or the user has to clean up
        agh_stuck_msg > "$DNSD_ERR"; logger -t ASNmanager "DNS per device: stopping AdGuard Home did not finish - $(cat "$DNSD_ERR")"
        rm -rf "$da_tmp"; return 1
    fi
    dnsd_yaml_write "$da_tmp/items" "$da_y" > "$da_tmp/new.yaml" && cp -f "$da_tmp/new.yaml" "$da_y"
    if agh_start_wait && grep -q '^  persistent:' "$da_y"; then
        echo "$da_sum" > "$DNSD_SUM"
        logger -t ASNmanager "DNS per device: $(echo "$da_names" | sed '/^$/d' | wc -l) AdGuard Home clients written, AdGuard Home restarted"
    else
        if agh_busy; then cp -f "$DNSD_BAK" "$da_y"; else agh_stop_wait; cp -f "$DNSD_BAK" "$da_y"; agh_busy || agh_start_wait; fi
        rm -f "$DNSD_SUM"
        rm -f "$DNSD_FLAG"
        echo "AdGuard Home did not start with the new clients - its old configuration was put back and \"DNS per device\" was turned off (see the system log)." > "$DNSD_ERR"
        logger -t ASNmanager "DNS per device: AdGuard Home did not start with the new clients - old configuration restored"
    fi
    [ -s "$da_tmp/items" ] || rm -f "$DNSD_SUM"
    rm -rf "$da_tmp"
}

# names from the query log of AdGuard Home (querylog.json, one JSON line per lookup; the answer is the DNS message in
# base64): prints "address <TAB> name" for the A records of new lines. AdGuard Home writes the log in batches.
agh_querylog() {
    aq_y=$(agh_yaml) || return 1
    aq_d=$(awk '/^querylog:/ { f = 1; next } f && /^[a-z]/ { f = 0 } f && /^  dir_path:/ { sub(/^  dir_path: */, ""); gsub(/["\047]/, ""); print; exit }' "$aq_y")
    [ -n "$aq_d" ] || aq_d="$(dirname "$aq_y")/data"
    [ -f "$aq_d/querylog.json" ] && echo "$aq_d/querylog.json"
}
sgd_agh_collect() {
    sac_f=$(agh_querylog) || return 0; [ -n "$sac_f" ] || return 0
    sac_size=$(wc -c < "$sac_f" 2>/dev/null); case "$sac_size" in ''|*[!0-9]*) return 0 ;; esac
    sac_off=$(cat "$TS_RT/aghq_off" 2>/dev/null)
    case "$sac_off" in ''|*[!0-9]*) echo "$sac_size" > "$TS_RT/aghq_off"; return 0 ;; esac     # first time: from now on
    [ "$sac_size" -lt "$sac_off" ] && sac_off=0                                                 # rotated
    echo "$sac_size" > "$TS_RT/aghq_off"
    [ "$sac_size" -gt "$sac_off" ] || return 0
    sac_n=$((sac_size - sac_off)); [ $sac_n -gt 4194304 ] && { sac_off=$((sac_size - 4194304)); sac_n=4194304; }
    tail -c +"$((sac_off + 1))" "$sac_f" 2>/dev/null | head -c "$sac_n" | awk '
        BEGIN { a = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; for (i = 1; i <= 64; i++) v[substr(a, i, 1)] = i - 1 }
        function skipname(p,   l) { while (p <= nb) { l = b[p]; if (l == 0) return p + 1; if (l >= 192) return p + 2; p += l + 1 } return nb + 1 }
        index($0, "\"QT\":\"A\"") {
            if (!match($0, /"QH":"[^"]*"/)) next
            qh = tolower(substr($0, RSTART + 6, RLENGTH - 7)); sub(/\.$/, "", qh)
            if (qh !~ /^[a-z0-9_.-]+\.[a-z0-9-]+$/) next
            if (!match($0, /"Answer":"[^"]*"/)) next
            s = substr($0, RSTART + 10, RLENGTH - 11); gsub(/\\\//, "/", s)
            # base64 -> bytes b[1..nb]
            nb = 0; n = length(s); acc = 0; bits = 0
            for (i = 1; i <= n; i++) { c = substr(s, i, 1); if (!(c in v)) continue; acc = acc * 64 + v[c]; bits += 6
                if (bits >= 8) { bits -= 8; d = 2 ^ bits; b[++nb] = int(acc / d); acc = acc % d } }
            if (nb < 12) next
            qd = b[5] * 256 + b[6]; an = b[7] * 256 + b[8]; p = 13
            for (i = 0; i < qd; i++) p = skipname(p) + 4
            for (i = 0; i < an && p <= nb; i++) {
                p = skipname(p); if (p + 9 > nb) break
                ty = b[p] * 256 + b[p + 1]; rl = b[p + 8] * 256 + b[p + 9]; p += 10
                if (ty == 1 && rl == 4) printf "%d.%d.%d.%d\t%s\n", b[p], b[p + 1], b[p + 2], b[p + 3], qh
                p += rl
            }
        }'
}

# suggestions the user hid: "asn:<number>" / "dom:<domain>", one per line (flash, a few bytes per entry)
sg_hidden_file() { echo "$ADDON_DIR/sg_hidden.txt"; }
sg_hide() {             # hide|unhide KEY...
    sh_mode=$1; shift
    [ "$sh_mode" = "hide" ] || [ "$sh_mode" = "unhide" ] || { echo "Usage: suggest hide|unhide <ASN|domain>..."; return 1; }
    sh_f=$(sg_hidden_file); mkdir -p "$ADDON_DIR"; touch "$sh_f"; sh_n=0
    for sh_k in "$@"; do
        case "$sh_k" in
            asn:*) sh_k=${sh_k#asn:} ;;
            [Aa][Ss][0-9]*) case "${sh_k#??}" in *[!0-9]*) ;; *) sh_k=${sh_k#??} ;; esac ;;
        esac
        case "$sh_k" in
            '') ;;
            dom:*) sh_v=$(cu_norm_domain "${sh_k#dom:}") || sh_v=""; [ -n "$sh_v" ] && sh_k="dom:$sh_v" || sh_k="" ;;
            *[!0-9]*) sh_v=$(cu_norm_domain "$sh_k") || sh_v=""; [ -n "$sh_v" ] && sh_k="dom:$sh_v" || sh_k="" ;;
            *) sh_k="asn:$sh_k" ;;
        esac
        [ -n "$sh_k" ] || { echo "Skipping invalid entry."; continue; }
        grep -vxF "$sh_k" "$sh_f" > "$sh_f.new"; mv -f "$sh_f.new" "$sh_f"
        [ "$sh_mode" = "hide" ] && echo "$sh_k" >> "$sh_f"
        sh_n=$((sh_n + 1))
    done
    [ -s "$sh_f" ] || rm -f "$sh_f"
    [ $sh_n -gt 0 ] || return 1
    [ "$sh_mode" = "hide" ] && echo "$sh_n suggestion(s) hidden." || echo "$sh_n suggestion(s) shown again."
    [ -d "$WEB_DIR" ] && [ -d "$TS_RT" ] && sg_export
    return 0
}
sg_hidden_json() { printf ',"hidden":['; awk 'NF { printf "%s\"%s\"", (n++ ? "," : ""), $1 }' "$(sg_hidden_file)" 2>/dev/null; printf ']'; }

# the domain part of suggest.js: ,"dlog":..,"dlist":[...]}  - base domains (zdf.de) by bytes, with their names and devices
sgd_export() {
    sge_st=$(sgd_state)
    sg_hidden_json
    if [ "$sge_st" = "off" ] || [ ! -s "$TS_RT/sg_dns.txt" ]; then
        printf ',"dlog":"%s","dtotal":0,"dnone":0,"dlist":[]}\n' "$sge_st"; return 0
    fi
    sge_c="$CUSTOM_FILE"; [ -f "$sge_c" ] || sge_c=/dev/null
    sge_tab=$(printf '\t')
    awk -F'\t' -v own="$(sg_own_ips)" -v cf="$sge_c" '
        function base(n,   p, k, sl) {
            k = split(n, p, "."); if (k <= 2) return n
            sl = p[k - 1] "." p[k]
            if (sl in two) return p[k - 2] "." sl
            return sl
        }
        BEGIN {
            split("co.uk org.uk ac.uk gov.uk me.uk co.at or.at gv.at ac.at com.au net.au org.au co.nz co.jp ne.jp or.jp com.br com.tr com.cn com.tw com.hk com.sg co.za com.mx co.in co.kr com.ar com.pl co.il", tl, " ")
            for (i in tl) two[tl[i]] = 1
            n = split(own, o, " "); for (i = 1; i <= n; i++) self[o[i]] = 1
            # domain entries: for all devices = covered; with devices = covered for those devices only
            while ((getline l < cf) > 0) {
                m = split(l, a, ":"); if (m < 5 || a[4] != "dom") continue
                if (a[3] == "") { dall[a[5]] = 1; continue }
                don[a[5]] = a[2]; dsrc[a[5]] = a[3]
                ms = split(a[3], ss, ","); for (j = 1; j <= ms; j++) dcov[a[5] "|" ss[j]] = 1
            }
        }
        FILENAME == ARGV[1] { n3 = split($0, a, ":"); if (a[1] !~ /^[0-9]+$/) next
                              if (n3 < 3 || a[3] == "") { listed[a[1]] = 1; next }
                              m3 = split(a[3], ss, ","); for (j = 1; j <= m3; j++) acov[a[1] "|" ss[j]] = 1; next }
        FILENAME == ARGV[2] { asn[$1] = $2; anm[$1] = $3; next }
        FILENAME == ARGV[3] { names[$1] = $2; next }
        {
            split($1, k, "|"); ip = k[1]; cl = k[2]; b = $2
            if (cl in self) next
            split(ip, q, "."); net = q[1] "." q[2] "." q[3]
            if (net in asn) { an = asn[net]; if (an in listed) next; if ((an "|" cl) in acov) next }
            if (!(ip in names)) {
                none += b; nonen[ip] = 1; nb[ip] += b; nnet[ip] = net
                cb2[ip "|" cl] += b; if (cb2[ip "|" cl] > topb[ip]) { topb[ip] = cb2[ip "|" cl]; topc[ip] = cl }
                next
            }
            split(names[ip], nn, ","); fn = nn[1]
            # covered by a domain entry (the name itself or one of its parents)?
            kk = split(fn, p, "."); cv = 0; ond = ""
            for (i = 1; i < kk; i++) {
                s = p[i]; for (j = i + 1; j <= kk; j++) s = s "." p[j]
                if (s in dall) { cv = 1; break }
                if ((s "|" cl) in dcov) { cv = 1; break }
                if (s in don && ond == "") ond = s
            }
            if (cv) next
            bd = base(fn)
            tot[bd] += b; if (ond != "" && !(bd in on)) { on[bd] = don[ond]; osrc[bd] = dsrc[ond] }
            # a server that also answered for other domains (CDN): the traffic is counted here, but marked as uncertain
            nb2 = split(names[ip], aln, ","); sh = 0
            for (x = 2; x <= nb2; x++) { ob = base(aln[x]); if (ob != bd) { sh = 1; if (!((bd "|" ob) in salt)) { salt[bd "|" ob] = 1; if (nalt[bd]++ < 4) alt[bd] = alt[bd] (alt[bd] == "" ? "" : ",") "\"" ob "\"" } } }
            if (sh) amb[bd] += b
            if (!((bd "|" ip) in sip)) { sip[bd "|" ip] = 1; nip[bd]++ }
            if (!((bd "|" fn) in ssub)) { ssub[bd "|" fn] = 1; subs[bd] = subs[bd] " " fn; nsub[bd]++ }
            sb[bd "|" fn] += b
            if (!((bd "|" cl) in scl)) { scl[bd "|" cl] = 1; cls[bd] = cls[bd] " " cl; ncl[bd]++ }
            cb[bd "|" cl] += b
        }
        END {
            for (d in tot) {
                # names and devices: busiest first (short lists)
                m = split(subs[d], ss, " ")
                for (x = 1; x <= m; x++) for (y = x + 1; y <= m; y++) if (sb[d "|" ss[y]] > sb[d "|" ss[x]]) { t = ss[x]; ss[x] = ss[y]; ss[y] = t }
                js = ""; for (x = 1; x <= m && x <= 8; x++) js = js (x > 1 ? "," : "") "[\"" ss[x] "\"," sprintf("%.0f", sb[d "|" ss[x]]) "]"
                m2 = split(cls[d], cc, " ")
                for (x = 1; x <= m2; x++) for (y = x + 1; y <= m2; y++) if (cb[d "|" cc[y]] > cb[d "|" cc[x]]) { t = cc[x]; cc[x] = cc[y]; cc[y] = t }
                jc = ""; for (x = 1; x <= m2 && x <= 40; x++) jc = jc (x > 1 ? "," : "") "[\"" cc[x] "\"," sprintf("%.0f", cb[d "|" cc[x]]) "]"
                printf "%.0f\t{\"d\":\"%s\",\"b\":%.0f,\"ips\":%d,\"on\":\"%s\",\"osrc\":\"%s\",\"subs\":[%s],\"nsub\":%d,\"cl\":[%s],\"ncl\":%d,\"amb\":%.0f,\"alt\":[%s]}\n", tot[d], d, tot[d], nip[d], on[d], osrc[d], js, m, jc, m2, amb[d], alt[d]
            }
            nn2 = 0; for (i in nonen) nn2++
            printf "N\t%.0f\t%d\n", none, nn2
            # addresses without a name: the busiest, with their network and the device that used them most
            for (i in nb) printf "U\t%.0f\t[\"%s\",%.0f,\"%s\",\"%s\",\"%s\"]\n", nb[i], i, nb[i], asn[nnet[i]], anm[nnet[i]], topc[i]
        }' "$ASN_FILE" "$TS_RT/sg_asn.txt" "$TS_RT/sg_dns.txt" "$TS_RT/sg_pairs.txt" > "$TS_RT/sgd_rows.txt" 2>/dev/null
    sge_none=$(awk -F'\t' '$1 == "N" { print $2; exit }' "$TS_RT/sgd_rows.txt"); sge_nonen=$(awk -F'\t' '$1 == "N" { print $3; exit }' "$TS_RT/sgd_rows.txt")
    sge_tot=$(grep -vcE '^(N|U)' "$TS_RT/sgd_rows.txt")
    printf ',"dlog":"%s","dtotal":%d,"dnone":%.0f,"dnoneips":%d,"dlist":[' "$sge_st" "${sge_tot:-0}" "${sge_none:-0}" "${sge_nonen:-0}"
    grep -vE '^(N|U)' "$TS_RT/sgd_rows.txt" | sort -t "$sge_tab" -k1,1nr | head -n 100 | cut -f2- | awk '{ printf "%s%s", (NR > 1 ? "," : ""), $0 }'
    printf '],"dnolist":['
    grep '^U' "$TS_RT/sgd_rows.txt" | cut -f2- | sort -t "$sge_tab" -k1,1nr | head -n 15 | cut -f2 | awk '{ printf "%s%s", (NR > 1 ? "," : ""), $0 }'
    printf ']}\n'
    rm -f "$TS_RT/sgd_rows.txt"
}

# ---------- live throughput: bytes/s per counter between two loop cycles (uptime has 1/100 s resolution) ----------
ts_rates() {
    upt=$(cut -d' ' -f1 /proc/uptime 2>/dev/null)
    if [ -n "$upt" ] && [ -f "$TS_RT/rate_prev.txt" ] && [ -f "$TS_RT/last_live.txt" ]; then
        dt=$(awk -v a="$upt" -v b="$(cat "$TS_RT/rate_prev.ts" 2>/dev/null)" 'BEGIN { d = a - b; print (b != "" && d > 0.5 ? d : 0) }')
        awk -F'\t' -v dt="$dt" '
            FILENAME == ARGV[1] { p[$1] = $3; next }
            dt > 0 && ($1 in p) && $3 >= p[$1] { printf "%s\t%.0f\n", $1, ($3 - p[$1]) / dt }' \
            "$TS_RT/rate_prev.txt" "$TS_RT/last_live.txt" > "$TS_RT/rates.new" 2>/dev/null && mv -f "$TS_RT/rates.new" "$TS_RT/rates.txt"
    fi
    [ -f "$TS_RT/last_live.txt" ] && cp -f "$TS_RT/last_live.txt" "$TS_RT/rate_prev.txt" && echo "$upt" > "$TS_RT/rate_prev.ts"
}
ts_rates_clear() { rm -f "$TS_RT/rates.txt" "$TS_RT/rates.new" "$TS_RT/rate_prev.txt" "$TS_RT/rate_prev.ts"; }

# ---------- background loop: follows ASN / client / interface changes, refreshes stats.js, saves hourly ----------
# the loop ended and nobody asked for it (the statistics are still on, its own pid is still in loop.pid): write down when, how and in
# which step - a shell error or a signal used to end it without a trace. A kill -9 cannot be caught: then only this line is missing.
ts_loop_exit() {
    le_rc=$1
    [ "$(ts_state)" = "enabled" ] && [ "$(cat "$TS_RT/loop.pid" 2>/dev/null)" = "$$" ] || return 0
    le_msg="Counting loop (pid $$) ended without being stopped: exit code $le_rc, last step: ${LP_STEP:-?}"
    echo "$(date '+%F %T') $le_msg" > "$TS_RT/loop.end" 2>/dev/null
    logger -t ASNmanager "$le_msg - the next routing check starts it again"
}

ts_loop() {
    mkdir -p "$TS_RT"
    ts_rates_clear
    sg_acct_on
    [ -s "$TS_RT/sg_since" ] || date +%s > "$TS_RT/sg_since"
    last_sg=0
    echo $$ > "$TS_RT/loop.pid"
    rm -f "$TS_RT/loop.end"; LP_STEP=start
    if [ -s "$TS_RT/base.txt" ]; then
        tc_n=$(awk -F'\t' 'NF == 3 && ($2 >= 1e15 || $3 >= 1e15) { n++ } END { print n + 0 }' "$TS_RT/base.txt")
        if [ "${tc_n:-0}" -gt 0 ]; then
            ts_sum "$TS_RT/base.txt" > "$TS_RT/base.new" && mv -f "$TS_RT/base.new" "$TS_RT/base.txt"
            logger -t ASNmanager "Traffic statistics: $tc_n impossible counter value(s) removed (before v3.9.37 an entry for several devices doubled its numbers with every rebuild of the counting rules)"
        fi
    fi
    rm -f "$TS_RT/sig"                                      # build the counting rules once at the start
    trap 'exit 143' TERM; trap 'exit 130' INT; trap 'exit 131' QUIT
    trap 'ts_loop_exit $?' EXIT
    # first save 5 minutes after the start (an update or repair starts the loop again - the hour would start over every time)
    last_save=$(( $(date +%s) - TS_SAVE_EVERY + 300 ))
    while [ "$(ts_state)" = "enabled" ] && [ "$(cat "$TS_RT/loop.pid" 2>/dev/null)" = "$$" ]; do
        LP_STEP=nvram; nvc=$((nvc + 1)); [ $((nvc % 6)) -eq 1 ] && nv_refresh        # the WAN values: now and then a minute (they hardly ever change)
        LP_STEP=signature; sig=$(ts_signature)
        if [ "$sig" != "$(cat "$TS_RT/sig" 2>/dev/null)" ]; then
            LP_STEP=sync; ts_lock; ts_sync >/dev/null 2>&1 && echo "$sig" > "$TS_RT/sig"; ts_unlock
            # the page shows these counters: read them after the rebuild (before, a rebuild left the numbers of the round before -
            # and when the counting rules were rebuilt in every round, the page kept showing old numbers, e.g. 0 B for a new entry)
            LP_STEP=live; ts_live > "$TS_RT/last_live.txt"
            { tail -n 59 "$TS_RT/syncs" 2>/dev/null; date +%s; } > "$TS_RT/syncs.new" && mv -f "$TS_RT/syncs.new" "$TS_RT/syncs"
            [ -f "$TS_RT/sig.parts" ] && mv -f "$TS_RT/sig.parts" "$TS_RT/sig.parts.old"; cp -f "$TS_RT/sig.parts.new" "$TS_RT/sig.parts" 2>/dev/null
        else
            LP_STEP=live; ts_live > "$TS_RT/last_live.txt"
        fi
        LP_STEP=rates; ts_rates
        LP_STEP=export; ts_export reuse
        LP_STEP=learned; cu_learned_js >/dev/null 2>&1
        now=$(date +%s)
        if [ $((now - last_save)) -ge "$TS_SAVE_EVERY" ]; then LP_STEP=save; ts_save; last_save=$now; fi
        if [ $((now - last_sg)) -ge "$SG_EVERY" ]; then
            LP_STEP=suggestions; sg_sample; sgd_collect; sg_export
            ( sg_resolve ) >/dev/null 2>&1 &
            last_sg=$now
        fi
        LP_STEP=sleep; sleep "$TS_INTERVAL" & wait $!       # "wait" ends at once when a signal arrives (a plain sleep would hold the trap back)
    done
}

ts_stop_loop() {
    p=$(cat "$TS_RT/loop.pid" 2>/dev/null); rm -f "$TS_RT/loop.pid"
    [ -n "$p" ] && kill "$p" 2>/dev/null
    return 0
}

# The loop must survive the end of an SSH session (terminal hangup sends SIGHUP to the whole process group)
ts_start_loop() { ts_stop_loop; mkdir -p "$TS_RT"; ( trap '' HUP; exec "$SCRIPT_PATH" stats loop </dev/null >/dev/null 2>"$TS_RT/loop.err" ) & }

# ---------- actions ----------
ts_enable() {
    ts_legacy_cleanup
    ts_ensure_rt
    ts_lock                      # enable / disable / reset can arrive at the same time (WebUI events run in the background)
    ts_set_state enabled
    [ -s "$TS_RT/since" ] || date +%s > "$TS_RT/since"
    rm -f "$TS_RT/sig"
    ts_hooks_add
    ts_export                    # the page sees "enabled" at once
    # a running rule rebuild is not waited for: the loop sets the counting up as soon as it is finished
    ts_sync; rc=$?
    [ $rc -eq 0 ] && ts_signature > "$TS_RT/sig"
    ts_start_loop
    ts_unlock
    ts_export
    if [ $rc -eq 0 ]; then echo "Traffic statistics enabled."
    elif ts_worker_running; then echo "Traffic statistics enabled - counting starts when the running rule rebuild is finished."
    else echo "Traffic statistics enabled, but the rule setup reported an error (run: ASNmanager.sh stats repair)."; fi
}

ts_disable() {
    ts_ensure_rt; ts_lock
    ts_set_state disabled
    ts_stop_loop
    ts_live | ts_bank            # keep the numbers
    ts_rates_clear
    sg_acct_restore; sg_clear
    ts_remove_rules
    rm -f "$TS_RT/last_live.txt" "$TS_RT/sig"
    ts_hooks_del
    ts_unlock
    if ts_save; then echo "Traffic statistics disabled, numbers kept and saved on the USB device."
    elif ! ts_saving; then echo "Traffic statistics disabled, numbers kept in RAM (saving to the USB device is turned off)."
    else echo "Traffic statistics disabled, numbers kept in RAM (no USB device found: not saved)."; fi
    ts_export
}

ts_reset() {
    ts_ensure_rt; ts_lock
    ts_set_state disabled
    ts_stop_loop
    ts_remove_rules
    rm -f "$TS_RT/base.txt" "$TS_RT/last_live.txt" "$TS_RT/sig" "$TS_RT/since"
    ts_rates_clear
    sg_acct_restore; sg_clear
    d=$(ts_store_dir)
    if [ -n "$d" ]; then
        rm -f "$d/$TS_FILE" "$TS_RT/reset_pending"; : > "$TS_RT/loaded"
    else                                            # stick missing: delete the file as soon as it is back
        : > "$TS_RT/reset_pending"; rm -f "$TS_RT/loaded"
    fi
    rm -rf "$TS_LEGACY"
    ts_hooks_del
    ts_unlock
    ts_export
    echo "Traffic statistics disabled and reset."
}

# v2.1.0 kept state and numbers in /jffs/addons/asnmanager/stats: take them over, then remove that folder
ts_migrate_legacy() {
    [ -f "$TS_LEGACY/state" ] || [ -f "$TS_LEGACY/base.txt" ] || return 0
    mkdir -p "$TS_RT"
    if [ ! -f "$TS_RT/legacy_done" ]; then
        # After a reboot the working copy is empty: take the saved numbers. While the router kept running since the update,
        # the working copy of the old version already holds everything (merging would count the live numbers twice).
        if [ ! -f "$TS_RT/session" ]; then
            awk -F'\t' 'NF == 3' "$TS_LEGACY/base.txt" > "$TS_RT/legacy.tmp" 2>/dev/null
            [ -s "$TS_RT/legacy.tmp" ] && { ts_sum "$TS_RT/base.txt" "$TS_RT/legacy.tmp" > "$TS_RT/base.new" && mv -f "$TS_RT/base.new" "$TS_RT/base.txt"; }
            rm -f "$TS_RT/legacy.tmp"
            lsince=$(cat "$TS_LEGACY/since" 2>/dev/null); [ -n "$lsince" ] && [ ! -s "$TS_RT/since" ] && echo "$lsince" > "$TS_RT/since"
        fi
        : > "$TS_RT/legacy_done"
        if [ "$(cat "$TS_LEGACY/state" 2>/dev/null)" = "enabled" ]; then
            ts_set_state enabled
            ts_start_loop            # replaces the loop of the old version
        fi
    fi
    ts_save && rm -rf "$TS_LEGACY"   # remove the old folder only when the numbers are on the USB device
}

# router start (services-start): resume counting if it was enabled (the hook line only exists while it is enabled)
ts_boot() {
    ts_legacy_cleanup
    ts_ensure_rt
    ts_migrate_legacy
    grep -q "# ${TS_HOOK}\$" "$SERVICES_START" 2>/dev/null || return 0
    ts_set_state enabled
    ts_start_loop
}

# stats diag: where does the statistics module hang? (one command, no changes)
ts_diag() {
    echo "== ASN Manager traffic statistics - diagnosis"
    td_now=$(date +%s)
    echo "[INFO] router time:      $(date '+%Y-%m-%d %H:%M:%S') (epoch $td_now)"
    echo "[INFO] state / mode:     $(ts_state) / $(ts_mode)"
    td_lp=$(cat "$TS_RT/loop.pid" 2>/dev/null)
    if ts_pid_alive "$td_lp"; then echo "[OK]   counting loop:    running (pid $td_lp)"
    elif [ "$(ts_state)" = "enabled" ]; then echo "[WARN] counting loop:    NOT running although the statistics are on (try: stats repair)"
    else echo "[INFO] counting loop:    not running (statistics are off)"; fi
    if ! ts_pid_alive "$td_lp" && [ -s "$TS_RT/loop.end" ]; then echo "[INFO] last loop end:     $(cat "$TS_RT/loop.end")"; fi
    if [ -s "$TS_RT/loop.err" ]; then echo "[WARN] loop errors:       (last lines of $TS_RT/loop.err)"; tail -n 5 "$TS_RT/loop.err" | cut -c1-160 | sed 's/^/                        /'; fi
    if [ -d "$TS_RT/lock" ]; then
        td_lo=$(cat "$TS_RT/lock/pid" 2>/dev/null)
        if ts_pid_alive "$td_lo"; then echo "[WARN] lock:             held by process $td_lo (running) - a step may be stuck: $(tr '\0' ' ' < /proc/$td_lo/cmdline 2>/dev/null | cut -c1-80)"
        else echo "[WARN] lock:             left over (owner ${td_lo:-unknown} is gone) - is removed by the next action (or: rescue)"; fi
    else echo "[OK]   lock:             none"; fi
    td_ts=$(sed -n 's/.*"ts":\([0-9][0-9]*\).*/\1/p' "$WEB_DIR/stats.js" 2>/dev/null | head -n 1)
    if [ -n "$td_ts" ]; then echo "[INFO] stats.js:         written $((td_now - td_ts)) s ago (the page reads this file)"
    else echo "[WARN] stats.js:         missing - the page has nothing to show (try: stats enable / refresh)"; fi
    if ts_worker_running; then echo "[INFO] rule rebuild:     running right now (counting waits for it)"; else echo "[OK]   rule rebuild:     not running"; fi
    td_sy=$(awk -v n="$(date +%s)" '$1 >= n - 600 { c++ } END { print c + 0 }' "$TS_RT/syncs" 2>/dev/null)
    if [ "${td_sy:-0}" -ge 20 ]; then echo "[WARN] rule rebuilds:    ${td_sy} in the last 10 minutes - something they depend on keeps changing (devices, routes, sets)"
    else echo "[INFO] rule rebuilds:    ${td_sy:-0} in the last 10 minutes"; fi
    if [ -f "$TS_RT/sig.parts.old" ] && [ -f "$TS_RT/sig.parts" ]; then
        td_ch=$(diff "$TS_RT/sig.parts.old" "$TS_RT/sig.parts" 2>/dev/null | grep -E '^[-+][a-z]+: ' | head -n 6 | tr '\n' ';' | sed 's/;$//')
        [ -n "$td_ch" ] && echo "[INFO] last rebuild because: $td_ch"
    fi
    echo "[INFO] counting rules:   $(iptables -t mangle -S 2>/dev/null | grep -c '^-A ASC_') (chains in FORWARD: $(iptables -t mangle -S FORWARD 2>/dev/null | grep -c 'ASC_[UD]_'))"
    if grep -q "asnmanager" /jffs/scripts/service-event 2>/dev/null; then echo "[OK]   service-event:    hook present"; else echo "[FAIL] service-event:    hook for the WebUI buttons is missing (try: webui install)"; fi
    td_old=0; td_all=0
    for td_p in $(ps w 2>/dev/null | grep -E 'ASNmanager\.sh|asn-bypass' | grep -v grep | awk '{ print $1 }'); do
        [ "$td_p" = "$$" ] && continue
        [ -d "/proc/$td_p" ] || continue                              # a helper of this command that is already gone
        td_c=$(tr '\0' ' ' 2>/dev/null < /proc/$td_p/cmdline)
        td_a=$(proc_age "$td_p")
        if [ -z "$td_c" ]; then                                        # finished, its parent has not collected it yet
            echo "                        pid $td_p: finished, not yet collected by its parent (harmless)"; continue
        fi
        case "$td_c" in *"ASNmanager.sh ")                                 # the menu in an SSH window
            echo "                        pid $td_p, running $td_a s: an open menu (SSH window) - leave it with [e]"; continue ;; esac
        if [ "$td_p" = "$td_lp" ]; then                                # the counting loop is meant to run all the time
            echo "                        pid $td_p, running $td_a s: the counting loop (runs all the time - not hanging)"; continue
        fi
        td_all=$((td_all + 1)); [ "$td_a" -gt 900 ] && td_old=$((td_old + 1))
        echo "                        pid $td_p, running $td_a s: $(echo "$td_c" | cut -c1-70)"
    done
    if [ $td_old -gt 0 ]; then echo "[WARN] processes:        $td_old of $td_all ASN Manager runs take more than 15 minutes (hanging) - cleaned up by the next routing check, or now with: rescue"
    else echo "[OK]   processes:        $td_all ASN Manager run(s) in progress, none hanging"; fi
    echo "[INFO] timing:           the next line shows how long one export of the page data takes"
    td_t0=$(date +%s); ts_export >/dev/null 2>&1; echo "                         $(( $(date +%s) - td_t0 )) s"
}

# Repair: keeps the numbers, throws away every temporary file and set-up of the counting and builds it again
ts_repair() {
    ts_ensure_rt
    ts_lock
    if [ "$(ts_state)" = "enabled" ]; then
        ts_stop_loop
        ts_live | ts_bank                       # keep what was counted so far
        ts_save >/dev/null 2>&1
        ts_remove_rules
    fi
    rm -f /tmp/asn_progress.txt "$TS_RT/sig" "$TS_RT/last_live.txt" "$TS_RT/live.txt" "$TS_RT/live.out" "$TS_RT/loop.try" "$TS_RT"/plan.* \
          "$TS_RT/rates.txt" "$TS_RT/rates.new" "$TS_RT"/rate_prev.* "$TS_RT"/ct_prev.txt* "$TS_RT/saved.tmp" "$TS_RT/base.new"
    rm -rf "$TS_RT"/sg_*
    if [ "$(ts_state)" != "enabled" ]; then
        ts_unlock; ts_export
        echo "Traffic statistics are off - temporary files cleaned."
        return 0
    fi
    ts_worker_running || true
    ts_sync; rc=$?
    [ $rc -eq 0 ] && ts_signature > "$TS_RT/sig"
    ts_start_loop
    ts_unlock
    ts_export
    if [ $rc -eq 0 ]; then echo "Traffic statistics repaired - counting is set up again, the numbers are kept."
    else echo "Traffic statistics repaired - counting starts when the running rule rebuild is finished."; fi
}

# statistics detail: asn (per ASN, per interface and device) | iface (per interface and device only - much cheaper)
ts_set_mode() {
    case "$1" in
        asn)   rm -f "$TS_LIGHT" ;;
        iface) mkdir -p "$ADDON_DIR"; : > "$TS_LIGHT" ;;
        *)     echo "Statistics detail: $(ts_mode)   (usage: stats mode asn | iface)"; return 0 ;;
    esac
    if [ "$(ts_state)" = "enabled" ]; then
        ts_ensure_rt; ts_lock
        ts_sync && ts_signature > "$TS_RT/sig"
        ts_unlock
    fi
    ts_export
    if [ "$1" = "iface" ]; then echo "Statistics: per interface and device only (no counting rule per ASN)."
    else echo "Statistics: per ASN, interface and device."; fi
}

# saving to the USB device: on | off
ts_save_mode() {
    case "$1" in
        off)
            mkdir -p "$ADDON_DIR"; : > "$TS_NOSAVE"
            echo "Saving to the USB device turned off - the numbers are kept in RAM only." ;;
        on)
            rm -f "$TS_NOSAVE"
            ts_ensure_rt; : > "$TS_RT/loaded"          # the current numbers are written now (an older file is replaced)
            if ts_save; then echo "Saving to the USB device turned on - numbers saved."
            else echo "Saving to the USB device turned on - no USB device found yet."; fi ;;
        *)  if ts_saving; then echo "Saving to the USB device: on"; else echo "Saving to the USB device: off"; fi; return 0 ;;
    esac
    ts_export
}

# complete removal (uninstall); the .conf backups on the USB device are left alone
ts_purge() {
    ts_stop_loop
    sg_acct_restore; sg_clear
    ts_remove_rules
    ts_hooks_del
    d=$(ts_store_dir 2>/dev/null); [ -n "$d" ] && rm -f "$d/$TS_FILE"
    rm -rf "$TS_RT" "$TS_LEGACY" "$WEB_DIR/stats.js" "$TS_NOSAVE"
    ts_legacy_cleanup
    return 0
}

ts_human() { awk -v b="$1" 'BEGIN { split("B KB MB GB TB", u, " "); i = 1; while (b >= 1024 && i < 5) { b /= 1024; i++ }; fmt = (i == 1) ? "%d %s" : "%.2f %s"; printf fmt, b, u[i] }'; }

ts_show() {
    ts_ensure_rt
    if [ "$(ts_state)" = "enabled" ]; then ts_live > "$TS_RT/live.out"; else : > "$TS_RT/live.out"; fi
    echo "Traffic statistics: $(ts_state)"
    ts_sum "$TS_RT/base.txt" "$TS_RT/live.out" | awk -F'\t' '$1 ~ /\|$/ { split($1, k, "|"); id = k[2] " " (k[3] == "O" ? "not-assigned" : "AS" k[3]); if (k[1] == "U") u[id] += $3; else d[id] += $3; s[id] = 1 }
        END { for (i in s) printf "%s\t%.0f\t%.0f\n", i, d[i], u[i] }' | sort | while IFS="$TS_TAB" read -r id dn upb; do
            printf "  %-24s down %12s   up %12s\n" "$id" "$(ts_human "$dn")" "$(ts_human "$upb")"
        done
    rm -f "$TS_RT/live.out"
}

ts_unknown() {
    [ -r /proc/net/nf_conntrack ] || { echo "conntrack table not readable"; return 1; }
    known=$(ts_client_ips | tr '\n' ' ')
    mine=$(ip -4 addr show 2>/dev/null | awk '$1 == "inet" { sub(/\/.*/, "", $2); print $2 }' | tr '\n' ' ')
    echo "Private source addresses in the connection table that have no counter rule:"
    awk -v known=" $known $mine " '
        { ip = ""; for (i = 1; i <= NF; i++) if ($i ~ /^src=/) { ip = substr($i, 5); break }
          if (ip ~ /^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)/ && index(known, " " ip " ") == 0) c[ip]++ }
        END { for (k in c) print c[k], k }' /proc/net/nf_conntrack | sort -rn | head -n 20 | while read -r n ip; do
        mac=$(ip -4 neigh show "$ip" 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "lladdr") print $(i + 1) }' | head -n 1)
        nm=$( [ -f /var/lib/misc/dnsmasq.leases ] && awk -v ip="$ip" '$3 == ip && $4 != "*" { print $4 }' /var/lib/misc/dnsmasq.leases | head -n 1)
        printf '  %-16s %4s connection(s)   MAC %-17s %s\n' "$ip" "$n" "${mac:--}" "${nm}"
    done
    echo "(an empty list means every active device already has its own counter rule)"
}

ts_probe() {
    echo "== ASN Manager traffic statistics - probe"
    printf '*mangle\n:ASC_PROBE - [0:0]\n[7:700] -A ASC_PROBE -s 127.0.0.2/32\nCOMMIT\n' | iptables-restore -n -c 2>/dev/null
    if iptables-save -t mangle -c 2>/dev/null | grep -q '^\[7:700\] -A ASC_PROBE'; then echo "[OK]   iptables-restore -n -c keeps counters"
    else echo "[FAIL] iptables-restore -n -c / iptables-save -c not usable"; fi
    iptables -t mangle -F ASC_PROBE 2>/dev/null; iptables -t mangle -X ASC_PROBE 2>/dev/null
    echo "[INFO] ASN sets:        $(ipset list -n 2>/dev/null | grep -c '^ASN_')"
    echo "[INFO] clients:         $(ts_client_ips | grep -c .)"
    a=$( { fc status 2>/dev/null | head -n 3; } | tr '\n' ';')
    echo "[INFO] acceleration:    ${a:-no fc output}"
    echo "[INFO] state:           $(ts_state)"
    d=$(ts_store_dir 2>/dev/null)
    if ! ts_saving; then echo "[INFO] saving to the USB device is turned off - numbers are kept in RAM only"
    elif [ -n "$d" ]; then echo "[OK]   numbers are saved in: $d/$TS_FILE"
    else echo "[WARN] no USB device found - numbers are kept in RAM only and are lost on reboot"; fi
}

# service events from the WebUI (start_asnmanagerstats<action>)
ts_event() {
    case "$1" in
        enable)  ts_enable ;;
        disable) ts_disable ;;
        reset)   ts_reset ;;
        repair)  ts_repair ;;
        refresh) ts_ensure_loop; ts_export ;;
    esac
}

ts_cli() {
    case "$1" in
        enable)  ts_enable ;;
        disable) ts_disable ;;
        reset)   ts_reset ;;
        show|"") ts_show ;;
        unknown) ts_unknown ;;
        probe)   ts_probe ;;
        sync)    ts_lock; ts_sync && echo "Rules synced."; ts_unlock; ts_export ;;
        export)  ts_export ;;
        save)    ts_save ;;
        saving)  ts_save_mode "$2" ;;
        diag)    ts_diag ;;
        mode)    ts_set_mode "$2" ;;
        repair)  ts_repair ;;
        boot)    ts_boot ;;
        loop)    ts_loop ;;
        *)       echo "Usage: stats enable | disable | reset | show | unknown | probe | diag | saving on|off | mode asn|iface | repair"; return 1 ;;
    esac
}

# =====================================================================
#  SSH menu: edit, routing check, failover, job status (the same functions as the WebUI / command line)
# =====================================================================
menu_pause() { echo "" && echo -n "Press Enter to return..." && read -r _; }

edit_menu() {
    clear
    echo -e "${YELLOW}--- Edit entry (target / source devices) ---${NC}"
    em_list=/tmp/asnm_edit_list.txt
    { [ -s "$ASN_FILE" ] && cat "$ASN_FILE"; [ -s "$CUSTOM_FILE" ] && awk -F: '{ print $1 ":" $2 ":" $3 }' "$CUSTOM_FILE"; } > "$em_list"
    if [ ! -s "$em_list" ]; then echo "The list is empty."; menu_pause; return; fi
    em_i=0
    while IFS=':' read -r em_a em_d em_s; do
        [ -n "$em_a" ] || continue
        em_i=$((em_i + 1))
        case "$em_a" in C[0-9]*) em_lbl="$em_a $(cu_label "$em_a")" ;; *) em_lbl="AS$em_a" ;; esac
        printf " [%2d] %-30s -> %-5s  %s\\n" "$em_i" "$em_lbl" "$em_d" "${em_s:-(all devices)}"
    done < "$em_list"
    echo " [0]  Cancel"
    echo -n "Select the entry to edit: "; read -r em_n
    case "$em_n" in ''|0|*[!0-9]*) return ;; esac
    em_line=$(sed -n "${em_n}p" "$em_list"); [ -n "$em_line" ] || return
    em_asn=${em_line%%:*}; em_rest=${em_line#*:}; em_dest=${em_rest%%:*}; em_src=${em_rest#*:}
    [ "$em_src" = "$em_rest" ] && em_src=""
    case "$em_asn" in C[0-9]*) em_lbl="$em_asn $(cu_label "$em_asn")" ;; *) em_lbl="AS$em_asn" ;; esac
    echo -e "\\n${em_lbl}: target ${CYAN}${em_dest}${NC}, source devices ${CYAN}${em_src:-all devices}${NC}"
    prompt_destination
    [ "$SELECTED_DEST" = "CANCEL" ] && return
    echo -n "Source IP(s) [Enter = keep '${em_src:-all devices}', '-' = all devices, e.g. 192.168.1.50,192.168.1.60]: "
    read -r em_new
    case "$em_new" in "") em_new=$em_src ;; -) em_new="" ;; esac
    em_new=$(norm_src "$em_new")
    if ! is_valid_src "$em_new"; then echo -e "${RED}Invalid IP format - nothing changed.${NC}"; menu_pause; return; fi
    cli_edit "$em_asn" "$SELECTED_DEST" "$em_new"
    [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
    echo "Use [7] to apply the rules."
    menu_pause
}

check_menu() {
    clear
    echo -e "${YELLOW}--- Routing check & tunnel protection ---${NC}"
    echo "Checking every ASN (sample address, marking rule, interface, kernel route) ..."
    echo ""
    rc_print
    ep_list >/dev/null 2>&1
    [ -s "$EP_CACHE" ] || echo "[INFO] no VPN client with a server address found (tunnel protection not needed)"
    menu_pause
}

# chooser for a fallback: sets FO_PICK to a target, BLOCK or "" (none)
fo_pick() {
    echo ""
    echo -e "${YELLOW}$1${NC}"
    echo " [1]  WAN1   [2]  WAN2"
    echo " [3]  OVPN1  [4]  OVPN2  [5]  OVPN3  [6]  OVPN4  [7]  OVPN5"
    echo " [8]  WGC1   [9]  WGC2   [10] WGC3   [11] WGC4   [12] WGC5"
    echo " [b]  Block (kill switch)      [Enter] none"
    echo -n "Choice: "; read -r fp_c
    case "$fp_c" in
        1) FO_PICK=WAN1 ;; 2) FO_PICK=WAN2 ;; 3) FO_PICK=OVPN1 ;; 4) FO_PICK=OVPN2 ;; 5) FO_PICK=OVPN3 ;; 6) FO_PICK=OVPN4 ;; 7) FO_PICK=OVPN5 ;;
        8) FO_PICK=WGC1 ;; 9) FO_PICK=WGC2 ;; 10) FO_PICK=WGC3 ;; 11) FO_PICK=WGC4 ;; 12) FO_PICK=WGC5 ;;
        b|B) FO_PICK=BLOCK ;; *) FO_PICK="" ;;
    esac
}

failover_menu() {
    while true; do
        clear
        echo -e "${YELLOW}--- Failover chains ---${NC}"
        echo "If a target fails (checked every 30 s), its ASNs use the next working fallback."
        echo ""
        fo_show
        echo ""
        echo " [1]  Set or change a chain"
        echo " [2]  Remove a chain"
        echo " [3]  Check all chains now"
        echo " [0]  Back"
        echo -n "Select an option: "; read -r fm_c
        case "$fm_c" in
            1)
                echo -e "\nTarget whose ASNs get a failover:"
                prompt_destination
                [ "$SELECTED_DEST" = "CANCEL" ] && continue
                fm_t=$SELECTED_DEST
                fo_pick "1st fallback for ${fm_t}:"; fm_1=$FO_PICK
                fm_2=""
                if [ -n "$fm_1" ] && [ "$fm_1" != "BLOCK" ]; then fo_pick "2nd fallback for ${fm_t} (optional):"; fm_2=$FO_PICK; fi
                echo ""
                fo_set "$fm_t" "$(echo "${fm_1},${fm_2}" | sed 's/^,//; s/,$//')"
                [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
                menu_pause ;;
            2)
                if [ ! -s "$FO_CONF" ]; then echo "No chain configured."; menu_pause; continue; fi
                fm_i=0
                while IFS='=' read -r fm_a fm_b; do fm_i=$((fm_i + 1)); echo " [$fm_i]  $fm_a -> $(echo "$fm_b" | sed 's/,/ -> /g')"; done < "$FO_CONF"
                echo -n "Remove which chain? "; read -r fm_n
                case "$fm_n" in ''|0|*[!0-9]*) continue ;; esac
                fm_t=$(sed -n "${fm_n}p" "$FO_CONF" | cut -d= -f1)
                [ -n "$fm_t" ] && fo_set "$fm_t" ""
                menu_pause ;;
            3)
                echo ""; echo "Checking ..."; fo_round_safe >/dev/null 2>&1; fo_show; menu_pause ;;
            *) return ;;
        esac
    done
}

speed_menu() {
    clear
    echo -e "${YELLOW}--- Speed test of a target interface ---${NC}"
    echo "Measures download, upload and ping through exactly one interface (about 30 seconds, up to ~200 MB download"
    echo "and ~100 MB upload through that interface). The result is also shown in the WebUI."
    echo ""
    echo " [1]  One target"
    echo " [2]  All online targets"
    echo " [0]  Back"
    echo -n "Select an option: "; read -r sm_c
    case "$sm_c" in
        1)
            prompt_destination
            [ "$SELECTED_DEST" = "CANCEL" ] && return
            echo ""; echo "Testing ${SELECTED_DEST} ..."; st_run "$SELECTED_DEST"
            menu_pause ;;
        2)
            echo ""; st_cli all
            menu_pause ;;
    esac
}

job_menu() {
    clear
    echo -e "${YELLOW}--- Job status & rescue ---${NC}"
    cli_job
    echo ""
    echo " [1]  Rescue: stop stuck jobs, remove locks, restart failover and statistics"
    echo " [2]  Remove the job lock only"
    echo " [0]  Back"
    echo -n "Select an option: "; read -r jm_c
    case "$jm_c" in
        1) echo ""; cli_rescue; menu_pause ;;
        2) cli_job clear; menu_pause ;;
    esac
}

# ---------- rescue: stop stuck jobs, remove locks, restart failover and statistics ----------
cli_rescue() {
    echo "Stopping ASN Manager jobs that are still running ..."
    # only processes that execute the script or the worker (not e.g. an editor that has the file open);
    # the statistics loop and this call itself stay
    for rd in /proc/[0-9]*; do
        rp=${rd#/proc/}; [ "$rp" = "$$" ] && continue
        rcl=$(cat "$rd/cmdline" 2>/dev/null | tr '\000' ' ')
        case "$rcl" in *" rescue"*|"") continue ;; esac
        [ "$rp" = "$(cat "$TS_RT/loop.pid" 2>/dev/null)" ] && continue          # the counting loop itself keeps running
        case "$rcl" in */jffs/scripts/ASNmanager.sh\ ) continue ;; esac            # an interactive menu (no arguments)
        case "$rcl" in
            /jffs/scripts/ASNmanager.sh*|/jffs/scripts/asn-bypass-worker.sh*) ;;
            *sh\ /jffs/scripts/ASNmanager.sh*|*sh\ /jffs/scripts/asn-bypass-worker.sh*) ;;
            *) continue ;;
        esac
        kill "$rp" 2>/dev/null && echo "  stopped: $(echo "$rcl" | cut -c1-70)"
    done
    sleep 1
    rm -rf "$LOCK_DIR" "$FO_RT/lock" "$TS_RT/lock" "$ST_RT/lock" /tmp/asn_progress.txt
    st_cleanup 2>/dev/null                                   # temporary rules / route of an interrupted speed test
    echo "Locks removed."
    fo_cron_sync >/dev/null 2>&1; fo_round_safe >/dev/null 2>&1
    ts_ensure_loop >/dev/null 2>&1
    [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
    echo "Done. If a rule rebuild was stopped, apply the rules again (menu [7] or WebUI)."
}

# ---------- shortcut: "asn" starts ASN Manager (alias for the SSH login, link in /opt/bin when Entware is there) ----------
SC_NAME="asn"
SC_PROFILE="/jffs/configs/profile.add"       # the firmware appends this file to /etc/profile at boot
SC_MARK="# ASNmanager shortcut"
SC_OFF="$ADDON_DIR/shortcut_off"             # exists = the user turned the shortcut off
SC_LINK="/opt/bin/$SC_NAME"
sc_line() { echo "alias $SC_NAME='$SCRIPT_PATH' $SC_MARK"; }
sc_has() { grep -q "$SC_MARK\$" "$1" 2>/dev/null; }
sc_link_ours() { [ -L "$SC_LINK" ] && [ "$(readlink -f "$SC_LINK" 2>/dev/null)" = "$SCRIPT_PATH" ]; }
# prints what already uses the name "asn" (a program or an alias of the user) - it is left alone
sc_taken() {
    for sc_d in /opt/bin /opt/sbin /usr/bin /usr/sbin /bin /sbin; do
        [ -e "$sc_d/$SC_NAME" ] || [ -L "$sc_d/$SC_NAME" ] || continue
        [ "$(readlink -f "$sc_d/$SC_NAME" 2>/dev/null)" = "$SCRIPT_PATH" ] && continue
        echo "$sc_d/$SC_NAME"; return 0
    done
    grep -E "^[[:space:]]*alias[[:space:]]+$SC_NAME=" "$SC_PROFILE" 2>/dev/null | grep -v "$SC_MARK\$" | grep -q . && { echo "$SC_PROFILE"; return 0; }
    return 1
}
sc_on() {
    sc_by=$(sc_taken) && { echo "Shortcut \"$SC_NAME\" not set: $sc_by already uses that name."; return 1; }
    rm -f "$SC_OFF"
    mkdir -p /jffs/configs
    if ! sc_has "$SC_PROFILE"; then
        [ -s "$SC_PROFILE" ] && [ -n "$(tail -c 1 "$SC_PROFILE")" ] && echo >> "$SC_PROFILE"
        sc_line >> "$SC_PROFILE"
    fi
    # also for logins before the next reboot (the firmware builds /etc/profile at boot only)
    [ -w /etc/profile ] && ! sc_has /etc/profile && sc_line >> /etc/profile
    [ -d /opt/bin ] && [ -w /opt/bin ] && ln -sf "$SCRIPT_PATH" "$SC_LINK" 2>/dev/null
    echo "Shortcut set: type  $SC_NAME  (new SSH login$(sc_link_ours && echo ", or right away in every shell"))."
}
# remove everything the shortcut put in place (also used by the uninstall)
sc_remove() {
    for sc_f in "$SC_PROFILE" /etc/profile; do sc_has "$sc_f" && sed -i "/$SC_MARK\$/d" "$sc_f" 2>/dev/null; done
    [ -f "$SC_PROFILE" ] && [ -z "$(grep -v '^[[:space:]]*$' "$SC_PROFILE")" ] && rm -f "$SC_PROFILE"
    sc_link_ours && rm -f "$SC_LINK"
    return 0
}
sc_off() { sc_remove; mkdir -p "$ADDON_DIR"; : > "$SC_OFF"; echo "Shortcut \"$SC_NAME\" removed."; }
# quiet and cheap: sets the shortcut up when it is missing (install, update, menu start), unless the user turned it off
sc_ensure() {
    [ -f "$SC_OFF" ] && return 0
    sc_has "$SC_PROFILE" && { [ ! -d /opt/bin ] || [ ! -w /opt/bin ] || sc_link_ours; } && return 0
    sc_on >/dev/null 2>&1
    return 0
}
sc_status() {
    if [ -f "$SC_OFF" ]; then echo "Shortcut \"$SC_NAME\": off ($(basename "$SCRIPT_PATH") shortcut on)"; return 0; fi
    if sc_has "$SC_PROFILE"; then echo "Shortcut \"$SC_NAME\": on (alias in $SC_PROFILE$(sc_link_ours && echo ", link $SC_LINK"))"
    elif sc_by=$(sc_taken); then echo "Shortcut \"$SC_NAME\": not set - $sc_by already uses that name"
    else echo "Shortcut \"$SC_NAME\": not set ($(basename "$SCRIPT_PATH") shortcut on)"; fi
}

# ---------- install (also called by the one-line installer) ----------
cli_install() {
    chmod 755 "$SCRIPT_PATH" 2>/dev/null
    [ -f "$ASN_FILE" ] || : > "$ASN_FILE"
    webui_auto
    sm_hook_sync
    sc_ensure
    echo "ASN Manager v${SCRIPT_VERSION} installed: $SCRIPT_PATH"
    sc_has "$SC_PROFILE" && echo "Shortcut: in a new SSH login just type  $SC_NAME"
    if [ -t 0 ] && [ -t 1 ]; then sleep 1; exec "$SCRIPT_PATH"; fi
    echo "Open the menu with: $SCRIPT_PATH"
}

# ---------- amtm: "amtmupdate check" -> 0 = amtm may update this script; "amtmupdate" -> update, exit 0 / 1 ----------
cli_amtmupdate() {
    echo "  i  Running function amtmupdate"
    au_out=$(cli_update 2>&1); au_rc=$?
    au_ver=$(sed -n 's/^version=//p' "$SCRIPT_PATH" 2>/dev/null | head -n 1)
    if [ $au_rc -eq 0 ]; then
        echo "  ✔  ASN Manager ${au_ver:-$SCRIPT_VERSION} amtmupdate complete"
        return 0
    fi
    echo "  ✖  ASN Manager amtmupdate failed: $(echo "$au_out" | tail -n 1)"
    return 1
}

# =====================================================================
#  Speed test of one target interface (manual). The test traffic is sent from the address of the interface; a
#  temporary routing rule (priority 9860, removed afterwards) makes it leave through exactly that interface.
#  Download and upload each run for ST_SECS seconds with ST_STREAMS parallel connections to speed.cloudflare.com,
#  latency is measured with ping. Results stay in RAM.
# =====================================================================
ST_RT="/tmp/${WEBUI_NS}-speed"
ST_PRIO=9860
ST_DOWN_URL=${ST_DOWN_URL:-"https://speed.cloudflare.com/__down?bytes=50000000"}
ST_UP_URL=${ST_UP_URL:-"https://speed.cloudflare.com/__up"}
ST_PING=${ST_PING:-1.1.1.1}
ST_SECS=${ST_SECS:-8}
ST_STREAMS=${ST_STREAMS:-4}

st_cleanup() {
    while ip rule del prio "$ST_PRIO" 2>/dev/null; do :; done
    while ip rule del prio "$((ST_PRIO + 1))" 2>/dev/null; do :; done
    if [ -f "$ST_RT/route" ]; then
        read -r sc_dev sc_tab < "$ST_RT/route"
        [ -n "$sc_dev" ] && ip route del default dev "$sc_dev" table "$sc_tab" 2>/dev/null
        rm -f "$ST_RT/route"
    fi
    rm -f "$ST_RT/up.bin" "$ST_RT"/s_*
}

# one connection of the test: repeats the request until the time is up, writes "<bytes> <seconds>" lines
st_stream() {
    ss_end=$(( $(date +%s) + ST_SECS ))
    while :; do
        ss_left=$(( ss_end - $(date +%s) )); [ $ss_left -lt 1 ] && break
        if [ "$1" = "d" ]; then
            ss_r=$(curl -s -k --interface "$st_ip" --connect-timeout 5 -m "$ss_left" -o /dev/null -w '%{size_download} %{time_total}' "$ST_DOWN_URL" 2>/dev/null)
        else
            ss_r=$(curl -s -k --interface "$st_ip" --connect-timeout 5 -m "$ss_left" -X POST --data-binary "@$ST_RT/up.bin" -H 'Content-Type: application/octet-stream' -o /dev/null -w '%{size_upload} %{time_total}' "$ST_UP_URL" 2>/dev/null)
        fi
        echo "$ss_r" >> "$ST_RT/s_$1$2"
        case "$ss_r" in ""|"0 "*) break ;; esac
    done
}

# sum over the connections of "bytes / seconds"
st_sum() { for sm_f in "$ST_RT"/s_$1*; do [ -f "$sm_f" ] && awk '{ b += $1; t += $2 } END { if (t > 0) printf "%.0f\n", b / t }' "$sm_f"; done | awk '{ s += $1 } END { printf "%.0f", s }'; }

st_run() {
    st_t=$(norm_dest "$1") || { echo "Invalid target '$1'"; return 1; }
    mkdir -p "$ST_RT"
    if ! mkdir "$ST_RT/lock" 2>/dev/null; then
        [ -n "$(find "$ST_RT/lock" -maxdepth 0 -mmin +3 2>/dev/null)" ] || { echo "A speed test is already running."; return 1; }
        rm -rf "$ST_RT/lock"; mkdir "$ST_RT/lock" 2>/dev/null || return 1
    fi
    st_err=""; st_down=0; st_up=0; st_lat=""; st_ip=""
    check_iface_up "$st_t" || st_err="offline"
    st_dev=$(get_ifname "$st_t")
    if [ -z "$st_err" ]; then
        st_ip=$(ip -4 -o addr show dev "$st_dev" 2>/dev/null | awk '{ split($4, a, "/"); print a[1]; exit }')
        [ -n "$st_ip" ] || st_err="noaddr"
    fi
    if [ -z "$st_err" ]; then
        st_tab=$(fo_tname "$(fo_info "$st_t" | cut -d' ' -f1)")
        st_cleanup
        # a VPN client without ASN rules has no default route in its table yet
        if [ -z "$(ip route show table "$st_tab" 2>/dev/null)" ]; then
            ip route add default dev "$st_dev" table "$st_tab" 2>/dev/null && echo "$st_dev $st_tab" > "$ST_RT/route"
        fi
        ip rule add from "$st_ip/32" lookup "$st_tab" prio "$ST_PRIO" 2>/dev/null || st_err="rule"
        # if that table has no usable route the test must fail - never fall back to another interface
        [ -n "$st_err" ] || ip rule add from "$st_ip/32" unreachable prio "$((ST_PRIO + 1))" 2>/dev/null
    fi
    if [ -z "$st_err" ]; then
        st_via=$(ip route get "$ST_PING" from "$st_ip" 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p' | head -n 1)
        [ "$st_via" = "$st_dev" ] || st_err="route"
    fi
    if [ -z "$st_err" ]; then
        st_lat=$(ping -c 4 -W 2 -I "$st_ip" "$ST_PING" 2>/dev/null | sed -n 's/.*= [0-9.]*\/\([0-9.]*\)\/.*/\1/p')
        si=1; while [ $si -le "$ST_STREAMS" ]; do st_stream d $si & si=$((si + 1)); done; wait
        st_down=$(st_sum d)
        head -c 8000000 /dev/urandom > "$ST_RT/up.bin" 2>/dev/null
        si=1; while [ $si -le "$ST_STREAMS" ]; do st_stream u $si & si=$((si + 1)); done; wait
        st_up=$(st_sum u)
        [ "${st_down:-0}" -gt 0 ] || [ "${st_up:-0}" -gt 0 ] || st_err="fail"
    fi
    st_cleanup
    printf '%s %s %s %s %s\n' "${st_down:-0}" "${st_up:-0}" "${st_lat:-0}" "$(date +%s)" "${st_err:--}" > "$ST_RT/res_$st_t"
    rm -rf "$ST_RT/lock"
    st_export
    case "$st_err" in
        "")      echo "$st_t: down $(awk -v b="$st_down" 'BEGIN { printf "%.1f", b * 8 / 1000000 }') Mbit/s, up $(awk -v b="$st_up" 'BEGIN { printf "%.1f", b * 8 / 1000000 }') Mbit/s, ping ${st_lat:--} ms" ;;
        offline) echo "$st_t: the interface is offline - no speed test possible."; return 1 ;;
        noaddr)  echo "$st_t: the interface has no IPv4 address - no speed test possible."; return 1 ;;
        rule)    echo "$st_t: could not set up the temporary routing rule."; return 1 ;;
        route)   echo "$st_t: no usable route through this interface (tunnel down?) - no speed test possible."; return 1 ;;
        *)       echo "$st_t: no data could be transferred through this interface (no internet or the test server is not reachable)."; return 1 ;;
    esac
}

st_export() {
    [ -d "$WEB_DIR" ] || return 0
    {
        printf '{"res":{'
        for sx_f in "$ST_RT"/res_*; do
            [ -f "$sx_f" ] || continue
            read -r sx_d sx_u sx_l sx_ts sx_e < "$sx_f"
            printf '%s"%s":{"d":%s,"u":%s,"l":%s,"ts":%s,"e":"%s"}' "${sx_n:+,}" "${sx_f##*/res_}" "${sx_d:-0}" "${sx_u:-0}" "${sx_l:-0}" "${sx_ts:-0}" "${sx_e:--}"
            sx_n=1
        done
        printf '}}\n'
    } > "$WEB_DIR/speedtest.js.tmp" && mv -f "$WEB_DIR/speedtest.js.tmp" "$WEB_DIR/speedtest.js"
    sx_n=""
}

# speedtest <TARGET|all>
st_cli() {
    [ -n "$1" ] || { echo "Usage: speedtest <TARGET|all>   e.g. speedtest WGC1"; return 1; }
    if [ "$1" = "all" ]; then
        for sa_d in $VALID_DESTS; do check_iface_up "$sa_d" && { st_run "$sa_d"; }; done
        return 0
    fi
    st_run "$1"
}

# =====================================================================
#  Tunnel protection: the server address of every VPN client always uses the normal routing table (WAN).
#  An "ip rule to <server> lookup main" with a higher priority than all ASN rules (and than a failover "Block")
#  keeps a tunnel from being routed into itself, e.g. when an ASN for "all devices" contains the VPN server.
#  Server names are resolved and cached for an hour. Runs after "apply", with the routing check and at the end
#  of every worker run.
# =====================================================================
EP_PRIO=9880
EP_CACHE="/tmp/${WEBUI_NS}-ep.txt"

# "<ip> <client>" for every configured VPN client
ep_list() {
    # the configured servers are read every time (cheap) - a new or changed VPN client is protected right away;
    # only the name resolution is reused for an hour while the configuration stays the same
    ep_raw=$(for ep_u in 1 2 3 4 5; do
        ep_h=$(nvram get "wgc${ep_u}_ep_addr" 2>/dev/null); [ -n "$ep_h" ] && echo "WGC$ep_u $ep_h"
        ep_h=$(nvram get "vpn_client${ep_u}_addr" 2>/dev/null); [ -n "$ep_h" ] && echo "OVPN$ep_u $ep_h"
    done)
    if [ -f "$EP_CACHE" ] && [ "$ep_raw" = "$(cat "$EP_CACHE.src" 2>/dev/null)" ] && [ -z "$(find "$EP_CACHE" -mmin +60 2>/dev/null)" ]; then
        cat "$EP_CACHE"; return 0
    fi
    echo "$ep_raw" | while read -r ep_who ep_h; do
        [ -n "$ep_h" ] || continue
        if is_valid_ip "$ep_h"; then echo "$ep_h $ep_who"
        else
            nsl "$ep_h" 2>/dev/null | awk -v w="$ep_who" '/^Name:/ { n = 1 }
                n && /^Address/ { for (i = 2; i <= NF; i++) if ($i ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) print $i, w }'
        fi
    done | sort -u > "$EP_CACHE.tmp" && mv -f "$EP_CACHE.tmp" "$EP_CACHE"
    echo "$ep_raw" > "$EP_CACHE.src"
    cat "$EP_CACHE"
}

ep_guard_sync() {
    sm_on && return 0
    ep_want=$(ep_list | cut -d' ' -f1 | sort -u)
    ep_have=$(ip rule show 2>/dev/null | awk -v p="$EP_PRIO:" '$1 == p { for (i = 1; i <= NF; i++) if ($i == "to") print $(i + 1) }' | sed 's#/32$##' | sort -u)
    [ "$ep_want" = "$ep_have" ] && return 0
    while ip rule del prio "$EP_PRIO" 2>/dev/null; do :; done
    for ep_ip in $ep_want; do ip rule add to "$ep_ip/32" lookup main prio "$EP_PRIO" 2>/dev/null; done
    return 0
}

ep_show() {
    ep_guard_sync
    [ -s "$EP_CACHE" ] || { echo "No VPN client with a server address found."; return 0; }
    while read -r ep_ip ep_who; do echo "[OK]   VPN server $ep_ip ($ep_who) always goes via WAN"; done < "$EP_CACHE"
}

ep_purge() { while ip rule del prio "$EP_PRIO" 2>/dev/null; do :; done; rm -f "$EP_CACHE" "$EP_CACHE.tmp" "$EP_CACHE.src"; }

# =====================================================================
#  Failover: a chain per target interface, e.g. WGC1=WGC2,WAN1 or WGC1=WGC2,BLOCK.
#  Every 30 s each interface of a chain is probed (address + ping through the interface); after 2 failed probes
#  in a row it counts as down, after 2 good ones as up again. The ip rule of the target's fwmark is pointed at the
#  routing table of the first working member - the ASN sets and marking rules stay untouched. BLOCK = no traffic
#  (kill switch). If nothing in the chain works, the rule stays on the target. Config on /jffs, state in RAM.
# =====================================================================
FO_CONF="$ADDON_DIR/failover.conf"
FO_RT="/tmp/${WEBUI_NS}-fo"
FO_PROBES=${FO_PROBES:-"1.1.1.1 9.9.9.9"}
FO_INTERVAL=${FO_INTERVAL:-30}
FO_HOOK="ASNmanager-Failover"
FO_SELF_PRIO=9870      # "iif lo fwmark X lookup main": the router itself is not blocked (updates, downloads, checks)

fo_info() {   # table fwmark prio - same values as the worker
    case "$1" in
        WAN|WAN1) echo "254 0x8000 9990" ;; WAN2) echo "216 0x7200 9890" ;;
        OVPN1) echo "111 0x1000 9991" ;; OVPN2) echo "112 0x2000 9992" ;; OVPN3) echo "113 0x3000 9993" ;; OVPN4) echo "114 0x4000 9994" ;; OVPN5) echo "115 0x5000 9995" ;;
        WGC1) echo "211 0x6100 9996" ;; WGC2) echo "212 0x6200 9997" ;; WGC3) echo "213 0x6300 9998" ;; WGC4) echo "214 0x6400 9999" ;; WGC5) echo "215 0x6500 10000" ;;
    esac
}
# devices in the VPN Director on a target that is down go with its failover too: its rules (enabled, with a device or
# destination) are copied with the table of the line in use, before the VPN Director (11xxx/12xxx, also before its kill
# switch) - the list of the VPN Director itself is not changed. The router's own rule (e.g. Unbound through a VPN) goes
# along, so the normal DNS keeps working. Removed again as soon as the target works.
FO_VPND_PRIO=10700
# routing table of the firmware for a line (the VPN Director's own: wgc1 ... / ovpnc1 ..., main for WAN)
fo_fwtable() {
    case "$1" in
        WAN|WAN1) echo main ;;
        WGC[1-5]) ff_t=wgc${1#WGC} ;;
        OVPN[1-5]) ff_t=ovpnc${1#OVPN} ;;
        *) return 1 ;;
    esac
    [ -n "$ff_t" ] || return 1
    # only when the firmware has it filled (the line runs); otherwise no rule - the VPN Director decides as before.
    # A VPN table must route through its tunnel (0.0.0.0/1 or default via its device) - its "default via WAN" alone is not enough
    case "$ff_t" in
        main) ip route show table main 2>/dev/null | grep -q '^default' || { ff_t=""; return 1; } ;;
        *)    ff_d=$(get_ifname "$1"); [ -n "$ff_d" ] || { ff_t=""; return 1; }
              ip route show table "$ff_t" 2>/dev/null | grep -qE "^(default|0\.0\.0\.0/1) .*dev $ff_d( |\$)" || { ff_t=""; return 1; } ;;
    esac
    echo "$ff_t"; ff_t=""
}
FO_VPND_FLAG="$ADDON_DIR/fo_vpnd"                 # option: the VPN Director follows the failover (off by default)
fo_vpnd_on() { [ -f "$FO_VPND_FLAG" ]; }
fo_vpnd_set() {
    case "$1" in
        on)  mkdir -p "$ADDON_DIR"; : > "$FO_VPND_FLAG" ;;
        off) rm -f "$FO_VPND_FLAG" ;;
        *)   echo "VPN Director follows the failover: $(fo_vpnd_on && echo on || echo off)"; return 0 ;;
    esac
    fo_vpnd_sync; fo_export
    if dnsd_on; then ( "$SCRIPT_PATH" dnsfollow sync >/dev/null 2>&1 & ); fi
    echo "VPN Director follows the failover: $1."
}
# Kill switch per line (option, off by default): when a VPN line of ASN Manager is down and no fallback of the failover
# works, the traffic of its entries is blocked instead of taking the normal way (WAN or the VPN Director).
# Own routing table of the line: a second default route "unreachable" (metric 4096) - while the tunnel runs its own
# default route wins, when the tunnel is gone the lookup ends there (no fall-through to the next rules).
# A table the firmware uses as well (/etc/iproute2/rt_tables): an "unreachable" rule for the mark at KS_PRIO instead.
KS_FLAG="$ADDON_DIR/killswitch"
KS_PRIO=10690
ks_on() { [ -f "$KS_FLAG" ]; }
ks_shared() { awk -v t="$1" '$1 == t { f = 1 } END { exit !f }' /etc/iproute2/rt_tables 2>/dev/null; }
# blocks set / taken away to match the option and the lines that have rules of ASN Manager
ks_sync() {
    ks_rules=$(ip rule show 2>/dev/null)
    ks_hook_sync
    for ks_t in OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
        ks_i=$(get_target_info "$ks_t"); ks_tab=${ks_i%% *}; ks_m=$(echo "$ks_i" | cut -d' ' -f2)
        ks_want=0
        if ks_on && ! sm_on && echo "$ks_rules" | grep -q "fwmark ${ks_m}/${MARK_MASK} "; then ks_want=1; fi
        if ks_shared "$ks_tab"; then
            ks_has=0; echo "$ks_rules" | grep -q "^${KS_PRIO}:.*fwmark ${ks_m}/${MARK_MASK} unreachable" && ks_has=1
            if [ $ks_want -eq 1 ] && [ $ks_has -eq 0 ]; then ip rule add fwmark "$ks_m/$MARK_MASK" unreachable prio "$KS_PRIO" 2>/dev/null
            elif [ $ks_want -eq 0 ] && [ $ks_has -eq 1 ]; then ip rule del fwmark "$ks_m/$MARK_MASK" unreachable prio "$KS_PRIO" 2>/dev/null; fi
        else
            ks_has=0; ip route show table "$ks_tab" 2>/dev/null | grep -q '^unreachable default' && ks_has=1
            if [ $ks_want -eq 1 ] && [ $ks_has -eq 0 ]; then ip route add unreachable default metric 4096 table "$ks_tab" 2>/dev/null
            elif [ $ks_want -eq 0 ] && [ $ks_has -eq 1 ]; then ip route del unreachable default metric 4096 table "$ks_tab" 2>/dev/null; fi
        fi
    done
    return 0
}
# service-event: a VPN client is started again (provider reconnect, GUI) - its table of ASN Manager gets its route back
# at once (6 and 20 s later) instead of at the next check (up to 5 minutes: until then its entries took the normal way,
# with the kill switch they were blocked). Only while lines of ASN Manager go over a VPN.
KS_HOOK="ASNmanager-Routes"
ks_hook_sync() {
    if echo "$ks_rules" | grep -qE "fwmark 0x[1-6][0-9a-f]00/${MARK_MASK} " && [ -f "$SCRIPT_PATH" ]; then
        grep "# ${KS_HOOK}\$" "$SERVICE_EVENT" 2>/dev/null | grep -q 'routes wait' && return 0
        ensure_script "$SERVICE_EVENT"
        sed -i "/# ${KS_HOOK}\$/d" "$SERVICE_EVENT" 2>/dev/null                      # an older form of the line
        echo 'case "$2" in wgc*|vpnclient*|wireguard*) '"$SCRIPT_PATH"' routes wait </dev/null >/dev/null 2>&1 & ;; esac # '"${KS_HOOK}" >> "$SERVICE_EVENT"
    elif [ -f "$SERVICE_EVENT" ] && grep -q "# ${KS_HOOK}\$" "$SERVICE_EVENT"; then
        sed -i "/# ${KS_HOOK}\$/d" "$SERVICE_EVENT"
    fi
}
# after a VPN client was started again (the firmware restarts ALL WireGuard clients when one is switched in the GUI, one
# after the other - that can take a minute): put the route of every ASN Manager table back as soon as its tunnel is up,
# every 4 s, up to 2 minutes, until no line that is switched on is missing its route. One waiter at a time.
rt_heal_wait() {
    sm_on && return 0
    rw_l=/tmp/${WEBUI_NS}-routes.wait
    rw_o=$(cat "$rw_l" 2>/dev/null); [ -n "$rw_o" ] && [ "$rw_o" != "$$" ] && [ -d "/proc/$rw_o" ] && return 0
    echo $$ > "$rw_l"
    sleep 3
    rw_i=0
    while [ $rw_i -lt 30 ]; do
        nv_refresh; rt_heal
        rw_miss=""; rw_rules=$(ip rule show 2>/dev/null)
        for rw_t in OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
            rw_i2=$(get_target_info "$rw_t"); rw_tab=${rw_i2%% *}; rw_m=$(echo "$rw_i2" | cut -d' ' -f2)
            echo "$rw_rules" | grep -q "fwmark ${rw_m}/${MARK_MASK} " || continue
            case "$rw_t" in WGC*) [ "$(nvram get "wgc${rw_t#WGC}_enable" 2>/dev/null)" = "1" ] || continue ;;
                            OVPN*) [ "$(nvram get "vpn_client${rw_t#OVPN}_state" 2>/dev/null)" = "0" ] && continue ;; esac
            ip route show table "$rw_tab" 2>/dev/null | grep -q '^default' || rw_miss="$rw_miss $rw_t"
        done
        [ -z "$rw_miss" ] && break
        rw_i=$((rw_i + 1)); sleep 4
    done
    [ -n "$rw_miss" ] && logger -t ASNmanager "Routing: after a VPN restart still no tunnel for$rw_miss after 2 minutes - the check every 5 minutes keeps trying"
    rm -f "$rw_l"
    return 0
}
ks_clear() {
    [ -f "$SERVICE_EVENT" ] && sed -i "/# ${KS_HOOK}\$/d" "$SERVICE_EVENT"
    while ip rule del prio "$KS_PRIO" 2>/dev/null; do :; done
    for ks_t in OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
        ks_tab=$(get_target_info "$ks_t" | cut -d' ' -f1)
        ks_shared "$ks_tab" || ip route del unreachable default metric 4096 table "$ks_tab" 2>/dev/null
    done
    return 0
}
ks_set() {
    case "$1" in
        on)  mkdir -p "$ADDON_DIR"; : > "$KS_FLAG"
             echo "Kill switch: on - the entries of a VPN line that is down (and has no working fallback) are blocked."
             # lines that are down right now get their rules only with a new build
             echo "Applying the rules again (also for lines that are down right now) ..."; cli_apply cache >/dev/null 2>&1 ;;
        off) rm -f "$KS_FLAG"; echo "Kill switch: off - the entries of a VPN line that is down take the normal way (VPN Director / WAN)." ;;
        *)   echo "Kill switch: $(ks_on && echo on || echo off)"; return 0 ;;
    esac
    ks_sync; fo_export
    return 0
}

# enabled VPN Director rules per line: "LINE count" (for the page)
fo_vpnd_counts() {
    [ -r "$VPND_FILE" ] || return 0
    tr '<' '\n' < "$VPND_FILE" | awk -F'>' '$1 == "1" && ($3 != "" || $4 != "") { i = toupper($5); if (i == "WAN") i = "WAN1"; n[i]++ } END { for (i in n) print i, n[i] }'
}
fo_vpnd_sync() {
    sm_on && return 0
    mkdir -p "$FO_RT"; fv_new="$FO_RT/vpnd.new"; : > "$fv_new"
    if [ -s "$FO_CONF" ] && fo_vpnd_on && [ -r "$VPND_FILE" ]; then
        fo_active_map | while read -r fv_t fv_a; do
            # the table of the firmware for that line (it holds the LAN routes as well, like the VPN Director uses it) -
            # never the routing table of ASN Manager (default route only: the router itself would answer into the tunnel)
            if [ "$fv_a" = "BLOCK" ]; then fv_to="unreachable"
            else fv_tab=$(fo_fwtable "$fv_a"); [ -n "$fv_tab" ] || continue; fv_to="lookup $fv_tab"; fi
            tr '<' '\n' < "$VPND_FILE" | awk -F'>' -v t="$fv_t" '$1 == "1" { i = toupper($5); if (i == "WAN") i = "WAN1"
                if (i == t && ($3 != "" || $4 != "")) print $3 ">" $4 }' |
            while IFS='>' read -r fv_s fv_d; do echo "${fv_s:-all}>${fv_d:-all}>$fv_to>$fv_t>$fv_a"; done
        done > "$fv_new"
    fi
    if cmp -s "$fv_new" "$FO_RT/vpnd.rules" 2>/dev/null && [ "$(ip rule show 2>/dev/null | grep -c "^${FO_VPND_PRIO}:")" = "$(grep -c . "$fv_new")" ] &&
       { [ ! -s "$fv_new" ] || ip rule show 2>/dev/null | grep -q "^$((FO_VPND_PRIO - 1)):"; }; then
        rm -f "$fv_new"; return 0
    fi
    while ip rule del prio "$FO_VPND_PRIO" 2>/dev/null; do :; done
    while ip rule del prio $((FO_VPND_PRIO - 1)) 2>/dev/null; do :; done
    # first: everything the main table reaches without its default route (LAN, guest networks, VPN server clients, the
    # WAN network) stays as it is - only internet traffic follows the failover. Prefix length 1: a VPN that sets its
    # routes as 0.0.0.0/1 + 128.0.0.0/1 (like the firmware does in its own tables) must not catch everything in main
    [ -s "$fv_new" ] && ip rule add lookup main suppress_prefixlength 1 prio $((FO_VPND_PRIO - 1)) 2>/dev/null
    while IFS='>' read -r fv_s fv_d fv_to fv_t fv_a; do
        [ "$fv_s" = "all" ] && [ "$fv_d" = "all" ] && continue          # never a rule for everything
        set --; [ "$fv_s" != "all" ] && set -- from "$fv_s"; [ "$fv_d" != "all" ] && set -- "$@" to "$fv_d"
        ip rule add "$@" $fv_to prio "$FO_VPND_PRIO" 2>/dev/null
    done < "$fv_new"
    fv_was=$(cut -d'>' -f4,5 "$FO_RT/vpnd.rules" 2>/dev/null | sort -u | tr '\n' ' ')
    mv -f "$fv_new" "$FO_RT/vpnd.rules"; ip route flush cache 2>/dev/null
    fv_now=$(cut -d'>' -f4,5 "$FO_RT/vpnd.rules" | sort -u | tr '\n' ' ')
    if [ -n "$fv_now" ]; then
        logger -t ASNmanager "Failover: $(grep -c . "$FO_RT/vpnd.rules") VPN Director rule(s) follow it ($(echo $fv_now | sed 's/>/ -> /g'))"
    elif [ -n "$fv_was" ]; then
        logger -t ASNmanager "Failover: VPN Director rules use their own lines again"
    fi
    return 0
}

# a line works again: open connections of its VPN Director devices that went another way meanwhile would stay on it
# until they end (the router keeps a connection on its way, hardware acceleration as well) - they are closed, the
# devices open them again through their own line. Meanwhile = the fallback (VPN Director follows) or WAN (the firmware
# sends them there without kill switch). $1 = line that works again, $2 = line it used meanwhile
fo_ct_reset() {
    if fo_vpnd_on; then fcr_l=$2; else fcr_l=WAN1; fi
    # the address the fallback had (the firmware restarts all WireGuard clients when one comes back - the fallback may
    # be down for a moment right now): remembered when the failover started
    fcr_ip=$(cat "$FO_RT/ctip_$1" 2>/dev/null)
    case "$fcr_l" in WAN*) fcr_ip="" ;; esac
    # this round and the next two (connections may still be on their way back)
    echo "$fcr_l $fcr_ip 3" > "$FO_RT/ctback_$1"
}
fo_ct_pending() {
    for fcp_f in "$FO_RT"/ctback_*; do
        [ -f "$fcp_f" ] || continue
        fcp_t=${fcp_f##*/ctback_}; read -r fcp_l fcp_ip fcp_n < "$fcp_f"
        case "$fcp_ip" in *.*) ;; *) fcp_n=$fcp_ip; fcp_ip="" ;; esac      # "line count" when no address was known
        case "$fcp_n" in ''|*[!0-9]*) fcp_n=1 ;; esac
        if [ "$(cat "$FO_RT/active_$fcp_t" 2>/dev/null)" = "$fcp_t" ]; then fo_ct_close "$fcp_t" "$fcp_l" back $fcp_ip; fcp_n=$((fcp_n - 1))
        else fcp_n=0; fi
        if [ $fcp_n -le 0 ]; then rm -f "$fcp_f" "$FO_RT/ctip_$fcp_t"; else echo "$fcp_l $fcp_ip $fcp_n" > "$fcp_f"; fi
    done
    return 0
}
# closes the connections of the VPN Director devices of line $1 that leave through line $2 ($3: back = $1 works
# again, moved = $1 is down and its devices go over the fallback now - those that went over WAN meanwhile, e.g. after a
# reboot before the failover took over, are closed and open again through the fallback)
fo_ct_close() {
    [ -r "$VPND_FILE" ] || return 0
    # by its path: "command -v" did not find it when cron started the script
    fr_ct=""; for fr_x in /usr/sbin/conntrack /sbin/conntrack /usr/bin/conntrack /opt/sbin/conntrack; do [ -x "$fr_x" ] && { fr_ct=$fr_x; break; }; done
    [ -n "$fr_ct" ] || { logger -t ASNmanager "Failover: conntrack not found - old connections of $1 are not closed"; return 0; }
    fr_l=$2
    case "$fr_l" in
        BLOCK|"") return 0 ;;
        *) [ -n "$4" ] && fr_ip=$4 ;;
    esac
    [ -n "$4" ] || case "$fr_l" in
        WAN|WAN1) fr_ip=$(nvram get wan0_ipaddr) ;;
        WAN2) fr_ip=$(nvram get wan1_ipaddr) ;;
        *) fr_ip=$(ip -4 addr show "$(get_ifname "$fr_l")" 2>/dev/null | awk '/inet / { split($2, a, "/"); print a[1]; exit }') ;;
    esac
    case "$fr_ip" in ''|0.0.0.0) [ "$3" = "back" ] && logger -t ASNmanager "Failover: $1 - address of $fr_l unknown right now, old connections checked again in the next round"; return 1 ;; esac
    fr_n=0
    for fr_s in $(tr '<' '\n' < "$VPND_FILE" | awk -F'>' -v t="$1" '$1 == "1" && $4 == "" { i = toupper($5); if (i == "WAN") i = "WAN1"
            if (i == t && $3 ~ /^[0-9.]+(\/32)?$/) { sub(/\/32$/, "", $3); print $3 } }'); do
        fr_c=$("$fr_ct" -D -s "$fr_s" -q "$fr_ip" 2>&1 | sed -n 's/.* \([0-9][0-9]*\) flow entries have been deleted.*/\1/p')
        fr_n=$((fr_n + ${fr_c:-0}))
    done
    if [ $fr_n -eq 0 ]; then
        logger -t ASNmanager "Failover: $1 - no open connection(s) of its devices via $fr_l ($fr_ip) left"
    else
        if [ "$3" = "moved" ]; then logger -t ASNmanager "Failover: $1 is down - $fr_n open connection(s) of its devices went via $fr_l: closed, they reconnect through the fallback"
        else logger -t ASNmanager "Failover: $1 works again - $fr_n open connection(s) of its devices still went via $fr_l: closed, they reconnect through $1"; fi
    fi
    return 0
}

# targets that are down and moved to another one right now: "target active" (active may be BLOCK)
fo_active_map() {
    [ -s "$FO_CONF" ] || return 0
    while IFS='=' read -r fa_t fa_ch; do
        [ -n "$fa_t" ] || continue
        fa_a=$(cat "$FO_RT/active_$fa_t" 2>/dev/null)
        [ -n "$fa_a" ] && [ "$fa_a" != "$fa_t" ] && echo "$fa_t $fa_a"
    done < "$FO_CONF"
    return 0
}
fo_tname() { case "$1" in 254) echo main ;; 253) echo default ;; 255) echo local ;; *) echo "$1" ;; esac; }

fo_probe() {
    [ "$1" = "BLOCK" ] && return 0
    check_iface_up "$1" || return 1
    pdev=$(get_ifname "$1"); [ -n "$pdev" ] || return 1
    for pip in $FO_PROBES; do ping -c 1 -W 2 -I "$pdev" "$pip" >/dev/null 2>&1 && return 0; done
    return 1
}

# up / down with hysteresis; counters in $FO_RT/h_<IF>: "<state> <good in a row> <failed in a row>"
fo_health() {
    hf="$FO_RT/h_$1"; hs=""; hok=0; hfl=0
    [ -f "$hf" ] && read -r hs hok hfl < "$hf"
    if fo_probe "$1"; then hok=$((hok + 1)); hfl=0; else hfl=$((hfl + 1)); hok=0; fi
    # a WireGuard client that is switched off in the WebUI is down at once - no second ping round. Only "switched off"
    # (wgcN_enable=0): when one client is switched on or off the firmware restarts all of them ("restart wgc"), their
    # interfaces are gone for a moment - that is no outage
    case "$1" in WGC[1-5]) [ $hfl -gt 0 ] && [ "$(nvram get "wgc${1#WGC}_enable" 2>/dev/null)" = "0" ] && hfl=2 ;; esac
    if [ -z "$hs" ]; then if [ $hok -gt 0 ]; then hs=up; else hs=down; fi
    elif [ "$hs" = "up" ] && [ $hfl -ge 2 ]; then hs=down
    elif [ "$hs" = "down" ] && [ $hok -ge 2 ]; then hs=up; fi
    echo "$hs $hok $hfl" > "$hf"
    echo "$hs"
}

# points the ip rule of target $1 at the table of $2 (or "unreachable" for BLOCK); only touches it if it differs
fo_set_rule() {
    pinfo=$(fo_info "$1"); [ -n "$pinfo" ] || return 1
    ptab=$(echo "$pinfo" | cut -d' ' -f1); pmark=$(echo "$pinfo" | cut -d' ' -f2); pprio=$(echo "$pinfo" | cut -d' ' -f3)
    if [ "$2" = "BLOCK" ]; then fr_want="unreachable"; wtab=""
    else wtab=$ptab; [ "$2" != "$1" ] && wtab=$(fo_info "$2" | cut -d' ' -f1); [ -n "$wtab" ] || return 1; fr_want="lookup $(fo_tname "$wtab")"; fi
    fr_cur=$(ip rule show 2>/dev/null | awk -v p="$pprio:" '$1 == p')
    if [ "$(echo "$fr_cur" | grep -c .)" = "1" ] && echo "$fr_cur" | grep -q "fwmark $pmark/$MARK_MASK $fr_want\$"; then return 0; fi
    while ip rule del prio "$pprio" 2>/dev/null; do :; done
    if [ -z "$wtab" ]; then ip rule add fwmark "$pmark/$MARK_MASK" prio "$pprio" unreachable
    else ip rule add from all fwmark "$pmark/$MARK_MASK" table "$wtab" prio "$pprio"; fi
}

# "Block" stops the devices only; the router's own traffic for this mark goes via WAN
fo_self_rule() {
    pmark=$(fo_info "$1" | cut -d' ' -f2); [ -n "$pmark" ] || return 0
    while ip rule del iif lo fwmark "$pmark/$pmark" prio "$FO_SELF_PRIO" 2>/dev/null; do :; done   # form before v3.4.0
    fs_has=$(ip rule show 2>/dev/null | grep -c "^${FO_SELF_PRIO}:.*iif lo.*fwmark $pmark/$MARK_MASK")
    if [ "$2" = "BLOCK" ]; then
        [ "$fs_has" -gt 0 ] || ip rule add iif lo fwmark "$pmark/$MARK_MASK" lookup main prio "$FO_SELF_PRIO" 2>/dev/null
    else
        while ip rule del iif lo fwmark "$pmark/$MARK_MASK" prio "$FO_SELF_PRIO" 2>/dev/null; do :; done
    fi
    return 0
}

# failover rounds from cron, WebUI and "apply" never run at the same time (waits up to 20 s, stale after 3 min)
fo_lock() {
    mkdir -p "$FO_RT"
    fl_i=0
    while ! mkdir "$FO_RT/lock" 2>/dev/null; do
        if [ -n "$(find "$FO_RT/lock" -maxdepth 0 -mmin +3 2>/dev/null)" ]; then rm -rf "$FO_RT/lock"; continue; fi
        fl_i=$((fl_i + 1)); [ $fl_i -ge 20 ] && return 1
        sleep 1
    done
    return 0
}
fo_unlock() { rmdir "$FO_RT/lock" 2>/dev/null; }
fo_round_safe() { [ -s "$FO_CONF" ] || return 0; fo_lock || return 0; fo_round; fo_unlock; }

# one probe round over all chains
fo_round() {
    sm_on && return 0
    [ -s "$FO_CONF" ] || return 0
    rt_heal
    mkdir -p "$FO_RT"
    fo_now=$(date +%s); fo_changed=0; fo_ct_old=""; fo_ct_mv=""
    for fo_i in $(sed 's/=/,/' "$FO_CONF" | tr ',' '\n' | grep -v '^$' | sort -u); do echo "$fo_i $(fo_health "$fo_i")"; done > "$FO_RT/health.txt"
    while IFS='=' read -r fo_t fo_ch; do
        [ -n "$(fo_info "$fo_t")" ] || continue
        fo_act=""
        for fo_c in $fo_t $(echo "$fo_ch" | tr ',' ' '); do
            [ "$(awk -v i="$fo_c" '$1 == i { print $2 }' "$FO_RT/health.txt")" = "up" ] && { fo_act=$fo_c; break; }
        done
        [ -n "$fo_act" ] || fo_act=$fo_t
        fo_old=$(cat "$FO_RT/active_$fo_t" 2>/dev/null)
        if [ "$fo_act" != "$fo_old" ]; then
            echo "$fo_act" > "$FO_RT/active_$fo_t"; echo "$fo_now" > "$FO_RT/since_$fo_t"; fo_changed=1
            if [ "$fo_act" = "$fo_t" ]; then [ -n "$fo_old" ] && { logger -t ASNmanager "Failover: $fo_t works again - traffic via $fo_t"; fo_ct_old="$fo_ct_old $fo_t:$fo_old"; }
            elif [ "$fo_act" = "BLOCK" ]; then logger -t ASNmanager "Failover: $fo_t is down - traffic for its ASNs is blocked"
            else logger -t ASNmanager "Failover: $fo_t is down - traffic for its ASNs goes via $fo_act"
                 case "$fo_act" in WAN*) ;; *) fo_ct_mv="$fo_ct_mv $fo_t"
                     ip -4 addr show "$(get_ifname "$fo_act")" 2>/dev/null | awk '/inet / { split($2, a, "/"); print a[1]; exit }' > "$FO_RT/ctip_$fo_t" ;; esac; fi
        fi
        fo_set_rule "$fo_t" "$fo_act"
        fo_self_rule "$fo_t" "$fo_act"
        if [ "$fo_act" != "$fo_t" ] && [ ! -s "$FO_RT/ctip_$fo_t" ]; then
            case "$fo_act" in WAN*|BLOCK) ;; *) ip -4 addr show "$(get_ifname "$fo_act")" 2>/dev/null | awk '/inet / { split($2, a, "/"); print a[1]; exit }' > "$FO_RT/ctip_$fo_t" ;; esac
        fi
    done < "$FO_CONF"
    fo_vpnd_sync
    # after the rules are back: close the connections that still use the way of the outage
    for fo_x in $fo_ct_old; do fo_ct_reset "${fo_x%%:*}" "${fo_x#*:}"; done; fo_ct_old=""
    fo_ct_pending
    if fo_vpnd_on; then for fo_x in $fo_ct_mv; do fo_ct_close "$fo_x" WAN1 moved; done; fi; fo_ct_mv=""
    fo_export
    [ $fo_changed -eq 1 ] && rc_check >/dev/null 2>&1
    # DNS follows: the names of the target that is down are looked up through the line in use (in the background:
    # the sync waits for its lock and may wait for AdGuard Home)
    if [ $fo_changed -eq 1 ] && { dnsf_on || dnsd_on; }; then ( "$SCRIPT_PATH" dnsfollow sync >/dev/null 2>&1 & ); fi
    return 0
}

# cron (every minute): two rounds, FO_INTERVAL seconds apart
fo_run_cron() {
    [ -s "$FO_CONF" ] || return 0
    nv_refresh
    fo_round_safe; sleep "$FO_INTERVAL"; fo_round_safe
}

fo_export() {
    [ -d "$WEB_DIR" ] || return 0
    {
        printf '{"ts":%s,"interval":%s,"chains":[' "$(date +%s)" "$FO_INTERVAL"
        fe_n=0
        { [ -f "$FO_CONF" ] && cat "$FO_CONF"; } | while IFS='=' read -r fe_t fe_ch; do
            [ -n "$(fo_info "$fe_t")" ] || continue
            [ $fe_n -gt 0 ] && printf ','
            fe_fb=$(echo "$fe_ch" | awk -F, '{ for (i = 1; i <= NF; i++) printf "%s\"%s\"", (i > 1 ? "," : ""), $i }')
            fe_act=$(cat "$FO_RT/active_$fe_t" 2>/dev/null); fe_since=$(cat "$FO_RT/since_$fe_t" 2>/dev/null)
            printf '{"t":"%s","fb":[%s],"active":"%s","since":%s}' "$fe_t" "$fe_fb" "$fe_act" "${fe_since:-0}"
            fe_n=$((fe_n + 1))
        done
        printf '],"health":{'
        awk '{ printf "%s\"%s\":\"%s\"", (NR > 1 ? "," : ""), $1, $2 }' "$FO_RT/health.txt" 2>/dev/null
        printf '},"vpnd":%d,"ks":%d,"vd":{' "$(fo_vpnd_on && echo 1 || echo 0)" "$(ks_on && echo 1 || echo 0)"
        fo_vpnd_counts | awk '{ printf "%s\"%s\":%d", (NR > 1 ? "," : ""), $1, $2 }'
        printf '},"vdmoved":%d}\n' "$(cat "$FO_RT/vpnd.rules" 2>/dev/null | grep -c .)"
    } > "$WEB_DIR/failover.js.tmp" && mv -f "$WEB_DIR/failover.js.tmp" "$WEB_DIR/failover.js"
}

fo_cron_sync() {
    if [ -s "$FO_CONF" ]; then
        cru a ASN_Failover "* * * * * $SCRIPT_PATH failover run" 2>/dev/null
        ensure_script "$SERVICES_START"
        grep -q "# ${FO_HOOK}\$" "$SERVICES_START" 2>/dev/null || echo "$SCRIPT_PATH failover cron >/dev/null 2>&1 # ${FO_HOOK}" >> "$SERVICES_START"
        # a VPN client is started / stopped (also by hand in the WebUI): check at once instead of at the next minute -
        # three rounds 5 s apart, so a line that works again has its two good rounds within about 15 s
        ensure_script "$SERVICE_EVENT"
        grep -q "# ${FO_HOOK}\$" "$SERVICE_EVENT" 2>/dev/null || echo 'case "$2" in wgc*|vpnclient*|wireguard*) (sleep 6; '"$SCRIPT_PATH"' failover once; sleep 5; '"$SCRIPT_PATH"' failover once; sleep 5; '"$SCRIPT_PATH"' failover once) </dev/null >/dev/null 2>&1 & ;; esac # '"${FO_HOOK}" >> "$SERVICE_EVENT"
    else
        cru d ASN_Failover 2>/dev/null
        [ -f "$SERVICES_START" ] && sed -i "/# ${FO_HOOK}\$/d" "$SERVICES_START"
        [ -f "$SERVICE_EVENT" ] && sed -i "/# ${FO_HOOK}\$/d" "$SERVICE_EVENT"
        rm -rf "$FO_RT"
    fi
}

# failover set <TARGET> [FALLBACK[,FALLBACK]]  - empty list removes the chain
fo_set() {
    fs_t=$(norm_dest "$1") || { echo "Invalid target '$1'"; return 1; }
    fs_ch=""; fs_cnt=0
    for fs_c in $(echo "$2" | tr ',;' '  '); do
        case "$fs_c" in BLOCK|block|Block) fs_c=BLOCK ;; *) fs_c=$(norm_dest "$fs_c") || { echo "Invalid fallback '$fs_c'"; return 1; } ;; esac
        [ "$fs_c" = "$fs_t" ] && { echo "A fallback cannot be the target itself."; return 1; }
        case ",$fs_ch," in *",$fs_c,"*) continue ;; esac
        case ",$fs_ch," in *",BLOCK,"*) echo "BLOCK must be the last fallback."; return 1 ;; esac
        fs_ch="${fs_ch:+$fs_ch,}$fs_c"; fs_cnt=$((fs_cnt + 1))
    done
    [ $fs_cnt -le 2 ] || { echo "At most two fallbacks."; return 1; }
    mkdir -p "$ADDON_DIR"; touch "$FO_CONF"
    sed -i "/^${fs_t}=/d" "$FO_CONF"
    if [ -n "$fs_ch" ]; then
        echo "${fs_t}=${fs_ch}" >> "$FO_CONF"
        rm -f "$FO_RT/active_$fs_t" "$FO_RT/since_$fs_t"
        fo_cron_sync
        fo_round_safe
        # ASNs of a target that was offline when the rules were applied have no marking rules yet: say so
        # (no automatic "apply" here - it can take minutes and would block every other action meanwhile)
        fs_hint=""
        if grep -qE "^[0-9]+:${fs_t}:" "$ASN_FILE" 2>/dev/null && ! iptables -t mangle -S PREROUTING 2>/dev/null | grep -qE -- "--match-set ASN[UD]?_${fs_t}_"; then
            fs_hint=" Apply the rules once - ${fs_t} has no active rules yet."
        fi
        echo "Failover for ${fs_t} saved: ${fs_t} -> $(echo "$fs_ch" | sed 's/,/ -> /g').${fs_hint}"
    else
        fo_set_rule "$fs_t" "$fs_t"; fo_self_rule "$fs_t" "$fs_t"
        rm -f "$FO_RT/active_$fs_t" "$FO_RT/since_$fs_t"
        [ -s "$FO_CONF" ] || rm -f "$FO_CONF"
        fo_vpnd_sync
        if dnsf_on || dnsd_on; then ( "$SCRIPT_PATH" dnsfollow sync >/dev/null 2>&1 & ); fi
        fo_cron_sync
        fo_export
        echo "Failover for ${fs_t} removed."
    fi
}

fo_show() {
    echo "Kill switch (VPN line down without a working fallback: block): $(ks_on && echo on || echo off)   (failover killswitch on|off)"
    [ -s "$FO_CONF" ] || { echo "No failover configured."; return 0; }
    echo "VPN Director follows the failover: $(fo_vpnd_on && echo on || echo off)   (failover vpnd on|off)"
    while IFS='=' read -r fw_t fw_ch; do
        fw_act=$(cat "$FO_RT/active_$fw_t" 2>/dev/null)
        echo "${fw_t} -> $(echo "$fw_ch" | sed 's/,/ -> /g')   active: ${fw_act:-(not checked yet)}"
    done < "$FO_CONF"
    [ -f "$FO_RT/health.txt" ] && sed 's/^/  /' "$FO_RT/health.txt"
    [ -s "$FO_RT/vpnd.rules" ] && awk -F'>' '{ printf "  VPN Director (%s is down): %s%s -> %s\n", $4, ($1 == "all" ? "" : "from " $1 " "), ($2 == "all" ? "" : "to " $2), $5 }' "$FO_RT/vpnd.rules"
    return 0
}

# complete removal (uninstall): ip rules are removed with the other rules
fo_purge() {
    cru d ASN_Failover 2>/dev/null
    ks_clear; rm -f "$KS_FLAG"
    while ip rule del prio "$FO_SELF_PRIO" 2>/dev/null; do :; done
    while ip rule del prio "$FO_VPND_PRIO" 2>/dev/null; do :; done
    while ip rule del prio $((FO_VPND_PRIO - 1)) 2>/dev/null; do :; done
    [ -f "$SERVICES_START" ] && sed -i "/# ${FO_HOOK}\$/d" "$SERVICES_START"
    [ -f "$SERVICE_EVENT" ] && sed -i "/# ${FO_HOOK}\$/d" "$SERVICE_EVENT"
    rm -rf "$FO_RT" "$FO_CONF" "$WEB_DIR/failover.js"
}

# =====================================================================
#  Routing check: does every ASN really leave through its target interface?
#  Per ASN: subnets loaded, MARK rule active, target interface up, and the kernel's own routing
#  decision for a sample address of the ASN with the rule's fwmark (ip route get <ip> mark <mark>).
#  With the traffic statistics on, the bytes counted on the target interface since the last check are
#  added (they can only be counted there if the packets really left through that interface).
#  Runs every 5 minutes (cron, only while the WebUI is installed), after "apply" and on demand.
# =====================================================================
RC_PREV="/tmp/${WEBUI_NS}-check.prev"
RC_HEALF="/tmp/${WEBUI_NS}-check.heal"

rc_info() {   # same fwmarks / tables as the worker
    case "$1" in
        WAN|WAN1) echo "254 0x8000" ;; WAN2) echo "216 0x7200" ;;
        OVPN1) echo "111 0x1000" ;; OVPN2) echo "112 0x2000" ;; OVPN3) echo "113 0x3000" ;; OVPN4) echo "114 0x4000" ;; OVPN5) echo "115 0x5000" ;;
        WGC1) echo "211 0x6100" ;; WGC2) echo "212 0x6200" ;; WGC3) echo "213 0x6300" ;; WGC4) echo "214 0x6400" ;; WGC5) echo "215 0x6500" ;;
    esac
}

# first usable address of the first prefix of the ASN (cache file, else the ipset)
rc_sample() {
    p=$(grep -m 1 '^[0-9]' "/jffs/scripts/asn_cache/${2}.txt" 2>/dev/null)
    [ -z "$p" ] && p=$(ipset list "$1" 2>/dev/null | awk '/^Members:/ { f = 1; next } f && NF { print $1; exit }')
    echo "$p" | awk -F'[./]' 'NF >= 4 {
        len = (NF >= 5) ? $5 + 0 : 32
        n = (($1 * 256 + $2) * 256 + $3) * 256 + $4
        if (len < 31) n = n + 1
        printf "%d.%d.%d.%d\n", int(n / 16777216), int(n / 65536) % 256, int(n / 256) % 256, n % 256 }'
}

# is there a marking rule that covers the sample address of this ASN? (one rule per ASN, or a combined set)
rc_rule_active() {
    echo "$rc_rules" | grep -q -- "--match-set $1 dst" && return 0
    for ru in $(echo "$rc_sets_u" | grep "^ASNU_${2}_"); do
        echo "$rc_rules" | grep -q -- "--match-set $ru dst" && ipset test "$ru" "$3" >/dev/null 2>&1 && return 0
    done
    return 1
}

rc_check() {
    : > "$RC_HEALF"
    nv_refresh
    rt_heal
    ep_guard_sync >/dev/null 2>&1
    [ -d "$(dirname "$WEB_DIR")" ] || return 0
    mkdir -p "$WEB_DIR" 2>/dev/null || return 0
    rc_rules=$(iptables -t mangle -S PREROUTING 2>/dev/null)
    rc_sets=$(ipset list -n 2>/dev/null | grep '^ASN_')
    rc_sets_u=$(ipset list -n 2>/dev/null | grep '^ASNU_')
    rc_now=$(date +%s)
    rc_pts=$(sed -n 's/^#ts=//p' "$RC_PREV" 2>/dev/null); case "$rc_pts" in ''|*[!0-9]*) rc_pts=0 ;; esac
    rc_stats=0
    { echo "#ts=$rc_now"
      if [ "$(ts_state)" = "enabled" ]; then
          ts_live | awk -F'\t' '{ split($1, k, "|"); if (k[4] == "" && k[3] ~ /^[0-9]+$/) b[k[2] "|" k[3]] += $3 } END { for (i in b) printf "%s\t%.0f\n", i, b[i] }'
      fi; } > "$RC_PREV.new"
    [ "$(ts_state)" = "enabled" ] && rc_stats=1
    rc_out="$WEB_DIR/check.js.tmp"
    printf '{"ts":%s,"stats":%s,"window":%s,"results":[' "$rc_now" "$rc_stats" "$([ "$rc_pts" -gt 0 ] && echo $((rc_now - rc_pts)) || echo 0)" > "$rc_out"
    rc_n=0
    while IFS=':' read -r asn rdest src_ip; do
        case "$asn" in ''|*[!0-9]*) continue ;; esac
        d=$(ts_nd "$rdest"); set="ASN_${rdest}_${asn}"
        dev=$(get_ifname "$d"); info=$(rc_info "$d"); mark=${info#* }
        [ -n "$info" ] || continue
        code=ok; got=""; sample=""
        exp=$(cat "$FO_RT/active_$d" 2>/dev/null); [ -n "$exp" ] || exp=$d     # failover active -> the fallback is expected
        xdev=$dev; [ "$exp" != "$d" ] && [ "$exp" != "BLOCK" ] && xdev=$(get_ifname "$exp")
        if ! echo "$rc_sets" | grep -qx "$set"; then code=nosubnets
        else
            sample=$(rc_sample "$set" "$asn")
            if [ -n "$sample" ] && cut -d' ' -f1 "$EP_CACHE" 2>/dev/null | grep -qx "$sample"; then
                sample=$(echo "$sample" | awk -F. '{ printf "%d.%d.%d.%d", $1, $2, $3, ($4 + 1) % 256 }')
            fi
            if [ -z "$sample" ] || ! ipset test "$set" "$sample" >/dev/null 2>&1; then code=nosubnets; sample=""
            elif [ "$exp" != "BLOCK" ] && ! check_iface_up "$exp"; then code=down
            elif ! rc_rule_active "$set" "$d" "$sample"; then code=norule
            elif [ "$exp" = "BLOCK" ]; then code=blocked
            else
                got=$(ip route get "$sample" mark "$mark" 2>/dev/null | head -n 1 | sed -n 's/.* dev \([^ ]*\).*/\1/p')
                if [ -z "$got" ]; then code=noroute
                elif [ "$got" != "$xdev" ]; then code=wrongdev
                elif [ "$exp" != "$d" ]; then code=failover; fi
            fi
        fi
        case "$code" in ok) state=ok ;; nosubnets|norule|failover|blocked) state=warn ;; *) state=fail ;; esac
        case "$code" in norule|wrongdev|noroute) echo "$code $d asn" >> "$RC_HEALF" ;; esac
        recent=-1
        if [ "$rc_stats" -eq 1 ]; then
            cur=$(awk -F'\t' -v k="$d|$asn" '$1 == k { print $2; exit }' "$RC_PREV.new")
            prv=$(awk -F'\t' -v k="$d|$asn" '$1 == k { print $2; exit }' "$RC_PREV" 2>/dev/null)
            if [ -n "$cur" ] && [ -n "$prv" ] && [ "$rc_pts" -gt 0 ]; then
                recent=$(awk -v a="$cur" -v b="$prv" 'BEGIN { d = a - b; printf "%.0f", (d >= 0 ? d : -1) }')
            fi
        fi
        dev=$(get_ifname "$d")                                   # check_iface_up overwrites $dev
        [ $rc_n -gt 0 ] && printf ',' >> "$rc_out"
        printf '{"asn":"%s","dest":"%s","src":"%s","state":"%s","code":"%s","dev":"%s","got":"%s","sample":"%s","recent":%s,"fo":"%s"}' \
            "$asn" "$d" "$(echo "$src_ip" | tr -cd '0-9.,')" "$state" "$code" "$dev" "$got" "$sample" "$recent" "$([ "$exp" != "$d" ] && echo "$exp")" >> "$rc_out"
        rc_n=$((rc_n + 1))
    done < "$ASN_FILE"
    cu_check_rows "$rc_out" "$rc_n"
    printf ']}\n' >> "$rc_out"
    mv -f "$rc_out" "$WEB_DIR/check.js"
    mv -f "$RC_PREV.new" "$RC_PREV"
    [ -n "$RC_HEAL" ] && rc_heal "$RC_HEALF"
    rm -f "$RC_HEALF"
    [ -n "$RC_HEAL" ] && ct_fix check
}

# Connections to addresses of the entries that run over another line than the entry says - opened before the address
# was learned (an answer from a DNS cache that did not pass dnsmasq), before a rule was built again or before a failover
# ended. A connection keeps its line until it ends; TV apps and streams keep theirs open for a long time and try again
# on the same way. They are closed, the device opens them again at once - now on the right line.
# The rules are evaluated like the firewall does it: excluded devices first, then the marking rules in their order (the
# first one whose set holds the address wins, rules for single devices only for them); the line of a connection is the
# address its answers go to (WAN address or tunnel address). $1 = why (check | apply), logged.
CTF_MAX=${CTF_MAX:-300}
ct_fix() {
    sm_on && return 0
    cf_ct=""; for cf_x in /usr/sbin/conntrack /sbin/conntrack /usr/bin/conntrack /opt/sbin/conntrack; do [ -x "$cf_x" ] && { cf_ct=$cf_x; break; }; done
    [ -n "$cf_ct" ] && [ -r /proc/net/nf_conntrack ] || return 0
    cf_d=/tmp/asnmanager-ctfix.$$; rm -rf "$cf_d"; mkdir -p "$cf_d"
    # marks -> targets
    for cf_t in $VALID_DESTS; do echo "$(get_target_info "$cf_t" | cut -d' ' -f2) $cf_t"; done > "$cf_d/marks"
    # rules in their order: "EX <net>" or "R <source|-> <set> <target>"
    iptables -t mangle -S PREROUTING 2>/dev/null | awk -v mf="$cf_d/marks" '
        BEGIN { while ((getline l < mf) > 0) { split(l, a, " "); m[a[1]] = a[2] } }
        { src = "-"; set = ""; mk = ""
          for (i = 1; i <= NF; i++) { if ($i == "-s") src = $(i + 1); if ($i == "--match-set" && $(i + 2) == "dst") set = $(i + 1); if ($i == "--set-xmark") mk = $(i + 1) }
          sub(/\/32$/, "", src); split(mk, k, "/")
          if (k[1] == "0xf00" && set == "" && src != "-") { print "EX", src; next }
          if (set != "" && (k[1] in m)) print "R", src, set, m[k[1]] }' > "$cf_d/rules"
    grep -q '^R ' "$cf_d/rules" || { rm -rf "$cf_d"; return 0; }
    # members of the sets of those rules: "set prefix"
    for cf_s in $(awk '$1 == "R" { print $3 }' "$cf_d/rules" | sort -u); do
        ipset list "$cf_s" 2>/dev/null | awk -v s="$cf_s" 'f && $1 ~ /^[0-9]/ { print s, $1 } /^Members:/ { f = 1 }'
    done > "$cf_d/sets"
    # the line a target is expected on (failover: the fallback in use) and whether it is up; addresses of the lines
    : > "$cf_d/exp"; : > "$cf_d/nat"
    for cf_t in $(awk '$1 == "R" { print $4 }' "$cf_d/rules" | sort -u); do
        cf_e=$(cat "$FO_RT/active_$cf_t" 2>/dev/null); [ -n "$cf_e" ] || cf_e=$cf_t
        [ "$cf_e" = "BLOCK" ] && continue
        check_iface_up "$cf_e" >/dev/null 2>&1 || continue
        echo "$cf_t $cf_e" >> "$cf_d/exp"
    done
    { echo "$(nvram get wan0_ipaddr) WAN1"; echo "$(nvram get wan1_ipaddr) WAN2"
      for cf_t in OVPN1 OVPN2 OVPN3 OVPN4 OVPN5 WGC1 WGC2 WGC3 WGC4 WGC5; do
          cf_v=$(get_ifname "$cf_t"); [ -n "$cf_v" ] || continue
          ip -4 addr show "$cf_v" 2>/dev/null | awk -v t="$cf_t" '/inet / { split($2, a, "/"); print a[1], t }'
      done; } | awk '$1 != "" && $1 != "0.0.0.0"' > "$cf_d/nat"
    # connections of LAN devices to public addresses: "device destination line" -> the ones on the wrong line
    awk -v rf="$cf_d/rules" -v sf="$cf_d/sets" -v ef="$cf_d/exp" -v nf="$cf_d/nat" -v lan="$(nvram get lan_ipaddr)" '
        function n(x,  a) { split(x, a, "."); return ((a[1] * 256 + a[2]) * 256 + a[3]) * 256 + a[4] }
        function inset(s, ip,  l, z, v) { v = n(ip); for (l = 32; l >= 1; l--) if ((s, l) in L) { z = 2 ^ (32 - l); if ((s, l, int(v / z)) in N) return 1 } return 0 }
        function innet(c, ip,  p, l, z) { split(c, p, "/"); l = (p[2] == "") ? 32 : p[2]; z = 2 ^ (32 - l); return int(n(p[1]) / z) == int(n(ip) / z) }
        function priv(x) { return x ~ /^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|127\.|169\.254\.|22[4-9]\.|2[3-5][0-9]\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.)/ }
        BEGIN {
            while ((getline l < rf) > 0) { split(l, a, " "); if (a[1] == "EX") ex[++ne] = a[2]; else { nr++; rs[nr] = a[2]; rset[nr] = a[3]; rt[nr] = a[4] } }
            while ((getline l < sf) > 0) { split(l, a, " "); split(a[2], p, "/"); ln = (p[2] == "") ? 32 : p[2] + 0; z = 2 ^ (32 - ln); L[a[1], ln] = 1; N[a[1], ln, int(n(p[1]) / z)] = 1 }
            while ((getline l < ef) > 0) { split(l, a, " "); E[a[1]] = a[2] }
            while ((getline l < nf) > 0) { split(l, a, " "); T[a[1]] = a[2] }
        }
        { src = ""; dst = ""; k = 0; nat = ""
          for (i = 1; i <= NF; i++) if ($i ~ /^src=/ && src == "") src = substr($i, 5); else if ($i ~ /^dst=/) { k++; if (k == 1) dst = substr($i, 5); else if (k == 2) nat = substr($i, 5) }
          if (src == "" || src == lan || !priv(src) || priv(dst) || !(nat in T)) next
          key = src " " dst; if (key in done) next; done[key] = 1
          for (i = 1; i <= ne; i++) if (innet(ex[i], src)) next
          for (i = 1; i <= nr; i++) {
              if (rs[i] != "-" && rs[i] != src) continue
              if (!inset(rset[i], dst)) continue
              if ((rt[i] in E) && T[nat] != E[rt[i]]) print src, dst, T[nat], E[rt[i]]
              next
          } }' /proc/net/nf_conntrack 2>/dev/null | head -n "$CTF_MAX" > "$cf_d/wrong"
    cf_n=0; cf_c=0; cf_ex=""
    while read -r cf_s cf_t cf_got cf_want; do
        cf_r=$("$cf_ct" -D -s "$cf_s" -d "$cf_t" 2>&1 | sed -n 's/.* \([0-9][0-9]*\) flow entries have been deleted.*/\1/p')
        cf_c=$((cf_c + ${cf_r:-0})); cf_n=$((cf_n + 1))
        [ $cf_n -le 3 ] && cf_ex="$cf_ex $cf_s -> $cf_t ($cf_got instead of $cf_want),"
    done < "$cf_d/wrong"
    [ $cf_c -gt 0 ] && logger -t ASNmanager "Connections on the wrong line ($1): $cf_c closed ($cf_n device / destination pair(s)) - they reconnect on the right line:${cf_ex%,}$([ $cf_n -gt 3 ] && echo " ...")"
    rm -rf "$cf_d"
    [ "$1" = "apply" ] && [ $cf_c -gt 0 ] && echo "$cf_c connection(s) on the wrong line closed - the devices open them again on the right line."
    return 0
}
# After every update the rules are built again once: the first run of the new script after an update (the update itself
# is done by the old one - it starts "webui update" and "stats boot" of the new one; the check every 5 minutes as well)
# rebuilds them from the cache, in the background, with the new code (worker, marking rules, closing connections).
REBUILD_VER="$SCRIPT_VERSION"
upd_post() {
    [ "$(cat "$ADDON_DIR/rebuilt" 2>/dev/null)" = "$REBUILD_VER" ] && return 0
    sm_on && return 0
    mkdir -p "$ADDON_DIR"; echo "$REBUILD_VER" > "$ADDON_DIR/rebuilt"
    { [ -s "$ASN_FILE" ] || [ -s "$CUSTOM_FILE" ]; } || return 0
    logger -t ASNmanager "Update to v$SCRIPT_VERSION: rules are built again once (from the cache)"
    # before 3.9.32 WAN2 used mark 0x8500 and table 253 (the load balancing rule of the firmware caught that mark)
    while ip rule del fwmark 0x8500/0xff00 2>/dev/null; do :; done
    iptables -t mangle -S PREROUTING 2>/dev/null | grep -- "--set-xmark 0x8500/0xff00" | sed 's/^-A /-D /' | while read -r up_r; do iptables -t mangle $up_r 2>/dev/null; done
    iptables -t mangle -S OUTPUT 2>/dev/null | grep -- "--set-xmark 0x8500/0xff00" | sed 's/^-A /-D /' | while read -r up_r; do iptables -t mangle $up_r 2>/dev/null; done
    ( sleep 5; "$SCRIPT_PATH" apply cache ) </dev/null >/dev/null 2>&1 &
    return 0
}

# the DNS cache of AdGuard Home (in front of dnsmasq: its cached answers do not pass dnsmasq, a domain entry does not
# learn them) - emptied through its API when the login is saved
agh_cache_clear() {
    agh_present || return 0
    [ -s "$AGH_AUTH" ] || return 0
    agh_api POST /control/cache_clear '{}' && echo "AdGuard Home: DNS cache emptied."
    return 0
}

# the check every 5 minutes found entries whose rule is missing (removed from outside, e.g. by another add-on or a
# firewall restart) or whose line does not route them: build the missing pieces again - at most every 15 minutes, not
# while a job of the page or a rule build runs. "code target asn|cu" per line in $1.
RC_HEAL_TS="/tmp/${WEBUI_NS}-heal.ts"
rc_heal() {
    [ -s "$1" ] || return 0
    rh_now=$(date +%s); rh_last=$(cat "$RC_HEAL_TS" 2>/dev/null); case "$rh_last" in ''|*[!0-9]*) rh_last=0 ;; esac
    [ $((rh_now - rh_last)) -lt 900 ] && return 0
    [ -d "$LOCK_DIR" ] && return 0
    ps w 2>/dev/null | grep -v grep | grep -q 'asn-bypass-worker' && return 0
    [ -d "$CU_LOCK" ] && return 0
    echo "$rh_now" > "$RC_HEAL_TS"
    rh_what=""
    # routing rule of the line (ip rule for its mark) - only added when it is missing
    for rh_d in $(awk '$1 != "norule" { print $2 }' "$1" | sort -u); do
        [ -s "$FO_CONF" ] && [ -n "$(cat "$FO_RT/active_$rh_d" 2>/dev/null)" ] && [ "$(cat "$FO_RT/active_$rh_d" 2>/dev/null)" != "$rh_d" ] && continue
        ip rule show 2>/dev/null | grep -q "fwmark $(get_target_info "$rh_d" | cut -d' ' -f2)/${MARK_MASK} " && continue
        cu_route "$rh_d" && rh_what="$rh_what routing rule $rh_d,"
    done
    if awk '$1 == "norule" && $3 == "cu"' "$1" | grep -q .; then cu_apply >/dev/null 2>&1; rh_what="$rh_what domain / IP rules,"; fi
    if awk '$1 == "norule" && $3 == "asn"' "$1" | grep -q . && [ -x "$WORKER_SCRIPT" ]; then
        ASN_QUICK=1 "$WORKER_SCRIPT" </dev/null >/dev/null 2>&1 &
        rh_what="$rh_what ASN rules (from the cache),"
    fi
    [ -n "$rh_what" ] && logger -t ASNmanager "Routing check: $(wc -l < "$1" | tr -d ' ') entr(y/ies) without a working rule - built again:${rh_what%,}"
    return 0
}

# command line: readable table
rc_print() {
    rc_check
    [ -f "$WEB_DIR/check.js" ] || { echo "No WebUI directory - nothing to check."; return 1; }
    sed 's/},{/}\n{/g' "$WEB_DIR/check.js" | sed -n 's/.*"asn":"\([A-Z0-9]*\)","dest":"\([^"]*\)".*"state":"\([^"]*\)","code":"\([^"]*\)","dev":"\([^"]*\)","got":"\([^"]*\)","sample":"\([^"]*\)".*/\1 \2 \3 \4 \5 \6 \7/p' |
    while read -r asn d st code dev got sample; do
        case "$asn" in C[0-9]*) lbl="$asn" ;; *) lbl="AS$asn" ;; esac
        case "$code" in
            ok)        echo "[OK]   ${lbl} -> ${d}: ${sample} goes via ${got}" ;;
            wrongdev)  echo "[FAIL] ${lbl} -> ${d}: ${sample} goes via ${got} instead of ${dev}" ;;
            down)      echo "[FAIL] ${lbl} -> ${d}: interface ${dev} is offline" ;;
            noroute)   echo "[FAIL] ${lbl} -> ${d}: no route for ${sample}" ;;
            norule)    echo "[WARN] ${lbl} -> ${d}: rule not active (apply rules)" ;;
            failover)  echo "[WARN] ${lbl} -> ${d}: ${d} is down - failover via ${got}" ;;
            blocked)   echo "[WARN] ${lbl} -> ${d}: ${d} is down - traffic blocked (failover)" ;;
            nosubnets) echo "[WARN] ${lbl} -> ${d}: no subnets loaded" ;;
            nolearned) echo "[INFO] ${lbl} -> ${d}: no addresses learned yet - they are learned when a device looks the name up through the router" ;;
            oknl)      echo "[OK]   ${lbl} -> ${d}: goes via ${got} (no address learned yet - learned when a device looks the name up)" ;;
        esac
    done
    dl_list | while read -r dlp_a dlp_t; do
        dlp_s=$(dl_state "$dlp_a"); dlp_ip=${dlp_a%%/*}
        case "$dlp_s" in
            active)
                dlp_m=$(get_target_info "$dlp_t" | cut -d' ' -f2); dlp_d=$(dg_route_dev 1.1.1.1 "$dlp_ip" "$dlp_m"); dlp_g=$(dg_target_of_dev "$dlp_d")
                dlp_act=$(cat "$FO_RT/active_$dlp_t" 2>/dev/null)
                if [ "$dlp_g" = "$dlp_t" ]; then echo "[OK]   device $dlp_a -> $dlp_t: goes via $dlp_d"
                elif [ "$dlp_act" = "BLOCK" ] || { [ -z "$dlp_d" ] && ks_on; }; then echo "[WARN] device $dlp_a -> $dlp_t: $dlp_t is down - traffic blocked (failover / kill switch)"
                elif [ -n "$dlp_act" ] && [ "$dlp_act" = "$dlp_g" ]; then echo "[WARN] device $dlp_a -> $dlp_t: $dlp_t is down - failover via $dlp_g"
                else echo "[FAIL] device $dlp_a -> $dlp_t: goes via ${dlp_d:-?} ($dlp_g) instead"; fi ;;
            down)     echo "[WARN] device $dlp_a -> $dlp_t: $dlp_t is down - the device takes its normal way" ;;
            excluded) echo "[INFO] device $dlp_a -> $dlp_t: excluded - ASN Manager leaves it alone" ;;
            off)      echo "[INFO] device $dlp_a -> $dlp_t: safemode - rules are out" ;;
        esac
    done
    [ -s "$EP_CACHE" ] && while read -r ep_ip ep_who; do echo "[INFO] VPN server $ep_ip ($ep_who) always goes via WAN"; done < "$EP_CACHE"
    return 0
}

# ---------- signed releases: a download is installed only when it was signed with the release key ----------
# The files on GitHub are signed on the developer's PC with SIGMON (https://github.com/ViktorJp/SIGMON). The check below
# reads that format (ECDSA signature in a comment block at the end of the file) and uses the key of the INSTALLED copy.
# SIGMON keeps the lines between the two ASNMANAGERKEYS lines current - never edit them by hand.
releasepubkeys() {
    cat <<'ASNMANAGERKEYS'
ASNMANAGERKEYS
}
# language packs cannot carry a signature: their SHA-256 sums are part of the signed script (new sums when a pack changes)
lang_sums() {
    cat <<'LANGSUMS'
fr 141716f63ad10c4902864cbb5a7f3063c7538d9220eedd4c84835cb9cd13e184
it eae264078df89fc374616fe9e472a0194a057eed46bddaa40045804bb31a5915
es 5cd91201365a2be496a8c108747a9b523b743bc91b424c11b7e0ac7e4da353c1
nl 61571116226dd7e142b4b0001b1641cf323c360a126408d2298717490224109f
pl 5764260de25551e66b72a078b66e38e0e5d941a4e3f98c44e7ffdc502eff2bcf
br 75f35a386fb7b7d182accbd0fd33027854c5b3ac9c1f7e979fec7a952382dbac
cz 652331ebb8e00ca5ce8e07a0c92a649049d5c99628a025533b068266d92ad966
da ec084e0281b89dec1ee3cffe8e91dd6105f67de5013a824f79d1fec3a0aad76d
fi 4c3f83062bca75bdbfc733d56b68629c84c1c4313fa14eea70fd6a65167af6cc
hu e638ef24b8b334918037b62929437b1e55e2e9efad880914e285185eb88c94ce
no 873c6855ad9fec9def81a61a40b71f5d3b924720a6068a747ed7063c0edcc9c9
ro a6c7820c0bd6f67a924e66b0914a87ce3e20129259691600e10394cdeffa8213
ru 39a0dce443b7556b865a86ef85fcf017a65e3b4fc1da5e509221ae899443cb65
sl 8d9cbe03528671c0ee67c7e82fe95448b328979051e48bad79322e2e96d1d1b9
sv f8665de7d1a5c3e44051326b348536c382cee7256f4dbe6010b3210bdceb950b
tr 247c0cac6abc8d4754e5b0fd975f163a6da8d42050f2bf023a158a50275b9439
uk c548f2e40238b65e4f2cf0f517fc180bcc1697167989d2bacf63f51244b85207
LANGSUMS
}
SIG_ERR=""; SIG_INFO=""
sig_openssl() { for so_b in /usr/sbin/openssl /usr/bin/openssl /opt/bin/openssl; do [ -x "$so_b" ] && { echo "$so_b"; return 0; }; done; return 1; }
sig_have_key() { releasepubkeys | grep -q '^-----BEGIN PUBLIC KEY-----$'; }
# sig_check <file> sh|asp <name it must be signed as>: 0 genuine, 1 changed / other key / other file, 2 cannot be checked
# here, 3 not signed, 4 this copy has no release key. The reason is in SIG_ERR, date and key in SIG_INFO.
sig_check() {
    SIG_ERR=""; SIG_INFO=""
    sig_have_key || { SIG_ERR="this copy has no release key"; return 4; }
    sc_n=$(grep -n '^#-----BEGIN SIGNATURE-----$' "$1" 2>/dev/null | head -n 1 | cut -d: -f1)
    [ -n "$sc_n" ] || { SIG_ERR="it is not signed"; return 3; }
    sc_o=$(sig_openssl) || { SIG_ERR="openssl not found"; return 2; }
    sc_t="/tmp/asnm_sig.$$"; rm -rf "$sc_t"
    mkdir -m 700 "$sc_t" 2>/dev/null || { SIG_ERR="no temporary folder"; return 2; }
    sig_check_in "$@"; sc_rc=$?
    rm -rf "$sc_t"
    return $sc_rc
}
sig_check_in() {
    SIG_ERR="the signature block is damaged"
    sc_end='#-----END SIGNATURE-----'
    if [ "$2" = "asp" ]; then
        # on a page the block sits inside its own <!-- --> comment, which is not part of the signed text
        [ "$(tail -n 1 "$1")" = "-->" ] && [ "$(sed -n "$((sc_n - 1))p" "$1")" = "<!--" ] || return 1
        head -n $((sc_n - 2)) "$1" > "$sc_t/body"
        tail -n +$((sc_n + 1)) "$1" | sed '$d' > "$sc_t/blk"
    else
        head -n $((sc_n - 1)) "$1" > "$sc_t/body"
        tail -n +$((sc_n + 1)) "$1" > "$sc_t/blk"
    fi
    # the block must be the very end of the file and hold nothing but base64 comment lines
    [ "$(tail -n 1 "$sc_t/blk")" = "$sc_end" ] || return 1
    sed '$d' "$sc_t/blk" > "$sc_t/b64"
    [ -s "$sc_t/b64" ] && ! grep -qv '^#[A-Za-z0-9+/=]*$' "$sc_t/b64" || return 1
    sed 's/^#//' "$sc_t/b64" | "$sc_o" base64 -d > "$sc_t/sig" 2>/dev/null
    [ -s "$sc_t/sig" ] || return 1
    SIG_ERR="the signature does not match: the file was changed or signed with another key"
    releasepubkeys | awk -v d="$sc_t" '/^-----BEGIN PUBLIC KEY-----$/ { c++ } c { print > (d "/key" c) }'
    sc_ok=0
    for sc_k in "$sc_t"/key*; do
        case "$("$sc_o" pkey -pubin -in "$sc_k" -noout -text 2>/dev/null)" in
            *P-521*|*secp521r1*) sc_d=sha512 ;;
            *P-384*|*secp384r1*) sc_d=sha384 ;;
            *P-256*|*prime256v1*) sc_d=sha256 ;;
            *) continue ;;
        esac
        "$sc_o" dgst -$sc_d -verify "$sc_k" -signature "$sc_t/sig" "$sc_t/body" >/dev/null 2>&1 && { sc_ok=1; break; }
    done
    [ $sc_ok -eq 1 ] || return 1
    # signed text ends with "Signature: sigmon/1 project=.. file=<name> .." and "Signed: <date>"
    sc_f=$(tail -n 2 "$sc_t/body" | sed -n 's/^\(#\|<!-- \)Signature: sigmon\/[0-9]* .*file=\([^ ]*\) .*/\2/p')
    [ "$sc_f" = "$3" ] || { SIG_ERR="it was signed as ${sc_f:-another file}, not as $3"; return 1; }
    SIG_ERR=""
    SIG_INFO="$(tail -n 1 "$sc_t/body" | sed -e 's/^#Signed: //' -e 's/^<!-- Signed: //' -e 's/ -->$//'), key $("$sc_o" pkey -pubin -in "$sc_k" -outform DER 2>/dev/null | "$sc_o" dgst -sha256 | sed 's/.*= *//' | cut -c1-16)"
    return 0
}
# may this download be installed? Only a genuine one - or any, as long as this copy itself has no release key (test builds)
sig_allow() { sig_check "$@"; case $? in 0|4) return 0 ;; esac; return 1; }
# sum of a language pack as listed in this script?
lang_ok() {
    lo_w=$(lang_sums | sed -n "s/^$2 //p"); lo_o=$(sig_openssl) || return 1
    [ -n "$lo_w" ] && [ "$("$lo_o" dgst -sha256 "$1" 2>/dev/null | sed 's/.*= *//')" = "$lo_w" ]
}
# download from GitHub with a checked certificate. Only when the router cannot check it (no CA list, wrong clock) and this
# copy has a release key, it is loaded without: the signature then decides. Arguments as for curl.
gh_get() {
    gg_c=curl; [ -x /usr/sbin/curl ] && gg_c=/usr/sbin/curl
    "$gg_c" -fsS "$@" 2>/dev/null; gg_rc=$?
    case $gg_rc in 60|77) sig_have_key && { "$gg_c" -fsSk "$@" 2>/dev/null; gg_rc=$?; } ;; esac
    return $gg_rc
}
sig_status() {
    for ss_x in "$SCRIPT_PATH|sh|ASNmanager.sh" "$WEBUI_SRC|asp|ASNmanager.asp"; do
        ss_f=${ss_x%%|*}; ss_n=${ss_x##*|}; ss_t=${ss_x#*|}; ss_t=${ss_t%%|*}
        [ -s "$ss_f" ] || { echo "$ss_n: not installed"; continue; }
        if sig_check "$ss_f" "$ss_t" "$ss_n"; then echo "$ss_n: genuine (signed $SIG_INFO)"; else echo "$ss_n: NOT verified - $SIG_ERR"; fi
    done
}

# ---------- update from GitHub (WebUI + command line) ----------
UPD_URL="https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/main/ASNmanager.sh"
UPD_NOTES="https://github.com/${GITHUB_USER}/${GITHUB_REPO}/blob/main/CHANGELOG.md"

# Downloads the installer file to $1 and prints its version. Empty output = GitHub not reachable / not ASN Manager.
# $2 = "head": only the first 4 KB (enough for the version - the check runs every time the page opens)
upd_fetch() {
    rm -f "$1"
    uf_r=""; [ "$2" = "head" ] && uf_r="-r 0-4095"
    gh_get --connect-timeout 8 -m 60 $uf_r "$UPD_URL?t=$(date +%s)" -o "$1" && [ -s "$1" ] || return 1
    [ "$2" = "head" ] && sed -i 's/\r$//' "$1" 2>/dev/null
    grep -q '^SCRIPT_VERSION="' "$1" || return 1
    grep -m 1 '^SCRIPT_VERSION=' "$1" | cut -d'"' -f2 | tr -cd '0-9.'
}

# Writes $WEB_DIR/update.js (installed version, GitHub version, newer yes/no) for the WebUI. Changes nothing else.
upd_check() {
    [ -d "$(dirname "$WEB_DIR")" ] || return 0
    mkdir -p "$WEB_DIR" 2>/dev/null || return 0
    u_tmp="/tmp/${WEBUI_NS}-upd-check.tmp"
    u_rv=$(upd_fetch "$u_tmp" head); rm -f "$u_tmp"
    # the router language was changed meanwhile: fetch its pack
    lc_now=$(lang_code); [ -n "$lc_now" ] && [ ! -s "$ADDON_DIR/lang/$lc_now.js" ] && lang_fetch
    u_newer=0; u_err=""
    if [ -z "$u_rv" ]; then u_err="unreachable"
    elif is_remote_newer "$SCRIPT_VERSION" "$u_rv"; then u_newer=1; fi
    printf '{"ts":%s,"local":"%s","remote":"%s","newer":%s,"error":"%s","notes":"%s"}\n' \
        "$(date +%s)" "$SCRIPT_VERSION" "$u_rv" "$u_newer" "$u_err" "$UPD_NOTES" > "$WEB_DIR/update.js.tmp" && mv -f "$WEB_DIR/update.js.tmp" "$WEB_DIR/update.js"
}

# ---------- e-mail when a new version is out (uses the e-mail settings of amtm) ----------
# Only a notice - nothing is installed. Checked once a day (from the 5-minute check, from 09:00 on); one e-mail per
# new version at most, and at most one a day (or a week): several releases on one day come as one e-mail that lists
# all their changes.
MAIL_DIR=/jffs/addons/amtm/mail
MAIL_FLAG="$ADDON_DIR/mail_notify"
MAIL_STATE="$ADDON_DIR/mail_state"
MAIL_HOUR=9
CHANGELOG_URL="https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/main/CHANGELOG.md"
mail_mode() { mm_m=$(cat "$MAIL_FLAG" 2>/dev/null); case "$mm_m" in daily|weekly) echo "$mm_m" ;; *) echo off ;; esac; }
mail_amtm_ok() { [ -s "$MAIL_DIR/email.conf" ] && [ -s "$MAIL_DIR/emailpw.enc" ]; }
mail_st() { sed -n "s/^$1=//p" "$MAIL_STATE" 2>/dev/null | head -n 1; }
mail_st_set() {
    { grep -v "^$1=" "$MAIL_STATE" 2>/dev/null; echo "$1=$2"; } > "$MAIL_STATE.new" && mv -f "$MAIL_STATE.new" "$MAIL_STATE"
}
mail_set() {
    case "$1" in
        daily|weekly) mail_amtm_ok || echo "Note: amtm has no e-mail settings yet (amtm > em) - nothing can be sent until then."
                      mkdir -p "$ADDON_DIR"; echo "$1" > "$MAIL_FLAG"; echo "E-mail on new versions: $1." ;;
        off)          rm -f "$MAIL_FLAG"; echo "E-mail on new versions: off." ;;
        *)            echo "Usage: mail off|daily|weekly|test|check|status"; return 1 ;;
    esac
    [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
    return 0
}
# $1 = subject, $2 = file with the text; uses email.conf / emailpw.enc of amtm (as amtm and Diversion do)
mail_send() {
    mail_amtm_ok || { echo "amtm has no e-mail settings (amtm > em)."; return 1; }
    (
        . "$MAIL_DIR/email.conf"
        [ -n "$TO_ADDRESS" ] && [ -n "$SMTP" ] || { echo "amtm e-mail settings are incomplete."; exit 1; }
        ms_name=${FRIENDLY_ROUTER_NAME:-$(nvram get productid 2>/dev/null)}
        ms_body=/tmp/asnmanager-mail.txt
        {
            echo "From: \"ASN Manager ($ms_name)\" <$FROM_ADDRESS>"
            echo "To: \"${TO_NAME:-$TO_ADDRESS}\" <$TO_ADDRESS>"
            echo "Subject: $1"
            echo "Date: $(date -R)"
            echo "MIME-Version: 1.0"
            echo "Content-Type: text/plain; charset=UTF-8"
            echo "Content-Transfer-Encoding: 8bit"
            echo ""
            cat "$2"
        } > "$ms_body"
        ms_out=$(/usr/sbin/curl -sS -m 60 --url "$PROTOCOL://$SMTP:$PORT/$SMTP" --mail-from "$FROM_ADDRESS" --mail-rcpt "$TO_ADDRESS" \
            --upload-file "$ms_body" --ssl-reqd --crlf \
            --user "$USERNAME:$(/usr/sbin/openssl aes-256-cbc $emailPwEnc -d -in "$MAIL_DIR/emailpw.enc" -pass pass:ditbabot,isoi 2>/dev/null)" $SSL_FLAG 2>&1)
        ms_rc=$?; rm -f "$ms_body"
        [ $ms_rc -eq 0 ] || { echo "Sending failed: $(echo "$ms_out" | tail -n 1)"; exit 1; }
        echo "E-mail sent to $TO_ADDRESS."
    )
}
# the sections of CHANGELOG.md newer than $1 up to $2, as plain text
mail_changes() {
    mc_f=/tmp/asnmanager-changelog.md
    gh_get --connect-timeout 8 -m 60 "$CHANGELOG_URL?t=$(date +%s)" -o "$mc_f" && [ -s "$mc_f" ] || { rm -f "$mc_f"; return 1; }
    awk -v cur="$1" -v rem="$2" '
        function cmp(a, b,   x, y, i) { split(a, x, "."); split(b, y, "."); for (i = 1; i <= 3; i++) { if (x[i] + 0 > y[i] + 0) return 1; if (x[i] + 0 < y[i] + 0) return -1 } return 0 }
        /^## v[0-9]/ { v = substr($2, 2); show = (cmp(v, cur) > 0 && cmp(v, rem) <= 0); if (show) { if (n++) print ""; print "v" v } ; next }
        show && NF { gsub(/\*\*/, ""); gsub(/`/, ""); if (++lines <= 200) print }
        END { if (lines > 200) print "... (more in the full changelog)" }' "$mc_f"
    rm -f "$mc_f"
}
# $1 = "force": check now (also when already checked today)
mail_check() {
    [ "$(mail_mode)" = "off" ] && return 0
    mc_today=$(date +%Y%m%d)
    if [ "$1" != "force" ]; then
        [ "$(mail_st checked)" = "$mc_today" ] && return 0
        [ "$(date +%H | sed 's/^0//')" -ge "$MAIL_HOUR" ] || return 0
        # GitHub was not reachable a moment ago (e.g. while dnsmasq / AdGuard Home restarted): next try after 30 minutes
        mc_ft=$(mail_st fail_ts); case "$mc_ft" in ''|*[!0-9]*) mc_ft=0 ;; esac
        [ $(( $(date +%s) - mc_ft )) -lt 1800 ] && return 0
    fi
    mc_tmp="/tmp/${WEBUI_NS}-mail-check.tmp"; mc_rv=$(upd_fetch "$mc_tmp" head); rm -f "$mc_tmp"
    if [ -z "$mc_rv" ]; then
        # not marked as checked: the routing check tries again (every 30 minutes) until it works
        mail_st_set fail_ts "$(date +%s)"; mail_st_set err "GitHub not reachable ($(date '+%Y-%m-%d %H:%M')) - tried again every 30 minutes"
        return 1
    fi
    mail_st_set checked "$mc_today"; mail_st_set fail_ts ""
    is_remote_newer "$SCRIPT_VERSION" "$mc_rv" || { mail_st_set err ""; return 0; }
    [ "$(mail_st sent)" = "$mc_rv" ] && return 0                                   # already told about this version
    mc_last=$(mail_st sent_ts); case "$mc_last" in ''|*[!0-9]*) mc_last=0 ;; esac
    [ "$(mail_mode)" = "weekly" ] && [ $(( $(date +%s) - mc_last )) -lt 590400 ] && return 0   # about 7 days (a little less, so the same weekday works)
    mc_txt=/tmp/asnmanager-mail-body.txt
    {
        echo "A new version of ASN Manager is available on $(nvram get productid 2>/dev/null)."
        echo ""
        echo "Installed:  v$SCRIPT_VERSION"
        echo "Available:  v$mc_rv"
        echo ""
        echo "Changes since your version:"
        echo ""
        mail_changes "$SCRIPT_VERSION" "$mc_rv" || echo "(the changelog could not be fetched)"
        echo ""
        echo "Full changelog: $UPD_NOTES"
        echo ""
        echo "Nothing was installed. To update: WebUI > ASN Manager > Update now, or SSH menu > update."
        echo "You get at most one e-mail per new version and $( [ "$(mail_mode)" = weekly ] && echo week || echo day ) - Settings > E-mail on new versions."
    } > "$mc_txt"
    if mc_out=$(mail_send "ASN Manager v$mc_rv available (installed: v$SCRIPT_VERSION)" "$mc_txt"); then
        mail_st_set sent "$mc_rv"; mail_st_set sent_ts "$(date +%s)"; mail_st_set err ""
        logger -t ASNmanager "E-mail: v$mc_rv announced"
    else
        mail_st_set err "$mc_out"; mail_st_set checked ""                              # try again at the next check
        logger -t ASNmanager "E-mail about v$mc_rv not sent: $mc_out"
    fi
    rm -f "$mc_txt"
    [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
    return 0
}
mail_test() {
    mt_txt=/tmp/asnmanager-mail-test.txt
    {
        echo "This is a test of ASN Manager v$SCRIPT_VERSION on $(nvram get productid 2>/dev/null)."
        echo ""
        echo "When a new version is out you get an e-mail like this one, with the changes since your version."
        echo "Setting: $(mail_mode) (at most one e-mail per new version and day / week). Nothing is ever installed by it."
    } > "$mt_txt"
    mail_send "ASN Manager: test e-mail" "$mt_txt"; mt_rc=$?
    rm -f "$mt_txt"; return $mt_rc
}
mail_status() {
    echo "E-mail on new versions: $(mail_mode)"
    mail_amtm_ok && echo "  amtm e-mail settings: found ($MAIL_DIR)" || echo "  amtm e-mail settings: missing - set them up in amtm (em)"
    [ -n "$(mail_st sent)" ] && echo "  last e-mail: v$(mail_st sent) ($(date -d "@$(mail_st sent_ts)" '+%Y-%m-%d %H:%M' 2>/dev/null))"
    [ -n "$(mail_st checked)" ] && echo "  last check: $(mail_st checked)"
    [ -n "$(mail_st err)" ] && echo "  last error: $(mail_st err)"
    return 0
}
mail_json() {
    printf ',"mail":{"mode":"%s","amtm":%d,"sent":"%s","sts":"%s","err":"%s"}' "$(mail_mode)" "$(mail_amtm_ok && echo 1 || echo 0)" \
        "$(mail_st sent | tr -cd '0-9.')" "$(mail_st sent_ts | tr -cd '0-9')" "$(mail_st err | tr -d '"\\' | cut -c1-200)"
}

# Installs a newer version from GitHub. Safe by design:
#  - syntax check before anything is replaced, previous script kept as ASNmanager.sh.bak
#  - the new file is written next to the script and renamed (atomic; the running old copy stays intact)
#  - the new version must be able to start, otherwise the old one is restored
cli_update() {
    u_tmp="/tmp/${WEBUI_NS}-update.tmp"; u_body="/tmp/${WEBUI_NS}-update.body"
    echo "Checking GitHub..."
    u_rv=$(upd_fetch "$u_tmp")
    if [ -z "$u_rv" ]; then rm -f "$u_tmp"; echo "Could not reach GitHub or the downloaded file is not ASN Manager - nothing changed."; return 1; fi
    if ! is_remote_newer "$SCRIPT_VERSION" "$u_rv"; then rm -f "$u_tmp"; echo "Already up to date (v${SCRIPT_VERSION})."; return 0; fi
    if ! sig_allow "$u_tmp" sh ASNmanager.sh; then
        rm -f "$u_tmp"; logger -t ASNmanager "update to v${u_rv} refused: $SIG_ERR" 2>/dev/null
        echo "Update to v${u_rv} refused: $SIG_ERR - nothing changed."; return 1
    fi
    [ -n "$SIG_INFO" ] && echo "Signature OK ($SIG_INFO)"
    echo "Installing v${u_rv}..."
    mv -f "$u_tmp" "$u_body"
    if ! /bin/sh -n "$u_body" 2>/dev/null || ! grep -q '^SCRIPT_VERSION="' "$u_body"; then
        rm -f "$u_body"; echo "Downloaded file is damaged (syntax check failed) - nothing changed."; return 1
    fi
    cp -f "$SCRIPT_PATH" "$SCRIPT_PATH.bak" 2>/dev/null
    if ! { cp "$u_body" "$SCRIPT_PATH.new" && chmod +x "$SCRIPT_PATH.new" && mv -f "$SCRIPT_PATH.new" "$SCRIPT_PATH"; }; then
        rm -f "$u_body" "$SCRIPT_PATH.new"; echo "Could not write the new script - nothing changed."; return 1
    fi
    rm -f "$u_body"
    if ! "$SCRIPT_PATH" help >/dev/null 2>&1; then
        cp -f "$SCRIPT_PATH.bak" "$SCRIPT_PATH.new" && chmod +x "$SCRIPT_PATH.new" && mv -f "$SCRIPT_PATH.new" "$SCRIPT_PATH"
        echo "The new version did not start - the old version was restored."; return 1
    fi
    webui_enabled && "$SCRIPT_PATH" webui update >/dev/null 2>&1        # fetch the matching WebUI page
    "$SCRIPT_PATH" shortcut ensure >/dev/null 2>&1                      # the shortcut "asn" for installations from before
    "$SCRIPT_PATH" stats boot >/dev/null 2>&1                           # restart the statistics loop with the new code
    # the notice "a new version is available" must go: the stored check result still names the old version
    [ -d "$WEB_DIR" ] && printf '{"ts":%s,"local":"%s","remote":"%s","newer":0,"error":"","notes":"%s"}\n' "$(date +%s)" "$u_rv" "$u_rv" "$UPD_NOTES" > "$WEB_DIR/update.js"
    echo "Updated to v${u_rv}. The page reloads."
}

# the settings of all add-ons (custom_settings.txt) for the WebUI: the firmware writes the WHOLE file from what a page
# sends (amng_custom) - the page has to send the settings of the other add-ons back with its own, so it needs them fresh
cs_export() {
    [ -d "$WEB_DIR" ] || return 0
    awk -v ns="${WEBUI_NS}_cmd" 'BEGIN { printf "{" }
        $1 == "" || $1 == ns { next }
        { k = $1; v = substr($0, length($1) + 2)
          gsub(/\\/, "\\\\", k); gsub(/"/, "\\\"", k); gsub(/\\/, "\\\\", v); gsub(/"/, "\\\"", v); gsub(/\t/, "\\t", v); gsub(/\r/, "", v)
          printf "%s\"%s\":\"%s\"", (n++ ? "," : ""), k, v }
        END { printf "}\n" }' "$SETTINGS_FILE" 2>/dev/null > "$WEB_DIR/cs.js.tmp" && mv -f "$WEB_DIR/cs.js.tmp" "$WEB_DIR/cs.js"
}
service_event() {
    [ "$1" = "start" ] || return 0
    case "$2" in
        "${WEBUI_NS}cmd")
            payload=$(sed -n "s/^${WEBUI_NS}_cmd //p" "$SETTINGS_FILE" 2>/dev/null | head -n 1)
            sed -i "/^${WEBUI_NS}_cmd /d" "$SETTINGS_FILE" 2>/dev/null
            cs_export
            [ -n "$payload" ] && web_job "$payload"
            ;;
        "${WEBUI_NS}refresh") web_export ;;
        "${WEBUI_NS}pubip") pubip_export ;;
        "${WEBUI_NS}stats"*) ts_event "${2#${WEBUI_NS}stats}" ;;
        "${WEBUI_NS}updatecheck") upd_check ;;
        "${WEBUI_NS}backup") backup_export ;;
        "${WEBUI_NS}check") rc_check ;;
    esac
    return 0
}

# ---------- WebUI mount / install ----------
webui_lock()   { exec 9>/tmp/addonwebui.lock; command -v flock >/dev/null 2>&1 && flock -x 9; }
webui_unlock() { command -v flock >/dev/null 2>&1 && flock -u 9; exec 9>&-; }

# change /tmp/menuTree.js in place: "sed -i" writes a new file and renames it, which fails ("Device or resource busy")
# when the file itself is a mount point (another add-on bind-mounted something onto it) - write the content through instead
menu_sed() {
    sed "$1" /tmp/menuTree.js > /tmp/menuTree.js.asnm 2>/dev/null && cat /tmp/menuTree.js.asnm > /tmp/menuTree.js
    rm -f /tmp/menuTree.js.asnm
}

# pages that the menu shows under our tab name although they are not ASN Manager pages
menu_foreign_tabs() {
    sed -n "s/.*{url: \"\(user[0-9]*\.asp\)\", tabName: \"$WEBUI_TAB\"}.*/\1/p" /tmp/menuTree.js 2>/dev/null | sort -u |
    while read -r mf_u; do grep -q "$WEBUI_MARK" "/www/user/$mf_u" 2>/dev/null || echo "$mf_u"; done
}

menu_remount() {
    # all add-ons share /tmp/menuTree.js; mounts stacked by several add-ons are all taken off, then it is mounted once
    mr_i=0; while [ $mr_i -lt 5 ] && umount /www/require/modules/menuTree.js 2>/dev/null; do mr_i=$((mr_i + 1)); done
    mount -o bind /tmp/menuTree.js /www/require/modules/menuTree.js
}

# Where the tab appears: "vpn" (default, after Instant Guard) or "addons"
webui_location() {
    l=$(cat "$ADDON_DIR/webui.location" 2>/dev/null)
    [ "$l" = "addons" ] && echo "addons" || echo "vpn"
}

webui_set_location() {
    case "$1" in vpn|addons) ;; *) echo "Usage: webui location <addons|vpn>"; return 1 ;; esac
    mkdir -p "$ADDON_DIR" && echo "$1" > "$ADDON_DIR/webui.location"
    webui_mount >/dev/null && echo "WebUI tab moved to: $1 menu. Reload the router page."
}

# ---------- language packs of the WebUI (German and English are built in) ----------
# lang/<code>.js on GitHub; only the pack of the router language is fetched (WebUI install / update / update check)
# and served as /ext/asnmanager/lang.js - an empty file for every other language (the page stays English)
LANG_CODES="fr it es nl pl br cz da fi hu no ro ru sl sv tr uk"
LANG_URL="https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/main/lang"
lang_code() {
    lc_c=$(nvram get preferred_lang 2>/dev/null | tr 'A-Z' 'a-z')
    case " $LANG_CODES " in *" $lc_c "*) [ -n "$lc_c" ] && echo "$lc_c" ;; esac
}
lang_fetch() {
    lf_c=$(lang_code); [ -n "$lf_c" ] || return 0
    mkdir -p "$ADDON_DIR/lang"
    if gh_get --connect-timeout 8 -m 30 "$LANG_URL/$lf_c.js?t=$(date +%s)" -o "$ADDON_DIR/lang/$lf_c.js.new" && \
       lang_ok "$ADDON_DIR/lang/$lf_c.js.new" "$lf_c"; then
        cmp -s "$ADDON_DIR/lang/$lf_c.js.new" "$ADDON_DIR/lang/$lf_c.js" || mv -f "$ADDON_DIR/lang/$lf_c.js.new" "$ADDON_DIR/lang/$lf_c.js"
    fi
    rm -f "$ADDON_DIR/lang/$lf_c.js.new"
    lang_sync
}
lang_sync() {
    [ -d "$(dirname "$WEB_DIR")" ] || return 0
    mkdir -p "$WEB_DIR" 2>/dev/null || return 0
    ls_c=$(lang_code); ls_f="$ADDON_DIR/lang/$ls_c.js"
    if [ -n "$ls_c" ] && [ -s "$ls_f" ]; then cmp -s "$ls_f" "$WEB_DIR/lang.js" || cp -f "$ls_f" "$WEB_DIR/lang.js"
    elif [ -s "$WEB_DIR/lang.js" ] || [ ! -f "$WEB_DIR/lang.js" ]; then echo "/* no language pack */" > "$WEB_DIR/lang.js"; fi
}

webui_mount() {
    webui_enabled || return 0
    [ -s "$WEBUI_SRC" ] || { echo "WebUI page missing: $WEBUI_SRC"; return 1; }
    [ -f /usr/sbin/helper.sh ] || { echo "Addon API (helper.sh) not found."; return 1; }
    . /usr/sbin/helper.sh
    webui_lock

    # Drop our previous page if its content changed (e.g. after an update)
    old=$(cat "$ADDON_DIR/webui_page" 2>/dev/null)
    case "$old" in
        user[0-9]*.asp)
            if [ -f "/www/user/$old" ] && grep -q "$WEBUI_MARK" "/www/user/$old" && \
               [ "$(md5sum < "$WEBUI_SRC")" != "$(md5sum < "/www/user/$old")" ]; then
                rm -f "/www/user/$old"
            fi ;;
    esac

    am_get_webui_page "$WEBUI_SRC"
    if [ "$am_webui_page" = "none" ]; then
        webui_unlock
        echo "No free WebUI slot (user1-20.asp all in use)."
        return 1
    fi
    cp -f "$WEBUI_SRC" "/www/user/$am_webui_page"
    echo "$am_webui_page" > "$ADDON_DIR/webui_page"
    lang_sync

    [ -f /tmp/menuTree.js ] || cp /www/require/modules/menuTree.js /tmp/
    # remove our previous entries by page URL (the tab name can be shared with another install)
    [ -n "$old" ] && menu_sed "/{url: \"$old\", tabName: \"$WEBUI_TAB\"}/d"
    # entries with our tab name whose page is not ours (any more): e.g. left over after another add-on took that page
    for wm_u in $(menu_foreign_tabs); do menu_sed "/{url: \"$wm_u\", tabName: \"$WEBUI_TAB\"}/d"; done
    menu_sed "/{url: \"$am_webui_page\", tabName:/d"
    entry="{url: \"$am_webui_page\", tabName: \"$WEBUI_TAB\"},"
    if [ "$(webui_location)" = "vpn" ]; then
        # VPN menu: insert as last tab (after Instant Guard), i.e. before the menu's "__INHERIT__" end marker
        vpn_ln=$(grep -n 'menu_VPN"' /tmp/menuTree.js | head -n 1 | cut -d':' -f1)
        if [ -n "$vpn_ln" ]; then
            end_ln=$(awk -v s="$vpn_ln" 'NR > s && /tabName: *"__INHERIT__"/ { print NR; exit }' /tmp/menuTree.js)
            [ -n "$end_ln" ] && menu_sed "${end_ln}i $entry"
        fi
    fi
    help_ln=$(grep -n "shared-jy/redirect.htm" /tmp/menuTree.js | head -n 1 | cut -d':' -f1)
    if grep -q "{url: \"$am_webui_page\", tabName:" /tmp/menuTree.js; then
        :
    elif [ -n "$help_ln" ]; then
        # Shared "Addons" menu (vnStat-on-Merlin, scMerlin, ...) already exists -> add our tab there
        menu_sed "${help_ln}i $entry"
    else
        # Fallback: official Merlin example location (Tools menu)
        menu_sed "/url: \"Tools_OtherSettings.asp\", tabName:/a $entry"
    fi
    menu_remount
    webui_unlock

    mkdir -p "$WEB_DIR"
    web_export
    cru a ASN_Check "*/5 * * * * $SCRIPT_PATH check run" 2>/dev/null   # routing check (RAM only, renewed on every mount)
    fo_cron_sync >/dev/null 2>&1
    df_cron_sync >/dev/null 2>&1
    rc_check >/dev/null 2>&1
    echo "WebUI mounted as $am_webui_page"
}

webui_unmount() {
    page=$(cat "$ADDON_DIR/webui_page" 2>/dev/null)
    webui_lock
    if [ -f /tmp/menuTree.js ]; then
        case "$page" in user[0-9]*.asp) menu_sed "/{url: \"$page\", tabName: \"$WEBUI_TAB\"}/d" ;; esac
        menu_remount
    fi
    case "$page" in
        user[0-9]*.asp) [ -f "/www/user/$page" ] && grep -q "$WEBUI_MARK" "/www/user/$page" && rm -f "/www/user/$page" ;;
    esac
    webui_unlock
    cru d ASN_Check 2>/dev/null
    rm -rf "$WEB_DIR" "$RC_PREV" "$RC_PREV.new"
    echo "WebUI unmounted."
}

webui_install() {
    if ! nvram get rc_support 2>/dev/null | grep -q am_addons; then
        echo "This firmware does not support Addon WebUI pages (Merlin 384.15+ required)."
        return 1
    fi
    [ "$(nvram get jffs2_scripts 2>/dev/null)" = "1" ] || echo "Warning: 'Enable JFFS custom scripts and configs' is disabled - hooks will not run."
    mkdir -p "$ADDON_DIR"
    if [ "$1" != "local" ]; then
        echo "Downloading WebUI page..."
        if gh_get --connect-timeout 10 -m 60 "$ASP_URL?t=$(date +%s)" -o "$WEBUI_SRC.new" && grep -q "$WEBUI_MARK" "$WEBUI_SRC.new" && sig_allow "$WEBUI_SRC.new" asp ASNmanager.asp; then
            mv -f "$WEBUI_SRC.new" "$WEBUI_SRC"
        else
            rm -f "$WEBUI_SRC.new"
            [ -n "$SIG_ERR" ] && { echo "Downloaded page refused: $SIG_ERR"; logger -t ASNmanager "WebUI page refused: $SIG_ERR" 2>/dev/null; }
            [ -s "$WEBUI_SRC" ] || { echo "Download failed and no local page at $WEBUI_SRC"; return 1; }
            echo "Download failed - using existing local page."
        fi
        lang_fetch
    fi
    [ -s "$WEBUI_SRC" ] || { echo "Missing $WEBUI_SRC"; return 1; }

    ensure_script "$SERVICE_EVENT"
    sed -i "/# ${WEBUI_MARK}\$/d" "$SERVICE_EVENT"
    echo 'if echo "$2" | grep -q "^'"$WEBUI_NS"'"; then '"$SCRIPT_PATH"' service_event "$1" "$2" </dev/null >/dev/null 2>&1 & fi # '"$WEBUI_MARK" >> "$SERVICE_EVENT"

    ensure_script "$SERVICES_START"
    sed -i "/# ${WEBUI_MARK}\$/d" "$SERVICES_START"
    echo "$SCRIPT_PATH webui mount >/dev/null 2>&1 & # $WEBUI_MARK" >> "$SERVICES_START"

    webui_mount && echo "WebUI installed. Reload the router page and open the '$WEBUI_TAB' tab."
}

webui_enabled() { [ ! -f "$ADDON_DIR/webui.disabled" ]; }
webui_installed() { [ -f "$ADDON_DIR/webui_page" ] && grep -q "$WEBUI_MARK" "$SERVICE_EVENT" 2>/dev/null; }
webui_page_version() { sed -n "s/.*<!-- ${WEBUI_MARK} v\([0-9.]*\) -->.*/\1/p" "$WEBUI_SRC" 2>/dev/null | head -n 1; }

# Called at menu start: install the WebUI (default) or update the page after a script update
webui_auto() {
    webui_enabled || return 0
    nvram get rc_support 2>/dev/null | grep -q am_addons || return 0
    if ! webui_installed; then
        echo -e "${CYAN}Installing WebUI page (router tab)...${NC}"
        webui_install >/dev/null 2>&1 && echo -e "${GREEN}WebUI installed.${NC}" || echo -e "${RED}WebUI install failed - see menu option [16].${NC}"
        sleep 1
    elif [ "$(webui_page_version)" != "$SCRIPT_VERSION" ]; then
        webui_install >/dev/null 2>&1
    elif webui_mounted_ok; then
        # the tab is in place (same page, menu entry present): only the cron jobs, no new page data and no routing check -
        # a full mount took up to 20 s before the menu appeared (the cron jobs and the page refresh the data themselves)
        cru l 2>/dev/null | grep -q '#ASN_Check#' || cru a ASN_Check "*/5 * * * * $SCRIPT_PATH check run" 2>/dev/null
        fo_cron_sync >/dev/null 2>&1
        df_cron_sync >/dev/null 2>&1
    else
        # not (or not correctly) mounted, e.g. after a reboot or a change of the menu location: mount it
        webui_mount >/dev/null 2>&1
    fi
}

# the WebUI tab is mounted with the current page: same file in /www/user and its entry in the menu
webui_mounted_ok() {
    wmo_p=$(cat "$ADDON_DIR/webui_page" 2>/dev/null)
    case "$wmo_p" in user[0-9]*.asp) ;; *) return 1 ;; esac
    [ -f "/www/user/$wmo_p" ] && [ -s "$WEBUI_SRC" ] || return 1
    [ "$(md5sum < "$WEBUI_SRC")" = "$(md5sum < "/www/user/$wmo_p")" ] || return 1
    grep -q "{url: \"$wmo_p\", tabName: \"$WEBUI_TAB\"}" /tmp/menuTree.js 2>/dev/null || return 1
    [ -z "$(menu_foreign_tabs)" ] || return 1
    mount | grep -q ' /www/require/modules/menuTree.js ' || return 1
}

webui_disable() {
    webui_unmount >/dev/null 2>&1
    sed -i "/# ${WEBUI_MARK}\$/d" "$SERVICE_EVENT" 2>/dev/null
    sed -i "/# ${WEBUI_MARK}\$/d" "$SERVICES_START" 2>/dev/null
    rm -f "$ADDON_DIR/webui_page"
    mkdir -p "$ADDON_DIR" && : > "$ADDON_DIR/webui.disabled"
    echo "WebUI disabled."
}

webui_enable() {
    rm -f "$ADDON_DIR/webui.disabled"
    webui_install
}

webui_menu() {
    clear
    echo -e "${YELLOW}--- WebUI (Router Tab) ---${NC}"
    if ! webui_enabled; then
        echo -e "Status: ${RED}Disabled${NC}"
        echo -n "Enable the WebUI tab? (y/n): "; read -r c
        case "$c" in [Yy]*) webui_enable ;; esac
    else
        page=$(cat "$ADDON_DIR/webui_page" 2>/dev/null)
        webui_installed && echo -e "Status: ${GREEN}Enabled${NC} (${page})" || echo -e "Status: ${YELLOW}Enabled, not installed${NC}"
        echo -e " [1] Disable WebUI tab"
        echo -e " [2] Reinstall / update WebUI page"
        [ "$(webui_location)" = "vpn" ] && echo -e " [3] Move tab to Addons menu (now: VPN)" || echo -e " [3] Move tab to VPN menu (now: Addons)"
        echo -e " [0] Cancel"
        echo -n "Select option [0-3]: "; read -r c
        case "$c" in
            1) webui_disable ;;
            2) webui_install ;;
            3) [ "$(webui_location)" = "vpn" ] && webui_set_location addons || webui_set_location vpn ;;
        esac
    fi
    echo "" && echo -n "Press Enter to return..." && read -r _
}

webui_uninstall() {
    ts_purge >/dev/null 2>&1
    rm -f "$ADDON_DIR/sg_domains"; sgd_write >/dev/null 2>&1; rm -f "$SGD_LOG"; rm -f "$DNSF_FLAG" "$DNSD_FLAG" "$DNSF_TLS_FLAG"; dnsf_sync >/dev/null 2>&1     # its 5-minute check goes away
    webui_unmount >/dev/null 2>&1
    sed -i "/# ${WEBUI_MARK}\$/d" "$SERVICE_EVENT" 2>/dev/null
    sed -i "/# ${WEBUI_MARK}\$/d" "$SERVICES_START" 2>/dev/null
    sed -i "/^${WEBUI_NS}_/d" "$SETTINGS_FILE" 2>/dev/null
    rm -rf "$ADDON_DIR" "$WEB_DIR" "$LOCK_DIR"
    rm -f /tmp/asn_progress.txt /tmp/asn_failed.txt /tmp/asnm_* 2>/dev/null
    # Remove hook scripts that only contain the shebang now
    for f in "$SERVICE_EVENT" "$SERVICES_START"; do
        [ -f "$f" ] && [ -z "$(grep -v '^#!/bin/sh$' "$f" | grep -v '^[[:space:]]*$')" ] && rm -f "$f"
    done
    echo "WebUI removed."
}

# =====================================================================
#  Safemode: after a boot, an Apply or a change of the DNS / failover settings a self-test watches the router for
#  2 minutes - counted from the moment it is fully up (WAN connected, time set, dnsmasq / AdGuard Home running,
#  rules built). If the router itself still reaches the internet over WAN but DNS answers no longer come, dnsmasq
#  is gone or the LAN is routed wrongly, ASN Manager takes all of its own rules out again (the lists and settings
#  stay). Then it checks again: still broken = not caused by ASN Manager, its rules are put back.
#  An outage of the internet line itself never counts. At most one rollback per boot (Apply allows another one).
#  SM_RT  (RAM)   = safemode is on: no rules until Apply / "safemode off" / the next reboot.
#  SM_FLAG (jffs) = the last rollback; after a reboot ASN Manager starts normally once more with the self-test:
#                   it passes -> the flag goes, it fails -> rolled back again until the next reboot.
# =====================================================================
SM_RT="/tmp/${WEBUI_NS}-safemode"
SM_FLAG="$ADDON_DIR/safemode"
SM_PID="/tmp/${WEBUI_NS}-smwatch.pid"
SM_ROLLED="/tmp/${WEBUI_NS}-sm.rolled"         # a rollback was done this boot
SM_NOTUS="/tmp/${WEBUI_NS}-sm.notus"           # the rollback did not help: the problem is elsewhere (this boot)
SM_LAST="/tmp/${WEBUI_NS}-sm.last"             # last test result (time result reason)
SM_STATE="/tmp/${WEBUI_NS}-sm.state"           # what the running self-test does right now
SM_HOOK="ASNmanager-Safemode"
SM_READY_MAX=${SM_READY_MAX:-600}
SM_WINDOW=${SM_WINDOW:-120}
SM_STEP=${SM_STEP:-15}

sm_on() { [ -f "$SM_RT" ]; }
sm_log() { logger -t ASNmanager "Safemode: $1"; }

# services-start: the self-test after every boot
# Early step at boot (first line of services-start, before the WAN is up and long before the worker has built the
# rules): excluded devices, device lines and the kill switch are in place at once - a device on a VPN line must not
# reach the internet over WAN while the tunnel is not up yet (measured: 8 s over WAN without it). The routes of the
# VPN tables follow as soon as each tunnel is up (routes wait, in the background).
EB_HOOK="ASNmanager-Early"
eb_hook_sync() {
    [ -f "$SCRIPT_PATH" ] || return 0
    ensure_script "$SERVICES_START"
    # it has to be the first command (line 2, after #!/bin/sh)
    [ "$(sed -n 2p "$SERVICES_START")" = "$SCRIPT_PATH early >/dev/null 2>&1 # ${EB_HOOK}" ] && return 0
    sed -i "/# ${EB_HOOK}\$/d" "$SERVICES_START"
    sed -i "1a $SCRIPT_PATH early >/dev/null 2>&1 # ${EB_HOOK}" "$SERVICES_START"
}
cli_early() {
    agh_ipset_guard
    nv_refresh
    ex_sync
    # first the routing rule and the kill switch block of every line a device line uses, then the device rules -
    # otherwise the first marked packets find an empty table and take the normal way
    for eb_t in $(dl_list | awk '{ print $2 }' | sort -u); do cu_usable "$eb_t" && cu_route "$eb_t"; done
    ks_sync
    DL_NODNS=1; dl_sync; DL_NODNS=""
    ks_sync
    lg_sync
    dnsf_early
    ( "$SCRIPT_PATH" routes wait ) </dev/null >/dev/null 2>&1 &
    eb_n=$(dl_rules_now | grep -c .)
    logger -t ASNmanager "Boot: early step - $eb_n device line rule(s), kill switch $(ks_on && echo on || echo off), excluded $(ex_list | grep -c .), DNS rules $(ip rule show 2>/dev/null | grep -c "^${DNSF_PRIO}:\|^$((DNSF_PRIO + 1)):\|^${DNSF_VPRIO}:\|^$((DNSF_VPRIO + 1)):"), stand-in DNS $(wc -l < "$DNSF_VMAP" 2>/dev/null || echo 0)"
    return 0
}
sm_hook_sync() {
    [ -f "$SCRIPT_PATH" ] || return 0
    eb_hook_sync
    dp_hook_sync
    # a worker of an older version knows nothing of safemode (its scheduled run would build the rules again)
    if [ -f "$WORKER_SCRIPT" ] && [ -s "$ASN_FILE" ] && ! grep -q 'asnmanager-safemode' "$WORKER_SCRIPT"; then rebuild_worker >/dev/null 2>&1; fi
    grep -q "# ${SM_HOOK}\$" "$SERVICES_START" 2>/dev/null && return 0
    ensure_script "$SERVICES_START"
    echo "$SCRIPT_PATH safemode boot </dev/null >/dev/null 2>&1 & # ${SM_HOOK}" >> "$SERVICES_START"
}

# the router is fully up: internet line connected, time set, dnsmasq (and AdGuard Home) running, no rule building
sm_ready() {      # sm_why = what is missing
    sm_why="WAN not connected"
    [ "$(nvram get wan0_state_t 2>/dev/null)" = "2" ] || [ "$(nvram get wan1_state_t 2>/dev/null)" = "2" ] || return 1
    sm_why="time not set (NTP)";               [ "$(nvram get ntp_ready 2>/dev/null)" = "1" ] || return 1
    sm_why="dnsmasq not running";              pidof dnsmasq >/dev/null 2>&1 || return 1
    sm_why="AdGuard Home not running";         if agh_present; then pidof AdGuardHome >/dev/null 2>&1 || return 1; fi
    sm_why="ASN rules are being built";        ps w 2>/dev/null | grep -v grep | grep -q 'asn-bypass-worker' && return 1
    sm_why="DNS sync running ($DNSF_LOCK)";    [ -d "$DNSF_LOCK" ] && return 1
    sm_why="domain rules being built ($CU_LOCK)"; [ -d "$CU_LOCK" ] && return 1
    sm_why=""; return 0
}

# the router reaches the internet through the WAN line itself (bound to the WAN interface: no rule of ASN Manager
# is needed for that)
sm_wan_ok() {
    for sw_u in 0 1; do
        [ "$(nvram get wan${sw_u}_state_t 2>/dev/null)" = "2" ] || continue
        sw_if=$(nvram get wan${sw_u}_ifname 2>/dev/null); [ -n "$sw_if" ] || continue
        for sw_ip in 1.1.1.1 9.9.9.9 8.8.8.8; do
            ping -c 1 -W 3 -I "$sw_if" "$sw_ip" >/dev/null 2>&1 && return 0
        done
    done
    return 1
}

sm_dns_ok() {
    for sd_n in google.com cloudflare.com quad9.net; do
        nsl "$sd_n" 127.0.0.1 2>/dev/null | awk '/^Name:/ { f = 1; next } f && /^Address/ && !/127\.0\.0\.1/ { ok = 1 } END { exit !ok }' && return 0
    done
    return 1
}

# LAN routing: a device that talks to the router must reach it ("local"), and the router must reach the devices
# over the LAN interface. Only a clear wrong answer counts (an error of "ip route get" itself does not).
sm_lan_bad() {
    sl_ip=$(nvram get lan_ipaddr 2>/dev/null); sl_if=$(nvram get lan_ifname 2>/dev/null)
    [ -n "$sl_ip" ] && [ -n "$sl_if" ] || return 1
    sl_n=$(ip neigh show dev "$sl_if" 2>/dev/null | awk '/lladdr/ && $NF != "FAILED" && $1 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ { print $1 }' | head -n 3)
    [ -n "$sl_n" ] || return 1
    sl_bad=0; sl_good=0
    for sl_d in $sl_n; do
        sl_r=$(ip route get "$sl_d" 2>/dev/null | head -n 1)
        case "$sl_r" in "") ;; *" dev $sl_if "*|*" dev $sl_if") sl_good=$((sl_good + 1)) ;; *) sl_bad=$((sl_bad + 1)); sl_why="$sl_d -> $sl_r" ;; esac
        sl_r=$(ip route get "$sl_ip" from "$sl_d" iif "$sl_if" 2>/dev/null | head -n 1)
        case "$sl_r" in "") ;; local*) sl_good=$((sl_good + 1)) ;; *) sl_bad=$((sl_bad + 1)); sl_why="$sl_d -> router: $sl_r" ;; esac
    done
    [ $sl_bad -gt 0 ] && [ $sl_good -eq 0 ] && { echo "LAN routing wrong ($sl_why)"; return 0; }
    return 1
}

# prints the reason and returns 0 when something is broken
sm_fail() {
    # the start script of AdGuard Home is at work (it stops and starts dnsmasq itself): not a fault of the rules
    [ -x "$AGH_INIT" ] && agh_busy && return 1
    pidof dnsmasq >/dev/null 2>&1 || { echo "dnsmasq is not running"; return 0; }
    sm_dns_ok || { echo "no DNS answers from the router (127.0.0.1)"; return 0; }
    sm_lan_bad && return 0
    return 1
}

# one test right now (command line)
sm_test() {
    if sm_wan_ok; then echo "[OK]   the router reaches the internet over WAN"; else echo "[--]   the router does not reach the internet over WAN (no rollback in this state)"; fi
    if pidof dnsmasq >/dev/null 2>&1; then echo "[OK]   dnsmasq is running"; else echo "[FAIL] dnsmasq is not running"; fi
    if sm_dns_ok; then echo "[OK]   DNS answers from the router"; else echo "[FAIL] no DNS answers from the router (127.0.0.1)"; fi
    if st_l=$(sm_lan_bad); then echo "[FAIL] $st_l"; else echo "[OK]   LAN routing"; fi
    if sm_ready; then echo "[OK]   router is fully up"; else echo "[--]   router is not fully up yet: $sm_why"; fi
}

# start the self-test in the background (a running one is replaced: its time starts again)
sm_watch_start() {
    [ -n "$SM_NOWATCH" ] && return 0
    sm_on && return 0
    "$SCRIPT_PATH" safemode watch "${1:-change}" </dev/null >/dev/null 2>&1 &
    return 0
}

sm_watch() {
    sw_why=${1:-change}
    sm_on && return 0
    if [ -f "$SM_NOTUS" ]; then sm_log "self-test ($sw_why) skipped: a rollback this boot did not help, the problem is not ASN Manager"; return 0; fi
    sw_old=$(cat "$SM_PID" 2>/dev/null)
    [ -n "$sw_old" ] && [ "$sw_old" != "$$" ] && [ -d "/proc/$sw_old" ] && kill "$sw_old" 2>/dev/null
    echo $$ > "$SM_PID"
    [ "$sw_why" = "boot" ] && [ -f "$SM_FLAG" ] && sm_log "last boot ended in safemode ($(cut -d' ' -f2- "$SM_FLAG")) - starting normally once more, with the self-test"
    sw_t=0
    sw_t0=$(date +%s)
    until sm_ready; do
        [ "$(cat "$SM_PID" 2>/dev/null)" = "$$" ] || return 0
        echo "$sw_t0 $sw_why: waiting until the router is fully up - $sm_why" > "$SM_STATE"
        sw_t=$((sw_t + 10))
        if [ $sw_t -ge "$SM_READY_MAX" ]; then
            echo "$(date +%s) skip $sw_why: router not fully up after ${SM_READY_MAX}s - $sm_why" > "$SM_LAST"
            sm_log "self-test ($sw_why) not done: router not fully up after ${SM_READY_MAX}s - $sm_why"; rm -f "$SM_PID" "$SM_STATE"; return 0
        fi
        sleep 10
    done
    sw_end=$(( $(date +%s) + SM_WINDOW )); sw_fails=0; sw_pass=0; sw_res=""; sw_r=""; sw_last=""
    while :; do
        [ "$(cat "$SM_PID" 2>/dev/null)" = "$$" ] || return 0        # replaced by a newer test
        sm_on && { rm -f "$SM_PID" "$SM_STATE"; return 0; }
        if sm_wan_ok; then
            if sw_r=$(sm_fail); then sw_fails=$((sw_fails + 1)); sw_pass=0; sw_last=$sw_r; else sw_pass=$((sw_pass + 1)); sw_fails=0; fi
        fi
        sw_now=$(date +%s)
        echo "$sw_t0 $sw_why: testing - $sw_pass ok / $sw_fails failed in a row${sw_last:+ (last: $sw_last)}" > "$SM_STATE"
        if [ "$sw_now" -ge "$sw_end" ]; then
            [ $sw_pass -ge 1 ] && { sw_res=ok; break; }
            [ $sw_fails -ge 4 ] && { sw_res=fail; break; }
            [ "$sw_now" -ge $((sw_end + SM_WINDOW)) ] && { sw_res=open; break; }   # internet line down meanwhile: no verdict
        fi
        sleep "$SM_STEP"
    done
    rm -f "$SM_PID" "$SM_STATE"
    case "$sw_res" in
        ok)   echo "$(date +%s) ok $sw_why" > "$SM_LAST"
              if [ -f "$SM_FLAG" ]; then rm -f "$SM_FLAG"; sm_log "self-test ($sw_why) passed - safemode over"; [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1; fi ;;
        open) echo "$(date +%s) open $sw_why: internet line not working" > "$SM_LAST"
              sm_log "self-test ($sw_why) without result: the internet line itself does not work (no rollback for that)" ;;
        fail) echo "$(date +%s) fail $sw_why: $sw_last" > "$SM_LAST"
              if [ -f "$SM_ROLLED" ] && [ "$sw_why" != "apply" ]; then
                  sm_log "self-test ($sw_why) failed: $sw_last - no second rollback this boot"
              else
                  sm_rollback "$sw_last (after $sw_why)"
              fi ;;
    esac
    return 0
}

sm_rollback() {
    mkdir -p "$ADDON_DIR"
    echo "$(date +%s) $1" > "$SM_RT"; echo "$(date +%s) $1" > "$SM_FLAG"; : > "$SM_ROLLED"
    sm_log "$1 - all rules of ASN Manager taken out (lists and settings stay). Apply in the WebUI or \"ASNmanager.sh safemode off\" turns them on again"
    sm_disable
    # did that help? Still broken with a working internet line = not caused by ASN Manager: put the rules back
    sleep 20; sr_bad=0; sr_n=0
    while [ $sr_n -lt 4 ]; do
        if sm_wan_ok; then if sm_fail >/dev/null; then sr_bad=$((sr_bad + 1)); else sr_bad=0; break; fi; fi
        sr_n=$((sr_n + 1)); sleep "$SM_STEP"
    done
    if [ $sr_bad -ge 3 ]; then
        : > "$SM_NOTUS"; rm -f "$SM_FLAG"
        sm_log "still broken without the rules of ASN Manager - the problem is elsewhere; rules put back"
        echo "$(date +%s) notus $1" > "$SM_LAST"
        SM_NOWATCH=1; sm_restore >/dev/null 2>&1; SM_NOWATCH=""
        return 0
    fi
    sm_mail "$1"
    [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
    return 0
}

# takes every rule of ASN Manager out; the lists, settings and learned domain addresses stay
sm_disable() {
    cu_learned_save force >/dev/null 2>&1
    # dnsmasq: all blocks of ASN Manager out of dnsmasq.conf.add, one restart
    if [ -f "$DNSMASQ_ADD" ] && grep -q '^# ASNmanager ' "$DNSMASQ_ADD"; then
        awk '/^# ASNmanager [a-z]* begin$/ { s = 1; next } s && /^# ASNmanager [a-z]* end$/ { s = 0; next } !s' "$DNSMASQ_ADD" > "$DNSMASQ_ADD.asnm"
        if [ -s "$DNSMASQ_ADD.asnm" ]; then mv -f "$DNSMASQ_ADD.asnm" "$DNSMASQ_ADD"; else rm -f "$DNSMASQ_ADD.asnm" "$DNSMASQ_ADD"; fi
        dnsmasq_restart
    fi
    # DNS per line / per device: rules, stand-in addresses, Unbound, AdGuard Home clients (sm_on: everything out)
    dnsf_sync >/dev/null 2>&1
    # failover, VPN Director copies, tunnel protection, speed test
    ks_clear; ex_clear; dl_clear
    for sd_p in "$FO_SELF_PRIO" "$FO_VPND_PRIO" $((FO_VPND_PRIO - 1)) "$EP_PRIO"; do
        while ip rule del prio "$sd_p" 2>/dev/null; do :; done
    done
    st_cleanup >/dev/null 2>&1
    # counting rules (they use the sets); the statistics put them back when the sets are there again
    ts_remove_rules >/dev/null 2>&1
    # domain sets and their rules
    for sd_s in $(ipset list -n 2>/dev/null | grep -E '^ASN[CD]_'); do cu_rules_del "$sd_s"; asnm_set_drop "$sd_s"; done
    # ASN sets, their rules and routing rules of every target
    cleanup_rules
    for sd_t in $VALID_DESTS; do
        sd_m=$(get_target_info "$sd_t" | cut -d' ' -f2); [ -n "$sd_m" ] || continue
        while ip rule del fwmark "$sd_m/$MARK_MASK" 2>/dev/null; do :; done
        mark_old_rules_del "$sd_m"
    done
    agh_ipset_prune >/dev/null 2>&1
    rm -f "$CU_GROUPS" "$CU_STATUS" /tmp/asnmanager-dnsmasq.lines "$APPLIED_ASNS" /tmp/asn_groups.txt
    ip route flush cache 2>/dev/null
    return 0
}

# safemode off: rules on again (Apply from cache), DNS / failover / suggestions as set
sm_restore() {
    rm -f "$SM_RT" "$SM_FLAG"
    sm_log "turned off - rules of ASN Manager are applied again"
    sgd_write >/dev/null 2>&1
    cli_apply cache
    fo_round_safe >/dev/null 2>&1
    return 0
}

sm_mail() {
    [ "$(mail_mode)" = "off" ] && return 0
    mail_amtm_ok || return 0
    sm_txt=/tmp/asnmanager-sm-mail.txt
    {
        echo "ASN Manager v$SCRIPT_VERSION on $(nvram get productid 2>/dev/null) has switched to safemode."
        echo ""
        echo "Reason: $1"
        echo "Time:   $(date '+%Y-%m-%d %H:%M:%S')"
        echo ""
        echo "The router itself still reached the internet, but DNS, dnsmasq or the LAN routing did not work with the"
        echo "rules of ASN Manager. All of its rules were taken out; your lists and settings are kept."
        echo ""
        echo "After the next reboot ASN Manager starts normally once more and tests itself again."
        echo "To turn the rules on again now: Apply in the WebUI, or on the command line: /jffs/scripts/ASNmanager.sh safemode off"
    } > "$sm_txt"
    mail_send "ASN Manager: safemode - rules taken out" "$sm_txt" >/dev/null 2>&1
    rm -f "$sm_txt"
}

# for data.js
sm_json() {
    sj_on=0; sm_on && sj_on=1
    sj_f=0; [ -f "$SM_FLAG" ] && sj_f=1
    sj_ts=0; sj_why=""
    if [ -f "$SM_FLAG" ]; then read -r sj_ts sj_why < "$SM_FLAG"; elif [ -f "$SM_RT" ]; then read -r sj_ts sj_why < "$SM_RT"; fi
    case "$sj_ts" in ''|*[!0-9]*) sj_ts=0 ;; esac
    sj_run=0; sj_p=$(cat "$SM_PID" 2>/dev/null); [ -n "$sj_p" ] && [ -d "/proc/$sj_p" ] && sj_run=1
    sj_last=$(cat "$SM_LAST" 2>/dev/null)
    printf '"safemode":{"on":%s,"flag":%s,"ts":%s,"why":"%s","testing":%s,"last":"%s"},' \
        "$sj_on" "$sj_f" "$sj_ts" "$(json_esc "$sj_why")" "$sj_run" "$(json_esc "$sj_last")"
}

sm_status() {
    if sm_on; then echo "Safemode: ON since $(date -d "@$(cut -d' ' -f1 "$SM_RT")" '+%Y-%m-%d %H:%M' 2>/dev/null) - $(cut -d' ' -f2- "$SM_RT")"
                   echo "All rules of ASN Manager are out. \"safemode off\" (or Apply) turns them on again."
    elif [ -f "$SM_FLAG" ]; then echo "Safemode: off - the last boot ended in safemode ($(cut -d' ' -f2- "$SM_FLAG")); the self-test decides again"
    else echo "Safemode: off"; fi
    sl_p=$(cat "$SM_PID" 2>/dev/null)
    if [ -n "$sl_p" ] && [ -d "/proc/$sl_p" ] && grep -q 'safemode' "/proc/$sl_p/cmdline" 2>/dev/null; then
        if [ -s "$SM_STATE" ]; then read -r ss_t ss_r < "$SM_STATE"; echo "Self-test: running since $(date -d "@$ss_t" '+%H:%M:%S' 2>/dev/null) ($ss_r)"
        else echo "Self-test: running"; fi
    fi
    [ -s "$SM_LAST" ] && { read -r sl_t sl_r < "$SM_LAST"; echo "Last self-test: $(date -d "@$sl_t" '+%Y-%m-%d %H:%M' 2>/dev/null) $sl_r"; }
    return 0
}

cli_safemode() {
    case "$1" in
        status|"") sm_status ;;
        on)        sm_on && { echo "Safemode is already on."; return 0; }
                   mkdir -p "$ADDON_DIR"; echo "$(date +%s) turned on by hand" > "$SM_RT"; echo "$(date +%s) turned on by hand" > "$SM_FLAG"
                   sm_log "turned on by hand"; sm_disable; echo "Safemode on: all rules of ASN Manager taken out (lists and settings kept)." ;;
        off)       if sm_on || [ -f "$SM_FLAG" ]; then sm_restore; else echo "Safemode is off."; fi ;;
        test)      sm_test ;;
        watch)     sm_watch "$2" ;;
        boot)      sm_hook_sync; rm -f "$SM_RT" "$SM_ROLLED" "$SM_NOTUS"; sm_watch boot ;;
        *)         echo "Usage: safemode status | on | off | test"; return 1 ;;
    esac
    [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
    return 0
}

cli_usage() {
    cat << USAGE_EOF
ASN Manager v${SCRIPT_VERSION} - usage: ASNmanager.sh [command]
  (no command)                       interactive menu
  list                               show ASN list
  add <TARGET> <ENTRY>... [--src IP] [--note TEXT] add ASN(s), IP/CIDR ranges or domains (AS15169 1.2.3.0/24 *.example.com), TARGET: ${VALID_DESTS}
  preset <1-${PRESET_COUNT}> <TARGET> [--src IP]  add a service preset
  presets                            list service presets
  remove <ENTRY>...                  remove ASN(s) / entries (ASN, C1 ... id from "list", IP/CIDR or domain)
  clear                              remove all ASNs
  off <ENTRY>...                     switch rules off without deleting them (ASN, C1 ..., IP/CIDR or domain)
  on <ENTRY>...                      switch rules on again
  aghext <http://IP:port> <user> [password] | off | status   external AdGuard Home: its answers fill the domain entries
  domresolve off | 5 | 10 | 15 | 30 | 60   the router looks the domain entries up itself every N minutes
  domfeed [status]                   state of the two above
  apply [full]                       apply rules: from the saved subnets, only new ASNs are downloaded
                                     (only the IP / domain entries if the ASN list is unchanged); full = download all
  reload                             same as "apply full"
  retry                              rebuild from cache, download only missing/failed ASNs
  edit <ASN|Cn> <TARGET> [SRC-IP]    change target / source IP of an ASN or custom entry
  custom list | apply | early | purge   custom entries (IP/CIDR, domains): list / apply (done by "apply") / purge
  custom learned [ID]                addresses dnsmasq has learned for the domain entries
  note <ASN|C1> [text]               note for an entry (no text = remove it)
  names                              look up the names (holders) of all ASNs in the list now
  dns                                is dnsmasq running, who answers DNS, does DHCP answer?
  import <replace|merge> <ASN:TARGET:SRC>[,...]  import entries
  status                             ipset status
  test <IP|domain>                   check which route a target takes
  explain <IP|domain> [device IP]    which entry catches it, which rule wins, which interface it leaves through, DNS answer
  device <IP>                        rules that apply to a device, its normal way, its current connections and their route
  dnschain                           DNS chain (port 53 -> dnsmasq -> its servers) with a learning test of a domain entry
  diag [full]                        diagnostic bundle (/tmp/asnmanager-diag.txt, personal data masked) to attach to a bug report; full = domains in clear text
  lookup <IP|domain>                 find the ASN of a target
  trace <IP|domain>                  traceroute
  ifaces                             public IP / country per interface
  schedule <days> <HH:MM>            auto-refresh schedule
  stats enable | disable | reset     traffic statistics (per ASN and client) on / off / off + delete numbers
  stats show | unknown | probe       print numbers / list addresses without counter rule / self-check
  stats saving on | off              save the numbers hourly on the USB device (default) / keep them in RAM only
  stats mode asn | iface             statistics per ASN (exact) / per interface and device only (cheaper for the CPU)
  suggest domains on | off           suggestions by domain as well (dnsmasq writes its lookups to a file in RAM)
  suggest hide|unhide <ASN|domain>   hide a suggestion / show it again ("suggest hidden" lists them)
  rulemode combined | single         marking rules: one combined set per target (fast) / one rule per ASN (apply the rules afterwards)
  stats diag                         where do the statistics hang? (loop, lock, hook, timing)
  stats repair                       statistics do not count: clean temporary files, set up the counting again (numbers are kept)
  update check | install             look for a new version on GitHub / install it (the WebUI offers this as well)
  check                              routing check: does every ASN leave through its target interface? (also every 5 min)
  failover set WGC1 WGC2,WAN1        failover chain for a target (up to 2 fallbacks, BLOCK = block the traffic)
  failover clear WGC1 | show | once  remove a chain / show the state / run one check round now
  failover killswitch on | off       a VPN line that is down (no working fallback): block its entries instead of the normal way
  guard                              show the VPN servers that always go via WAN (tunnel protection)
  install                            set up ASN Manager (used by the installer)
  job [clear]                        show the running WebUI job / remove a stuck job lock
  speedtest <TARGET|all>             measure download / upload / ping through one target interface
  backup [dir|show]                  write a backup (ASN list, schedule, failover chains, settings) / print it
  restore <file> [--only asn,schedule,failover,settings] [--merge]   restore a backup (all or only the chosen parts)
  rescue                             stop stuck ASN Manager jobs, remove locks, restart failover and statistics
  amtmupdate [check]                 update for amtm (check: exit code 0 = amtm may update)
  mail off|daily|weekly|test|check|status  e-mail on new versions (amtm e-mail settings; a notice only)
  verify                             check the signatures of the installed script and WebUI page
  shortcut [on|off|status]           the short command "asn" that starts ASN Manager (on by default)
  exclude list | set <IP|net>,... | none   devices / networks ASN Manager leaves alone (e.g. the guest network)
  devline list | set <IP|net> <TARGET> | del <IP|net> | none
                                     a device via one line (e.g. a PC via WAN2) - its entries still win
  languard on | off | status         the router always reaches its LAN / guest networks (also with a VPN kill switch)
  vpnwatch on | off | status         after a WAN event: start WireGuard clients that are switched on but not running
  safemode status | on | off | test  self-test with rollback: show / take all rules out / put them back / test the router now
  devices                            all active devices: normal way, open connections per line, DNS
  agh login <user> [password] | logout | status  login of AdGuard Home: "DNS per device" changes its clients without restarting it
  webui install [local] | enable | disable | update | uninstall | mount | unmount | export
  webui location <vpn|addons>        show the tab in the VPN (default) or the Addons menu
USAGE_EOF
}

cli_main() {
    cmd="$1"; [ $# -gt 0 ] && shift
    case "$cmd:$1" in webui:update|webui:mount|stats:boot|check:run) upd_post ;; esac
    rc=0
    case "$cmd" in
        list)     cli_list ;;
        add)      cli_add "$@" ;;
        preset)   cli_preset "$@" ;;
        presets)  print_presets ;;
        remove|del) cli_remove "$@" ;;
        off|disable) cli_off "$@" ;;
        aghext)   aghext_set "$@" ;;
        domresolve) df_res_set "$1" ;;
        domfeed)
            case "$1" in
                run)    df_run ;;
                cron)   df_cron_sync ;;
                *)      df_status ;;
            esac ;;
        on|enable)   cli_on "$@" ;;
        clear)    cli_clear ;;
        apply)    cli_apply "${1:-smart}" ;;
        reload)   cli_apply force ;;
        retry)    cli_apply cache ;;
        edit)     cli_edit "$@" ;;
        note)     cli_note "$@" ;;
        names)    names_fill 200
                  [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
                  cut -d: -f1 "$ASN_FILE" 2>/dev/null | grep -E '^[0-9]+$' | sort -n -u | while read -r nm_a; do
                      nm_n=$(name_of "$nm_a"); printf 'AS%-10s %s\n' "$nm_a" "${nm_n:-(no name found - tried again in a day)}"
                  done ;;
        dns)      cli_dns ;;
        import)   cli_import "$@" ;;
        status)   ipset_status_report ;;
        test)     if is_valid_host "$1"; then route_test "$1"; else echo "Usage: test <IP|domain>"; false; fi ;;
        lookup)   cli_lookup "$1" ;;
        trace)    cli_trace "$1" ;;
        ifaces)   iface_ips_report ;;
        pubip)    pubip_export && cat "$WEB_DIR/pubip.js" ;;
        schedule) cli_schedule "$1" "$2" ;;
        webui)
            case "$1" in
                install)   rm -f "$ADDON_DIR/webui.disabled"; webui_install "$2" ;;
                enable)    webui_enable ;;
                disable)   webui_disable ;;
                update)    webui_install ;;
                uninstall) webui_uninstall ;;
                mount)     webui_mount ;;
                unmount)   webui_unmount ;;
                export)    web_export ;;
                location)  webui_set_location "$2" ;;
                *)         cli_usage; false ;;
            esac ;;
        stats)    ts_cli "$@" ;;
        guard)    ep_show; nv_refresh; rt_heal ;;
        job)      cli_job "$1" ;;
        speedtest) st_cli "$1" ;;
        rulemode) rules_set_mode "$1" ;;
        explain)  cli_explain "$1" "$2" ;;
        device)   cli_device "$1" ;;
        dnschain) cli_dnschain ;;
        diag)     cli_diagpack "$1" ;;
        dnstls)    case "$1" in
                       on|off) dnsf_tls_set "$1" ;;
                       *)      dnsf_status ;;
                   esac
                   [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1 ;;
        dnsdevice) case "$1" in
                       on|off) dnsd_set "$1" ;;
                       cache)  dnsd_cache_set "$2" ;;
                       *)      dnsf_status ;;
                   esac
                   [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1 ;;
        dnsfollow) case "$1" in
                       on|off) dnsf_set "$1" ;;
                       sync)   dnsf_sync; dnsf_status ;;
                       server) shift; dnsf_server_set "$@" ;;
                       *)      dnsf_status ;;
                   esac
                   [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1 ;;
        suggest)  case "$1" in
                      domains) sgd_set "$2" ;;
                      hide|unhide) sg_hide "$@" ;;
                      hidden) cat "$(sg_hidden_file)" 2>/dev/null ;;
                      *) echo "Usage: suggest domains on | off | hide <ASN|domain>... | unhide <ASN|domain>... | hidden"; false ;;
                  esac ;;
        custom)   cli_custom "$@" ;;
        backup)
            case "$1" in
                show) backup_text ;;
                *)    bk_p=$(backup_write "${1:-/jffs}") && echo "Backup created: $bk_p" ;;
            esac ;;
        restore)  cli_restore "$@" ;;
        rescue)   cli_rescue ;;
        install)  cli_install ;;
        verify)   sig_status ;;
        shortcut) case "$1" in
                      on)     sc_on ;;
                      off)    sc_off ;;
                      ensure) sc_ensure ;;
                      *)      sc_status ;;
                  esac ;;
        amtmupdate)
            [ "$1" = "check" ] && return 0
            cli_amtmupdate ;;
        failover)
            case "$1" in
                run)     fo_run_cron ;;
                once)    fo_round_safe; fo_show ;;
                cron)    fo_cron_sync ;;
                set)     fo_set "$2" "$3" ;;
                clear)   fo_set "$2" "" ;;
                vpnd)    fo_vpnd_set "$2" ;;
                killswitch) ks_set "$2" ;;
                show|"") fo_show ;;
                *)       echo "Usage: failover show | set <TARGET> <FALLBACK>[,<FALLBACK>] | clear <TARGET> | vpnd on|off | killswitch on|off | once"; false ;;
            esac ;;
        check)
            case "$1" in
                run) proc_reap; ts_ensure_loop >/dev/null 2>&1; sm_hook_sync; agh_ipset_guard
                     [ -d "$WEB_DIR" ] && [ ! -f "$WEB_DIR/failover.js" ] && fo_export >/dev/null 2>&1
                     # WebUI tab lost its page (another add-on took the same userN.asp at boot, e.g. MerlinAU): mount it again
                     if webui_enabled && [ -s "$WEBUI_SRC" ] && [ -f "$ADDON_DIR/webui_page" ] && ! webui_mounted_ok; then
                         logger -t ASNmanager "WebUI tab: its page was missing or taken by another add-on - mounted again"
                         webui_mount >/dev/null 2>&1
                     fi
                     # the lookup log lines of dnsmasq (suggestions by domain): put back when safemode or a reboot after
                     # safemode left them out (dnsmasq is restarted only when they changed)
                     sm_on || sgd_write >/dev/null 2>&1; cu_learned_save >/dev/null 2>&1; dns_export >/dev/null 2>&1; sgd_trim; rc_run_once
                     { dnsf_on || dnsd_on; } && dnsf_sync >/dev/null 2>&1
                     # new ASN names: write the page data again so they show up without a manual refresh
                     nm_before=$(md5sum "$NAMES_FILE" 2>/dev/null | cut -c1-32)
                     names_fill 12 >/dev/null 2>&1
                     [ "$(md5sum "$NAMES_FILE" 2>/dev/null | cut -c1-32)" != "$nm_before" ] && [ -f "$ADDON_DIR/webui_page" ] && web_export >/dev/null 2>&1
                     mail_check >/dev/null 2>&1 ;;
                *)   rc_print ;;
            esac ;;
        mail)
            case "$1" in
                off|daily|weekly) mail_set "$1" ;;
                test)        mail_test ;;
                check)       mail_check force; mail_status ;;
                status|"")   mail_status ;;
                *)           echo "Usage: mail off|daily|weekly|test|check|status"; false ;;
            esac ;;
        agh)
            case "$1" in
                login)       [ -n "$2" ] || { echo "Usage: agh login <user> [password] (asks for the password if left out)"; return 1; }
                             al_p=$3; if [ -z "$al_p" ]; then printf 'AdGuard Home password: '; stty -echo 2>/dev/null; read -r al_p; stty echo 2>/dev/null; echo; fi
                             rm -f "$AGH_AUTH.refused"; agh_login "$2" "$al_p" ;;
                logout|off)  rm -f "$AGH_AUTH.refused"; agh_login off ;;
                status|"")   agh_login_status ;;
                *)           echo "Usage: agh login <user> [password] | logout | status"; false ;;
            esac ;;
        update)
            case "$1" in
                check)       upd_check; sed 's/[{}"]//g' "$WEB_DIR/update.js" 2>/dev/null ;;
                install|"")  cli_update ;;
                *)           echo "Usage: update check | install"; false ;;
            esac ;;
        service_event) service_event "$1" "$2"; return 0 ;;
        devices)  cli_devices ;;
        safemode) cli_safemode "$@" ;;
        early)    cli_early ;;
        dnsmasqconf) cli_dnsmasq_conf "$1" ;;
        aghguard) agh_ipset_guard ;;
        exclude)  case "$1" in
                      ""|list) if ex_list | grep -q .; then ex_list | while read -r el_a; do echo "$el_a  $(dg_devname "${el_a%%/*}")"; done; else echo "No excluded devices."; fi ;;
                      set)     shift; ex_set "$(echo "$*" | tr ' ' ',')" ;;
                      none|clear) ex_set none ;;
                      *)       echo "Usage: exclude list | set <IP|network>[,...] | none"; false ;;
                  esac ;;
        devline)  cli_devline "$@" ;;
        languard) cli_languard "$1" ;;
        vpnwatch) cli_vpnwatch "$1" ;;
        wanwatch) cli_wanwatch "$1" "$2" ;;
        routes)   case "$1" in heal) sm_on || { nv_refresh; rt_heal; } ;; wait) rt_heal_wait ;; *) echo "Usage: routes heal | wait"; false ;; esac ;;
        help|-h|--help) cli_usage ;;
        *)        cli_usage; false ;;
    esac
    rc=$?
    case "$cmd" in dnstls|dnsdevice|dnsfollow|failover) case "$1" in on|off|set|clear|vpnd|server) sm_watch_start "$cmd" ;; esac ;; esac
    # Keep the WebUI view in sync after CLI changes
    case "$cmd" in add|preset|remove|del|clear|apply|reload|retry|edit|import|schedule|restore|custom|exclude|devline)
        [ -f "$ADDON_DIR/webui_page" ] && [ -z "$ASNM_NOEXPORT" ] && web_export ;;
    esac
    return $rc
}

# Not started as /jffs/scripts/ASNmanager.sh (old one-line installer "sh -c \"$(curl ...)\"" or a copy somewhere
# else): put the script in place first, then install from there - so the installed file is exactly the hosted one.
if { [ $# -eq 0 ] || [ "$1" = "install" ]; } && [ "$0" != "$SCRIPT_PATH" ] && [ "$(readlink -f "$0" 2>/dev/null)" != "$SCRIPT_PATH" ]; then
    mkdir -p "$(dirname "$SCRIPT_PATH")"
    if [ -f "$0" ] && grep -q '^version=' "$0" 2>/dev/null; then
        sed 's/\r$//' "$0" > "$SCRIPT_PATH.new" && mv -f "$SCRIPT_PATH.new" "$SCRIPT_PATH"
    else
        echo "Installing ASN Manager to $SCRIPT_PATH ..."
        if ! gh_get --connect-timeout 10 -m 60 "https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/main/ASNmanager.sh" -o "$SCRIPT_PATH.new" || [ ! -s "$SCRIPT_PATH.new" ]; then
            rm -f "$SCRIPT_PATH.new"; echo "Download failed - nothing installed."; exit 1
        fi
        sig_allow "$SCRIPT_PATH.new" sh ASNmanager.sh || { rm -f "$SCRIPT_PATH.new"; echo "Download refused: $SIG_ERR - nothing installed."; exit 1; }
        mv -f "$SCRIPT_PATH.new" "$SCRIPT_PATH"
    fi
    chmod 755 "$SCRIPT_PATH"
    exec "$SCRIPT_PATH" install
fi

[ $# -gt 0 ] && { cli_main "$@"; exit $?; }

webui_auto
sc_ensure
ts_ensure_loop

while true; do
    show_menu
    read -r opt || { echo; exit 0; }      # no input any more (Ctrl+D, closed pipe): end instead of redrawing the menu forever
    act=$(menu_action "$opt")
    case $act in
        list)
            clear
            if [ ! -s "$ASN_FILE" ] && [ ! -s "$CUSTOM_FILE" ]; then
                echo -e "${YELLOW}--- Current ASN Routing List ---${NC}\n"
                echo -e "${RED}ASN list is currently empty.${NC}"
                echo "" && echo -n "Press Enter to return..." && read -r _
            else
                print_section() {
                    sec_title="$1"
                    sec_pattern="$2"
                    
                    sec_file="/tmp/asn_sec_$$.tmp"
                    grep -E "$sec_pattern" "$ASN_FILE" > "$sec_file"
                    
                    if [ -s "$sec_file" ]; then
                        echo -e "${YELLOW}--- ${sec_title} ---${NC}"
                        echo -e "${CYAN}ASN -> TARGET           | ASN -> TARGET${NC}"
                        echo -e "--------------------------------------------------------"
                        
                        TMP_LIST="/tmp/asn_display_$$.tmp"
                        > "$TMP_LIST"
                        while IFS=':' read -r asn dest src_ip; do
                            [ -z "$asn" ] && continue
                            printf "AS%-7s -> %-8s" "$asn" "$dest" >> "$TMP_LIST"
                            [ -n "$src_ip" ] && echo " [${src_ip}]" >> "$TMP_LIST" || echo "" >> "$TMP_LIST"
                        done < "$sec_file"
                        
                        awk '
                        {
                            left[NR] = $0;
                        }
                        END {
                            n = NR;
                            half = int((n + 1) / 2);
                            for (i = 1; i <= half; i++) {
                                l = left[i];
                                r = (i + half <= n) ? left[i + half] : "";
                                printf " %-22s | %s\n", l, r;
                            }
                        }' "$TMP_LIST"
                        echo ""
                        rm -f "$TMP_LIST"
                    fi
                    rm -f "$sec_file"
                }

                echo -e "${YELLOW}=== Current ASN Routing List (Grouped by Interface) ===${NC}\n"
                
                print_section "WAN / Gateway" ":(WAN|WAN1|WAN2)(:|$)"
                print_section "OpenVPN Clients (OVPN)" ":OVPN[1-5](:|$)"
                print_section "WireGuard Clients (WGC)" ":WGC[1-5](:|$)"
                cu_print_section
                
                echo -n "Press Enter to return to main menu..."
                read -r _
            fi
            ;;
        add)
            clear
            echo -e "${YELLOW}--- Add ASN(s), IP/CIDR ranges or domains ---${NC}"
            echo "Examples: AS15169  |  181.209.202.0/24  |  *.googlevideo.com (the domain and all its subdomains)"
            echo -n "Enter entries (separated by comma or space): "
            read -r new_asns
            if [ -n "$new_asns" ]; then
                prompt_destination
                if [ "$SELECTED_DEST" != "CANCEL" ]; then
                    prompt_source_ip
                    cli_add "$SELECTED_DEST" "$new_asns" --src "$SELECTED_SRC_IP"
                    echo "$new_asns" | grep -qE '[A-Za-z]{2,}\.[A-Za-z]' && echo -e "${YELLOW}Domains only work for devices that use the router as their DNS server (not with DoH / fixed DNS servers).${NC}"
                fi
            fi
            sleep 2.5
            ;;
        find)
            clear
            echo -n "Enter Domain or IP: "
            read -r target
            if [ -n "$target" ]; then
                clean_target=$(echo "$target" | sed -E 's#https?://##' | cut -d'/' -f1)
                lookup_ip="$clean_target"
                echo "$clean_target" | grep -q '[^0-9.]' && lookup_ip=$(nsl "$clean_target" 2>/dev/null | nsl_v4 | head -n 1)
                if [ -n "$lookup_ip" ]; then
                    asn_info=$(curl -fsSk --connect-timeout 5 -m 10 "http://ip-api.com/line/$lookup_ip?fields=as")
                    echo -e "Result: ${GREEN}$asn_info${NC}"
                    asn_num=$(echo "$asn_info" | grep -oE '[Aa][Ss][0-9]+|[0-9]+' | head -n 1 | sed -E 's/[Aa][Ss]//g')
                    if [ -n "$asn_num" ]; then
                        if grep -q "^${asn_num}:" "$ASN_FILE"; then
                            echo -e "${YELLOW}AS$asn_num is already in the list.${NC}"
                            echo -n "Remove it? (y/n): " && read -r rem_c
                            [ "$rem_c" = "y" ] && sed -i "/^${asn_num}:/d" "$ASN_FILE" && echo -e "${GREEN}Removed.${NC}"
                        else
                            echo -n "Add AS$asn_num to list? (y/n): " && read -r add_c
                            if [ "$add_c" = "y" ]; then
                                prompt_destination
                                [ "$SELECTED_DEST" != "CANCEL" ] && prompt_source_ip && echo "${asn_num}:${SELECTED_DEST}:${SELECTED_SRC_IP}" >> "$ASN_FILE" && sort -u "$ASN_FILE" -o "$ASN_FILE" 2>/dev/null && echo -e "${GREEN}Added.${NC}"
                            fi
                        fi
                    fi
                fi
            fi
            echo "" && echo -n "Press Enter to return..." && read -r _
            ;;
        presets) service_presets ;;
        remove) remove_menu ;;
        apply)
            clear
            echo -e "${YELLOW}--- Build & apply routing rules ---${NC}"
            echo -e " [1] Apply rules (from the saved subnets, only new ASNs are downloaded - fast)"
            echo -e " [2] Reload all subnets and apply (downloads every ASN again)"
            echo -e " [0] Cancel"
            echo -n "Select [1]: "; read -r ap_opt
            case "${ap_opt:-1}" in
                1) echo ""; cli_apply smart ;;
                2) echo ""; cli_apply force ;;
            esac
            echo "" && echo -n "Press Enter to return..." && read -r _
            ;;
        ipset)
            clear
            ipset_status_report
            echo "" && echo -n "Press Enter to return..." && read -r _
            ;;
        test)
            clear
            echo -n "Enter IP or Domain to test: " && read -r target
            [ -n "$target" ] && route_test "$target"
            echo "" && echo -n "Press Enter to return..." && read -r _
            ;;
        ifips) show_interface_ips ;;
        trace)
            clear
            echo -n "Enter IP/Domain to traceroute: " && read -r target
            if [ -n "$target" ]; then
                echo -e "\n${YELLOW}--- Running Traceroute (Press [Enter] to abort & return) ---${NC}\n"
                traceroute -n -m 12 "$target" &
                TR_PID=$!
                read -r _
                kill -9 $TR_PID 2>/dev/null
                wait $TR_PID 2>/dev/null
            fi
            ;;
        update) update_self ;;
        schedule) configure_schedule ;;
        backup) backup_restore_menu ;;
        uninstall) uninstall_menu ;;
        webui) webui_menu ;;
        edit) edit_menu ;;
        check) check_menu ;;
        failover) failover_menu ;;
        job) job_menu ;;
        speed) speed_menu ;;
        exit) clear; exit 0 ;;
    esac
done
