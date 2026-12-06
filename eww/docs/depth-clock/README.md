# Depth clock — jam wallpaper berlapis

Jam besar `HH:MM` di atas wallpaper, dengan subjek wallpaper yang tampil **di
depan** angka sehingga sebagian digit tertutup. Efek kedalamannya bukan trik
compositor: hanya tiga lapisan biasa.

```text
awww/Noctalia   wallpaper asli                       (lapisan paling bawah)
  ↓
Eww (bg layer)  label jam hidup + PNG foreground     (jendela transparan)
  ↓
jendela biasa   terminal, browser, …                 (menutupi jam saat dipakai)
```

Foreground adalah **PNG transparan statis** hasil potongan wallpaper. Jam hanya
mengganti teks label sekali per menit; PNG tidak pernah dibuat ulang saat waktu
berubah. Tidak ada polling cepat, tidak ada proses ffmpeg, tidak ada
Quickshell.

> Membangun dari nol untuk wallpaper lain? Ikuti
> [`GUIDE.md`](GUIDE.md) — langkah konkret beserta perintah dan angka yang
> dipakai.

Warna jam tidak diatur di dokumen ini. Stylesheet jam memakai variabel tema
yang sudah tersedia di Eww (`$primary-accent` untuk angka, `$layer-lowest`
untuk bayangan), jadi jam otomatis mengikuti tema yang aktif; tidak ada hex
literal di stylesheet jam.

## Berkas

| Berkas | Isi |
|---|---|
| [`window/depth-clock.yuck`](../../window/depth-clock.yuck) | `deflisten` jam, `overlay` jam + gambar, `defwindow` |
| [`style/_depth-clock.scss`](../../style/_depth-clock.scss) | warna, font, ukuran, bayangan |
| [`config/depth-clock.conf`](../../config/depth-clock.conf) | tinggi band + default engine/model mask |
| [`script/depth-ctl`](../../script/depth-ctl) | bangun/pasang cutout dan kendali jendela |
| [`MASK_TUNING.md`](MASK_TUNING.md) | keputusan engine/model, biayanya, dan resep sunting alpha |
| `~/.cache/eww-depth-clock/assets/<slug>/` | `build.png`, `final.png`, `meta.json` per wallpaper |
| `~/.cache/eww-depth-clock/foreground.png` | symlink ke cutout yang aktif, dibaca yuck |

Jam memakai daemon Eww utama yang dikelola `eww-ctl` — tidak ada daemon kedua
dan tidak ada konflik dengan modul island di [`bar/island/`](../../bar/island/).
`depth-ctl` menegakkan itu sebelum membuka jendela, bukan hanya mengandalkan
daemon yang kebetulan sudah hidup.

`depth-clock.yuck` menulis path PNG sebagai `/home/rascal/.cache/...`, sama
seperti `eww.scss` yang menulis path tema absolut; sesuaikan keduanya pada
mesin lain. `depth-ctl` sendiri selalu memakai `$XDG_CACHE_HOME` atau
`~/.cache` sesuai lingkungannya.

## Menjalankan

```sh
~/.dotfile/eww/script/depth-ctl use [gambar]       # tampilkan cutout yang sudah ada
~/.dotfile/eww/script/depth-ctl generate [gambar]  # hanya bikin build.png
~/.dotfile/eww/script/depth-ctl list               # wallpaper tersimpan + cutout aktif
~/.dotfile/eww/script/depth-ctl stop               # tutup jendela, daemon tetap hidup
~/.dotfile/eww/script/depth-ctl toggle
~/.dotfile/eww/script/depth-ctl reload             # buka lagi untuk wallpaper aktif
~/.dotfile/eww/script/depth-ctl status
~/.dotfile/eww/script/depth-ctl refresh            # reposisi jendela yang sudah terbuka
~/.dotfile/eww/script/depth-ctl wallpaper "<path gambar>"
```

`use` membaca wallpaper yang sedang ditampilkan (`awww query`, atau
`noctalia msg wallpaper-get` bila awww tidak memegang wallpaper), mengukur
output yang fokus (`hyprctl -j monitors` atau `niri msg -j focused-output`),
memakai cutout yang sudah ada (`final.png`, atau `build.png` hasil `generate`),
lalu membuka jendela dengan ukuran yang tepat untuk output itu. `use` tidak
pernah membangun: kalau wallpaper belum punya cutout, perintah berhenti dengan
pesan untuk menjalankan `generate`. `start` adalah aliasnya. Sebelum membuka, `use`,
`reload`, `refresh`, dan `wallpaper` memastikan daemon lewat `eww-ctl daemon
start`; daemon yang lahir di luar `eww-ctl` tidak punya `EWW_ISLAND_EVENTS`
maupun pid file, jadi ditolak dan harus diadopsi dengan `eww-ctl daemon
restart`. `stop` hanya menutup jendela; daemon, widget profil, dan bar tetap
hidup.

Jangan memakai `eww open depth-clock` langsung untuk pemakaian normal: geometri
di Yuck adalah fallback (1366×768) dan tidak membawa ukuran band dari
`config/depth-clock.conf` maupun offset bar. `refresh` dipakai setelah
`eww-ctl reload` (reload Eww membuka ulang jendela dari geometri Yuck), dan render
ulang tema memanggilnya otomatis.

## Bagaimana jam dan foreground bekerja bersama

1. `deflisten depth-clock-time` menjalankan satu loop `bash` yang mencetak
   `date +%H:%M` lalu tidur sampai batas menit berikutnya. Jadi satu
   bangun per menit, bukan polling satu detik.
2. `overlay` menggambar label jam lebih dulu, lalu PNG foreground.
3. PNG berada di `halign "center"`, `valign "start"`, ukuran aslinya. Karena
   jendela mulai di `0,0` selebar layar, isi PNG jatuh persis di koordinat
   wallpaper — potongan kanvasnya dibuat simetris terhadap titik tengah layar
   supaya `halign "center"` tidak menggeser apa pun.
4. Waktu berubah → hanya teks label yang berubah. Gambar, wallpaper, dan
   pipeline ImageMagick tidak disentuh.

## Mengatur tampilan

| Parameter | Lokasi | Catatan |
|---|---|---|
| Warna angka | `../style/_depth-clock.scss` (`$primary-accent`) | ikut tema aktif |
| Bayangan | `$depth-clock-shadow` | `rgba($layer-lowest, 0.55)`, offset 10×12 px |
| Font | `$depth-clock-font` / `$depth-clock-weight` | Noto Serif Display regular (serif display, kontras tinggi) |
| Ukuran | `$depth-clock-size: 380px` | 380 px ≈ 960 px lebar untuk `12:00` (70% layar 1366) |
| Posisi vertikal | `$depth-clock-padding-top: 49px` | glyph atas jatuh di ±180 px (23% tinggi 768) |
| Tinggi band | `DEPTH_BAND_HEIGHT` di `config/depth-clock.conf` | harus ≥ padding + line box label (49 + 520 = 569 px) |
| Ukuran jendela | `:height`/`:width` di `depth-clock.yuck` + `--size` dari `depth-ctl` | GTK menaikkan tinggi ke minimum label, jadi nilainya bisa tumbuh |

Kalau `$depth-clock-size` atau `$depth-clock-padding-top` diubah, sesuaikan
`DEPTH_BAND_HEIGHT` dan `:height` (padding + tinggi line box, ditambah sedikit
margin) lalu `depth-ctl reload`. Band harus menutupi seluruh line box label,
kalau tidak PNG berhenti sebelum dasar angka dan digit bawah akan tergambar di
atas subjek. Komposisi awal mengikuti acuan visual: jam selebar ±70% layar
dengan tepi atas di ±23% tinggi layar.

Jendela memakai `:stacking "bg"` (layer background Wayland), `:exclusive false`
(tidak memesan ruang; `hyprctl` tetap melaporkan `reserved [0,34,0,0]` milik
bar Hyprland), dan `:focusable "none"` (tanpa fokus keyboard).

**Offset bar.** Layer surface ditempatkan di dalam *usable area*, jadi selama
bar memesan ruang di atas, jendela dengan `y=0` mendarat di bawah bar dan
seluruh foreground ikut turun sebesar ruang itu. `depth-ctl` membaca field
`reserved` dari `hyprctl -j monitors` (Hyprland, mis. 34 px) atau memakai
`DEPTH_TOP_RESERVED` di `config/depth-clock.conf` (niri + Noctalia bar: 35 px),
lalu membuka jendela dengan `--pos 0x-<reserved>` sehingga band tetap mulai di
`y=0` layar. Kalau tinggi bar berubah, sesuaikan nilainya lalu jalankan
`depth-ctl refresh` supaya offset baru dipakai.

## Foreground: cara membuatnya

Semua langkah berjalan sekali per kombinasi wallpaper + ukuran layar, di
`depth-ctl generate`, memakai ImageMagick (`magick`):

1. Wallpaper di-resize dan di-crop persis seperti `awww` (`--resize crop`,
   gravity center), lalu diambil band atas setinggi `DEPTH_BAND_HEIGHT`.
2. Masker dibuat oleh **engine** yang dipakai untuk build itu (`DEPTH_ENGINE`,
   atau `--engine` saat generate):
   - `key` — selisih warna terhadap warna latar → threshold → silhouette,
     lubang latar di dalam subjek diisi (`floodfill` dari pojok), bintik debu
     dibuang (`area-threshold`). Tanpa model, sekejap, butuh latar rata dan
     `--bg`.
   - `rembg` — model AI membuat masker (default `u2netp`, `--model
     isnet-anime` untuk tepi lebih halus). Model dijalankan dua kali: probe
     kecil mencari kotak subjek, lalu pass sebenarnya pada crop itu (padding
     10%) supaya rambut dapat lebih banyak piksel model. Hasilnya dibersihkan
     dengan `-level`, `-morphology Close` (menutup sliver latar di rambut),
     erode 1 px, dan feather. Latar ramai/gradien tetap terpotong.
3. Masker dipakai sebagai alpha kanal pada potongan wallpaper, lalu di-crop
   simetris terhadap tengah layar.
4. Hasil divalidasi: cakupan masker harus 2–60% (`key`) / 2–90% (`rembg`),
   kanal alpha harus ada, pojok harus transparan; kalau tidak, skrip berhenti
   dengan `[ERR]`.

Semua langkah jalan di atas band saja, jadi wallpaper 8K tidak pernah diproses
penuh. Hasilnya PNG kecil (umumnya 480×580, ±150–390 KB tergantung wallpaper),
bukan wallpaper penuh.

**Sekali proses, lalu dipakai ulang.** Setiap wallpaper punya direktori sendiri,
`~/.cache/eww-depth-clock/assets/<slug>/`, dan `foreground.png` cuma symlink ke
direktori aktif. Jadi ganti wallpaper = flip symlink (≈0,09 s), bukan bangun
ulang. `<slug>` adalah nama berkas + 8 heksadesimal dari path-nya, jadi stabil
walau berkasnya disunting: build basi dideteksi dari `meta.json` (mtime/ukuran,
geometri output, engine, dan parameter), bukan dari nama folder.

### Siapa yang memiliki apa

| Berkas | Ditulis oleh | Boleh ditimpa |
|---|---|---|
| `build.png` | `depth-ctl generate` | ya, kapan saja |
| `final.png` | tangan | tidak, `depth-ctl` hanya membacanya |
| `meta.json` | `depth-ctl generate` | ya |

`depth-ctl` memakai `final.png` bila ada; `build.png` hanya fallback. Artinya
hasil rapikan tangan tidak pernah hilang karena wallpaper, engine, atau
toleransi berubah — `generate` hanya mengganti `build.png`.

Detail model, angka ukur RAM/waktu, dan cara mengejar presisi ada di
[`MASK_TUNING.md`](MASK_TUNING.md).

### Wallpaper baru

Tidak ada yang perlu didaftarkan. Jalankan generate untuk gambarnya:

```sh
~/.dotfile/eww/script/depth-ctl generate ~/Pictures/Wallpaper/"Flower Girl.jpg"
~/.dotfile/eww/script/depth-ctl use      # opsional: langsung tampilkan
```

Engine dan parameter diambil dari `config/depth-clock.conf`; flag per build
menimpanya dan ikut tersimpan di `meta.json`:

| Flag | Arti |
|---|---|
| `--engine rembg|key` | engine mask untuk build ini |
| `--model u2netp|isnet-anime` | model rembg (default `u2netp`) |
| `--bg <#hex>` | warna latar, wajib untuk `--engine key` |
| `--fuzz <0-100>` | toleransi keying |
| `--area <px>` | buang bintik lebih kecil dari ini (piksel wallpaper asli) |
| `--force` | bangun ulang `build.png` walau tanda tangannya cocok |

Contoh latar rata (Nyx, tanpa model):

```sh
~/.dotfile/eww/script/depth-ctl generate ~/Pictures/Wallpaper/"Nyx Bright.png" \
  --engine key --bg '#F0EBD9' --fuzz 5 --area 1000
```

Wallpaper dengan latar ramai **tidak** akan ter-key dengan baik — pakai
`rembg`. Kalau masker gagal, skrip menolak hasilnya (cakupan di luar rentang),
dan jam tetap tersembunyi untuk wallpaper itu sampai build-nya dibetulkan.

### Koreksi manual

Rapikan `build.png` di editor gambar (GIMP, Krita, `magick`), lalu simpan
sebagai `final.png` di direktori yang sama. `depth-ctl use` langsung memakainya;
`generate` berikutnya tidak pernah menyentuhnya. Resep berbasis `magick` untuk
sisa latar yang membandel ada di [`MASK_TUNING.md`](MASK_TUNING.md), bagian
*Hand-editing `final.png`*.

Sebelum menyunting tangan, coba dulu naikkan `DEPTH_REFINE_LO` /
`DEPTH_REFINE_CLOSE`; keduanya menutup sisa latar tanpa menyentuh berkas.

Membangun ulang satu wallpaper (misalnya setelah mengubah `DEPTH_REFINE_LO`):

```sh
~/.dotfile/eww/script/depth-ctl generate "<wallpaper>" --force
```

`--force` hanya mengganti `build.png` wallpaper itu; `final.png` dan entri
wallpaper lain tidak pernah ikut dihapus.

## Ganti wallpaper

`atlanta/verbs/wallpaper.sh` memanggil `depth-ctl wallpaper "$path"` setelah
`awww img` selesai (lewat `sync_depth`, untuk `set`, `next`, `prev`, `random`,
dan `pick`). Binding `Mod+W` memakai `constellia wallpaper pick`, yang di
atlanta berakhir di jalur ini; `hypr/sources/scripts/nextwall.sh` adalah skrip
lama dan tidak lagi dipanggil binding. Perilakunya:

- wallpaper sudah punya cutout (`final.png` atau `build.png`) → cutout itu
  dipasang, jam dibuka;
- wallpaper tanpa cutout → jam ditutup, jadi PNG lama tidak pernah tertinggal
  di atas wallpaper lain (jalankan `generate` dulu untuk wallpaper baru);
- transisi `awww` tidak diubah; panggilan berjalan setelahnya dan tidak pernah
  menggagalkan skrip (`|| true`).

Kalau wallpaper diganti dengan cara lain, panggil `depth-ctl wallpaper "<path>"`
atau `depth-ctl stop` sendiri.

## Warna dan tema

Warna serta font jam berasal dari tema Eww yang aktif; tidak ada palet atau
stylesheet kedua untuk jam. Konsekuensinya:

- Tema baru terbaca setelah `eww-ctl reload`, karena CSS hanya dimuat ulang saat
  reload. `depth-ctl refresh` kemudian memulihkan ukuran dan offset jendela.
- Pada palet berbasis wallpaper (Noctalia), ganti wallpaper ikut merender ulang
  tema dan menjalankan `depth-ctl refresh`; clock yang sedang terbuka mengikuti
  wallpaper baru, yang sudah tertutup tetap tertutup (lihat batasan di bawah).

Cara tema dihasilkan (template, palet, hook render) berada di luar cakupan
dokumentasi Eww ini.

## Catatan penting

- **Stylesheet SCSS harus ASCII.** Satu karakter non-ASCII (mis. em dash) di
  file `.scss` membuat libsass menambahkan `@charset "UTF-8";` di awal CSS, dan
  GTK menolaknya (`error: unknown @ rule`) sehingga seluruh stylesheet gagal
  dimuat. Pakai `-` di komentar SCSS.
- `:focusable "none"` hanya mematikan fokus keyboard. Rekaman protokol Wayland
  menunjukkan Eww tetap mengirim `wl_surface.set_input_region(nil)`, artinya
  seluruh persegi jendela menerima pointer. Klik di area desktop kosong pada
  band 1366×580 akan diserap lapisan ini. Jendela aplikasi tetap di atasnya
  karena layer background berada di bawah jendela biasa. Kalau perlu
  click-through total, Hyprland menyediakan `layerrule = ignorezero` (khusus
  Hyprland, jadi tidak dipakai di sini).
- Skala output 1× adalah target yang diverifikasi. Pada skala 2× PNG akan
  diperbesar GTK dan ketajaman/presisinya menurun.
- Satu output (yang fokus). Multi-monitor butuh `depth-ctl start` per output
  dengan `--screen`, belum diotomatiskan.
- `refresh` hanya mengurus jendela yang sudah terbuka. Kalau jam sudah tertutup
  (mis. karena wallpaper tanpa cutout), `refresh` tidak membukanya lagi; panggil
  `depth-ctl wallpaper "<path>"` atau `depth-ctl use` sekali. Belum diperbaiki.
- GTK menaikkan tinggi jendela ke minimum label, jadi tinggi nyata bisa lebih
  besar dari nilai `--size`; `depth-clock.yuck` dan `DEPTH_BAND_HEIGHT` sudah
  disetel ke padding + tinggi line box (49 + 520 px) plus margin.

## Pemeriksaan

```sh
~/.dotfile/eww/script/depth-ctl status
timeout 5 eww --force-wayland -c ~/.dotfile/eww active-windows
timeout 5 eww --force-wayland -c ~/.dotfile/eww get depth-clock-time

# Hyprland
hyprctl -j layers | jq '.[] | .levels[][] | select(.namespace=="gtk-layer-shell")'
hyprctl -j monitors | jq '.[] | {name, reserved}'     # harus tetap [0,34,0,0]

# niri (tidak melaporkan geometri surface; posisi dicek lewat screenshot)
niri msg -j layers | jq '.[] | select(.namespace=="gtk-layer-shell")'
niri msg -j focused-output | jq '{name, logical}'
```
