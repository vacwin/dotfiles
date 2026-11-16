#!/bin/sh

if [ "$(uname)" = "Darwin" ]; then
    vpn=""
    iface=$(route -n get default 2>/dev/null | awk '/interface:/{print $2; exit}')
    case "$iface" in
        utun* | ipsec* | ppp*) vpn=" VPN"; iface="" ;;
    esac
    # behind a VPN (or no route): first physical interface that has an address
    if [ -z "$iface" ]; then
        for i in en0 en1 en8 en10; do
            ipconfig getifaddr "$i" >/dev/null 2>&1 && { iface="$i"; break; }
        done
    fi
    ip_addr=$(ipconfig getifaddr "$iface" 2>/dev/null)
    summary=$(ipconfig getsummary "$iface" 2>/dev/null)
    # macOS 14.4+ redacts the SSID for CLI tools unless `sudo ipconfig setverbose 1`
    ssid=$(printf '%s\n' "$summary" | awk -F' : ' '/^ +SSID : /{print $2; exit}')
    case "$ssid" in
        "" | "<redacted>")
            if printf '%s\n' "$summary" | grep -q 'InterfaceType : WiFi'; then
                ssid="wifi"
            else
                ssid="${iface:-offline}"
            fi
            ;;
    esac
    if [ -z "$vpn" ] && scutil --nc list 2>/dev/null | grep -q '^\* (Connected).*VPN'; then
        vpn=" VPN"
    fi
else
    iface=$(ip route 2>/dev/null | awk '/default/{print $5}' | head -1)
    ip_addr=$(ip route get 1 2>/dev/null | awk '{print $7}' | head -1)
    ssid="$iface"
    vpn=""
    if ip link show tun0 2>/dev/null | grep -q UP || \
       ip link show wg0  2>/dev/null | grep -q UP; then
        vpn=" VPN"
    fi
fi

host=$(hostname -s)
echo "${host} ${ip_addr} ${ssid}${vpn}"
