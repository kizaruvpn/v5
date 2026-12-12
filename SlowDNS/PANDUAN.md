# SlowDNS native — pemasangan manual

Paket `slowdns-linux-amd64.tar.gz` tidak diubah. Pemasangan dan konfigurasi
berada di `/root/slowdns/` seperti README asli. Tidak menggunakan port 5300,
DNSTT lama, key lama atau folder konfigurasi v5 lama.

## GitHub

Timpa file yang ada dalam ZIP perubahan. Hapus empat file lama berikut dari repo:

- `Cfg/slowdns.sh`
- `Fls/dnstt-client`
- `Fls/dnstt-server`
- `Fls/server`

Jangan hapus file lain. Jika revisi lama pernah menambahkan `SlowDNS/slowdns`,
`SlowDNS/install.sh`, `SlowDNS/README.md` atau `SlowDNS/INTEGRASI-V5.md` ke repo,
file-file tambahan lama tersebut juga tidak diperlukan; paket asli tetap di
`SlowDNS/slowdns-linux-amd64.tar.gz`. Repository ini memakai URL `kizaruvpn/v5`.

## VPS baru

Jalankan instalasi utama v5 biasa. SlowDNS tidak dipasang pada install/update.
Sesudah instalasi selesai, buka menu **10 FEATURES > 8 Install SlowDns**.

## VPS yang sudah terpasang v5

Setelah GitHub diperbarui, perbarui hanya delapan menu terkait SlowDNS:

```bash
f=$(mktemp) && wget -O "$f" https://raw.githubusercontent.com/kizaruvpn/v5/main/SlowDNS/refresh-menu.sh && bash "$f"; rm -f -- "$f"
```

Tidak perlu reinstall, menjalankan update.sh, atau reboot. Buka menu 10 > 8.
Installer meminta persetujuan sebelum menonaktifkan service lama yang dikenali,
membersihkan aturan redirect lama yang cocok persis, dan mengarsipkan konfigurasi
lama di `/root/slowdns-legacy-*` (akses root saja). Tidak menggunakan arsip itu
sebagai konfigurasi baru. Tidak melakukan flush firewall atau restart service lain.
File `rules.v4` tidak diwajibkan. Aturan atau service yang tidak dikenal tidak
akan dihapus secara paksa. Jika pernah membuat backup old v5 di luar lokasi aktif,
backup lama tersebut tetap tersimpan, tidak dipakai oleh paket baru.

Installer asli kemudian meminta:

- Listener IP: pilih alamat yang terpasang di VPS (utamakan IP interface jaringan
  utama, mis. 10.3.0.15 bila memang tersedia), atau auto sesuai README asli.
- UDP port: 53.
- SlowDNS domain: domain yang sudah disiapkan; tidak harus mengikuti domain Xray.
- Upstream: 127.0.0.1:22 apabila SSH listen pada port 22.

Pastikan UDP 53 diizinkan oleh firewall dan panel provider; installer asli
mengurus NOTRACK, bukan aturan allow. Tidak mematikan DNS/service lain jika port
bentrok. Pastikan delegasi DNS benar. Konfigurasi dan log kegagalan dipertahankan.

Cek:

```bash
systemctl status slowdns --no-pager -l
ss -lunp 'sport = :53'
cat /root/slowdns/server.pub
```

Key baru dibuat oleh paket asli pada pemasangan pertama. Profil HTTP Custom
mungkin perlu public key baru. Instal ulang dari folder yang sama mempertahankan
key native yang sudah ada. Installer menolak menimpa folder native yang tidak
cocok dengan file paket yang diketahui.

## Backup dan bot

Backup/restore v5 tidak lagi menyalin atau memulihkan konfigurasi/key SlowDNS.
Simpan `slowdns.env`, `server.key`, dan `server.pub` native secara terpisah di
lokasi aman yang hanya dapat dibaca root. Jangan bagikan private key. Untuk
memulihkan konfigurasi native pada mesin berbeda, periksa listener IP dan
ikuti petunjuk paket asli; jangan menyalin aturan NOTRACK mesin lama.
Menu SSH membaca domain dan public key native; menu lain dipertahankan.
Bot yang sudah dipasang sebelum migrasi mungkin menyimpan HOST/PUB lama di
konfigurasinya. Perbarui nilai HOST/PUB bot tersebut bila menggunakannya setelah
SlowDNS baru terpasang; installer tidak menulis ulang token atau pengaturan bot.

## Batas pengujian

Sintaks, struktur ZIP, dan logika pembersihan diuji dengan simulasi. Instalasi
root pada VPS, koneksi HC, DNS provider, dan reboot belum diuji langsung.
