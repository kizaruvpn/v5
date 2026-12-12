#!/usr/bin/env bash
# Existing VPS only: replace the eight menu files affected by the SlowDNS migration.
set -euo pipefail
umask 077
[ "$(id -u)" = 0 ] || { echo 'Jalankan sebagai root.' >&2; exit 1; }
[ -d /usr/local/sbin ] || { echo 'Menu v5 belum ditemukan.' >&2; exit 1; }
for c in wget sha256sum python3 install; do command -v "$c" >/dev/null || exit 1; done
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
wget -O "$work/menu.zip" https://raw.githubusercontent.com/kizaruvpn/v5/main/Cdy/menu.zip
printf '%s  %s\n' '79377b0bb9670a77259d741158e1c1f1389cbcfdbbfb7ef7dc27865908f4ca33' "$work/menu.zip" | sha256sum -c -
files=(add-ssh trial-ssh user-ssh sd m-ftr run backup restore)
python3 - "$work" "${files[@]}" <<'PY'
import sys,zipfile
from pathlib import Path
p=Path(sys.argv[1])
with zipfile.ZipFile(p/'menu.zip') as z:
    for n in sys.argv[2:]:
        (p/n).write_bytes(z.read('menu/'+n,pwd=b'HeyHeyMauDecryptYaAwokawok'))
PY
for f in "${files[@]}"; do bash -n "$work/$f"; done
for f in "${files[@]}"; do
  if [ -L "/usr/local/sbin/$f" ] || { [ -e "/usr/local/sbin/$f" ] && [ ! -f "/usr/local/sbin/$f" ]; }; then
    echo "Lokasi menu $f tidak standar; tidak diubah." >&2; exit 1
  fi
done
backup=$(mktemp -d /root/slowdns-menu-before.XXXXXX)
for f in "${files[@]}"; do
  if [ -f "/usr/local/sbin/$f" ]; then cp -a -- "/usr/local/sbin/$f" "$backup/"; fi
done
for f in "${files[@]}"; do install -m 0755 "$work/$f" "/usr/local/sbin/$f"; done
printf 'Delapan menu terkait SlowDNS diperbarui. Salinan lama: %s\nBuka menu > 10 > 8. Tidak ada service lain yang direstart.\n' "$backup"
