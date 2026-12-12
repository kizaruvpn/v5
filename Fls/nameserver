#!/bin/bash
# SlowDNS HC manual installer for v5 (Features -> Install SlowDns).
set -euo pipefail
REPO='https://raw.githubusercontent.com/kizaruvpn/v5/main'
SHA='a0799f9a3cfb9b5a7633af4d8c38dede50e89f0c33e2f5ad42b8c3ad1ae97895'
WORK=/etc/slowdns
UNIT=/etc/systemd/system/slowdns.service
SELF=$(readlink -f -- "$0")
TMP=''
fail() { echo "SlowDNS: $*" >&2; exit 1; }
finish() {
    local rc=$?
    trap - EXIT
    [[ -z "$TMP" ]] || rm -rf -- "$TMP"
    # The original menu downloads ./nameserver without -O. Avoid stale copies.
    if [[ "$0" == ./nameserver && "$SELF" == /root/nameserver ]]; then
        rm -f -- "$SELF"
    fi
    if (( rc != 0 )); then echo 'Pemasangan SlowDNS belum berhasil. File konfigurasi dan log tidak dihapus.' >&2; fi
    if [[ -t 0 ]]; then read -r -p 'Tekan Enter untuk kembali...' _ || true; fi
    exit "$rc"
}
trap finish EXIT
[[ $(id -u) == 0 && $(uname -m) == x86_64 ]] || fail 'Gunakan root pada Linux AMD64.'
for cmd in wget sha256sum tar ip ss systemctl iptables python3 iptables-restore flock; do
    command -v "$cmd" >/dev/null || fail "Perintah tidak tersedia: $cmd"
done
exec 9>/run/lock/v5-slowdns-manual.lock
flock -n 9 || fail 'Instalasi SlowDNS lain sedang berlangsung.'
[[ -s /etc/xray/domain && -d /etc/xray ]] || fail 'Selesaikan instalasi v5 dahulu.'
[[ -x /usr/local/sbin/menu ]] || fail 'Menu v5 belum terpasang. Selesaikan instalasi utama dahulu.'
base=$(cat /etc/xray/domain)
base=${base%.}
domain="ns-$base"
[[ "$domain" =~ ^[A-Za-z0-9.-]+$ ]] || fail 'Domain v5 tidak valid.'
# Do not take over an existing legacy installation automatically.
[[ ! -L "$WORK" && ! -L "$UNIT" && ! -L /etc/xray/dns ]] || fail 'Ada symlink pada lokasi SlowDNS; periksa secara manual.'
fragment=$(systemctl show slowdns.service -p FragmentPath --value)
if [[ -e "$WORK" || -n "$fragment" || -e "$UNIT" ]]; then
    [[ -f "$WORK/.v5-hc-package" && $(cat "$WORK/.v5-hc-package") == "$SHA" ]] || fail 'SlowDNS lama terdeteksi. Backup/migrasi key lama diperlukan; tidak ada service yang dihentikan.'
fi
printf 'Domain SlowDNS (sesuai menu SSH): %s\nPort publik: UDP 53; port internal: UDP 5300\n' "$domain"
read -r -p 'Lanjutkan pemasangan SlowDNS? [y/N]: ' answer
[[ "$answer" == y || "$answer" == Y ]] || exit 0
TMP=$(mktemp -d)
archive="$TMP/slowdns-linux-amd64.tar.gz"
# Support a local checkout as well as the original GitHub menu.
local_archive="$(dirname "$SELF")/../SlowDNS/slowdns-linux-amd64.tar.gz"
if [[ -f "$local_archive" ]]; then cp -- "$local_archive" "$archive"; else
    wget --timeout=30 --tries=3 -O "$archive" "$REPO/SlowDNS/slowdns-linux-amd64.tar.gz"
fi
printf '%s  %s\n' "$SHA" "$archive" | sha256sum -c -
mkdir "$TMP/pkg"
tar -xzf "$archive" -C "$TMP/pkg" -- slowdns install.sh README.md
# Use one assigned IPv4 by default rather than auto dual-stack; v5 NAT is IPv4.
mapfile -t ips < <(ip -o -4 addr show scope global | awk '{split($4,a,"/");print a[1]}' | sort -u)
(( ${#ips[@]} > 0 )) || fail 'Tidak ditemukan alamat IPv4 global pada VPS.'
if [[ -f "$WORK/slowdns.env" ]]; then
    grep -Fxq "SLOWDNS_DOMAIN=\"$domain\"" "$WORK/slowdns.env" || fail 'Domain konfigurasi lama berbeda; tidak ditimpa.'
    grep -Eq '^SLOWDNS_UDP_ADDR="[^:]*:5300"$' "$WORK/slowdns.env" || fail 'Port konfigurasi bukan 5300; tidak ditimpa.'
else
    printf 'IPv4 VPS: %s\n' "${ips[*]}"
    read -r -p "Pilih IPv4 listener [${ips[0]}]: " addr
    addr=${addr:-${ips[0]}}
    printf '%s\n' "${ips[@]}" | grep -Fxq "$addr" || fail 'Alamat tersebut tidak terpasang pada VPS.'
fi
# Keep original v5 firewall design. Do not flush/reload/save unrelated rules.
# Check competing redirects before touching the service or firewall.
nat=$(iptables -w 5 -t nat -S PREROUTING)
if ! iptables -w 5 -t nat -C PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 5300 2>/dev/null; then
    if grep -Eq -- '--dport 53([[:space:]]|$)' <<< "$nat"; then fail 'Ada aturan UDP/TCP 53 lain; periksa firewall tanpa menimpanya.'; fi
    if [[ -n $(ss -H -lun 'sport = :53') ]]; then fail 'UDP 53 sedang dipakai; tidak mengubah firewall.'; fi
fi
# Only prepare the two exact existing v5 rules for persistence; no other rules changed.
RULES=/etc/iptables/rules.v4
persist_rules=false
if [[ -L "$RULES" ]]; then
    fail 'rules.v4 berupa symlink; firewall tidak diubah.'
elif [[ -f "$RULES" ]]; then
    persist_rules=true
elif [[ ! -e "$RULES" && -f /etc/rc.local && -x /etc/rc.local ]] &&
    grep -Fxq 'iptables -I INPUT -p udp --dport 5300 -j ACCEPT' /etc/rc.local &&
    grep -Fxq 'iptables -t nat -I PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 5300' /etc/rc.local &&
    systemctl is-enabled --quiet rc-local.service; then
    echo 'Aturan SlowDNS saat boot tersedia di rc.local bawaan v5; rules.v4 tidak diperlukan.'
else
    fail 'rules.v4 tidak tersedia dan aturan boot SlowDNS di rc.local belum terverifikasi; firewall tidak diubah.'
fi
if [[ "$persist_rules" == true ]]; then
python3 - "$RULES" "$TMP/rules.v4" <<'PY'
import sys
from pathlib import Path
src,dst=map(Path,sys.argv[1:])
text=src.read_text()
lines=text.splitlines(keepends=True)
for table,chain,rule in [
 ('filter','INPUT','-A INPUT -p udp -m udp --dport 5300 -j ACCEPT'),
 ('nat','PREROUTING','-A PREROUTING -p udp -m udp --dport 53 -j REDIRECT --to-ports 5300')]:
    starts=[i for i,l in enumerate(lines) if l.strip()=='*'+table]
    if not starts:
        if table!='nat': raise SystemExit('Tabel filter v5 tidak ditemukan.')
        if lines and not lines[-1].endswith('\n'): lines[-1]+='\n'
        lines.extend(['*nat\n',':PREROUTING ACCEPT [0:0]\n',':INPUT ACCEPT [0:0]\n',':OUTPUT ACCEPT [0:0]\n',':POSTROUTING ACCEPT [0:0]\n',rule+'\n','COMMIT\n'])
        continue
    if len(starts)!=1: raise SystemExit('Tabel firewall ambigu.')
    start=starts[0]; end=next(i for i in range(start+1,len(lines)) if lines[i].strip()=='COMMIT')
    normalized=lambda l:l.strip().replace(' -m udp','')
    if any(normalized(l)==normalized(rule) for l in lines[start:end]): continue
    if table=='nat' and any(l.startswith('-A PREROUTING ') and '--dport 53 ' in l for l in lines[start:end]): raise SystemExit('Aturan port 53 tersimpan bentrok; tidak ditimpa.')
    pos=next((i for i in range(start+1,end) if lines[i].startswith('-A ')),end)
    lines.insert(pos,rule+'\n')
dst.write_text(''.join(lines))
PY
if ! cmp -s "$RULES" "$TMP/rules.v4"; then
    iptables-restore --test < "$TMP/rules.v4" || fail 'Validasi aturan SlowDNS gagal; firewall tidak diubah.'
fi
fi
install -d -m 0755 "$WORK"
# Never overwrite existing settings or keys.
for f in slowdns install.sh README.md; do
    [[ ! -L "$WORK/$f" ]] || fail "File $f berupa symlink; tidak ditimpa."
    if [[ -e "$WORK/$f" ]]; then cmp -s "$WORK/$f" "$TMP/pkg/$f" || fail "File $f berbeda; tidak ditimpa."; fi
done
[[ -f "$WORK/slowdns" ]] || install -m 0755 "$TMP/pkg/slowdns" "$WORK/slowdns"
[[ -f "$WORK/install.sh" ]] || install -m 0755 "$TMP/pkg/install.sh" "$WORK/install.sh"
[[ -f "$WORK/README.md" ]] || install -m 0644 "$TMP/pkg/README.md" "$WORK/README.md"
printf '%s\n' "$SHA" > "$WORK/.v5-hc-package"
chmod 0644 "$WORK/.v5-hc-package"
# Leave failure logs/settings intact rather than rolling back silently.
if [[ -f "$WORK/slowdns.env" ]]; then
    bash "$WORK/install.sh" install || fail 'Installer asli gagal. Lihat journalctl -u slowdns --no-pager -n 30.'
else
    printf '%s\n5300\n%s\n127.0.0.1:22\n' "$addr" "$domain" | bash "$WORK/install.sh" install || fail 'Installer asli gagal. Lihat journalctl -u slowdns --no-pager -n 30.'
fi
systemctl is-active --quiet slowdns.service || fail 'Service SlowDNS belum aktif.'
[[ -s "$WORK/server.pub" && -s "$WORK/server.key" ]] || fail 'Key belum tersedia.'
# Preserve all existing firewall rules and add only the missing original v5 SlowDNS rules.
if ! iptables -w 5 -C INPUT -p udp --dport 5300 -j ACCEPT 2>/dev/null; then
    iptables -w 5 -I INPUT -p udp --dport 5300 -j ACCEPT
fi
if ! iptables -w 5 -t nat -C PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 5300 2>/dev/null; then
    iptables -w 5 -t nat -I PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 5300
fi
if [[ "$persist_rules" == true ]] && ! cmp -s "$RULES" "$TMP/rules.v4"; then
    backup=$(mktemp /etc/iptables/rules.v4.slowdns-backup.XXXXXXXX)
    cp -p -- "$RULES" "$backup"
    # Do not reload the firewall. Preserve existing file mode/owner.
    stage=$(mktemp /etc/iptables/.rules.v4.slowdns.XXXXXXXX)
    cp -p -- "$RULES" "$stage"
    cat "$TMP/rules.v4" > "$stage"
    mv -f -- "$stage" "$RULES"
    echo "Backup aturan firewall: $backup"
fi
printf '%s\n' "$domain" > /etc/xray/dns
chmod 0644 /etc/xray/dns
echo 'SlowDNS baru aktif secara lokal. Uji delegasi DNS dan koneksi HTTP Custom.'
echo "NS: $domain"
echo "Public key: $(cat "$WORK/server.pub")"
