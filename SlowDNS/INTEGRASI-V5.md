# Penggantian SlowDNS v5 (AMD64)

Binary dan installer di folder ini merupakan salinan persis paket `slowdns-linux-amd64.tar.gz` yang diberikan. Tidak dijalankan selama penyusunan arsip. Integrasi menggunakan UDP publik 53 -> UDP internal 5300 via NAT v5, menuju 127.0.0.1:22. Ini berbeda dari mode UDP 53 langsung/NOTRACK di README paket; NOTRACK tidak dipasang pada port 5300.

## VPS v5 yang sudah terpasang

Cadangkan/snapshot VPS terlebih dahulu. Ekstrak ZIP revisi, masuk ke `v5-main`, jalankan sebagai root:

```sh
bash Cfg/slowdns.sh
```

Jangan jalankan `v5.sh` atau `update.sh` hanya untuk penggantian ini: keduanya menjalankan pekerjaan lain bawaan v5. Modul mengambil file lokal dari `SlowDNS/` dan memeriksa SHA-256. Domain diambil dari `/etc/xray/domain` dengan format `ns-<domain>` sesuai menu SSH. Domain NS lama yang berbeda, key tidak lengkap, unit khusus/drop-in atau layanan lama tambahan aktif akan menghentikan pemasangan agar dapat diperiksa manual. Pasangan key yang sudah ada disalin tanpa regenerasi otomatis; kompatibilitas protokol/key belum diuji. Backup konfigurasi lama disimpan dalam `/etc/slowdns-v5-backup.*`; skrip berusaha rollback apabila pemasangan gagal. Jangan hapus backup sebelum uji koneksi berhasil.

Modul tidak melakukan perubahan pada akun SSH, Xray, bot, Noobz, UDP Mini, OpenVPN, maupun menu.zip. Hanya aturan INPUT UDP 5300 dan NAT redirect 53 -> 5300 yang dapat ditambah. Blok rc.local standar lama yang cocok persis diperbaiki agar aturan diterapkan setelah netfilter-persistent. Jika rc.local khusus atau tidak ada, verifikasi persistensi aturan sesuai konfigurasi VPS sendiri. Tidak ada perubahan DNS provider/Cloudflare.

## Instalasi baru / repository

Pada VPS baru, `v5.sh` mengambil modul lokal jika tersedia. Jika menjalankan skrip dari GitHub, unggah file revisi ke repository yang memang digunakan skrip (`kizaruvpn/v5/main` pada sumber asli), termasuk folder SlowDNS dan `Fls/nameserver`. Menu Install SlowDns bawaan masih menunjuk ke URL repository asli; ZIP lokal tidak mengubah URL menu tersebut. Jika Anda tidak menguasai repository itu, gunakan perintah lokal di atas dan jangan gunakan menu Install SlowDns lama. Dependensi lain v5 tetap menggunakan URL aslinya.

## Pemeriksaan setelah instalasi

```sh
systemctl status slowdns --no-pager
journalctl -u slowdns -n 50 --no-pager
ss -lunp | grep ':5300'
iptables -t nat -C PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 5300
iptables -C INPUT -p udp --dport 5300 -j ACCEPT
cat /etc/xray/dns /etc/slowdns/server.pub
```

Periksa delegasi DNS dan izin UDP 53 di panel VPS. Uji HTTP Custom dengan versi yang kompatibel menurut README paket, lalu uji setelah reboot. Jangan bagikan `server.key`. Pemasangan systemd, kompatibilitas key/protokol, koneksi HC, dan reboot belum diuji pada VPS nyata.
