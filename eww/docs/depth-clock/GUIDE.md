# Cara membuat wallpaper depth clock (Eww + awww + ImageMagick)

Panduan konkret dari nol sampai jam berjalan. Semua langkah sudah dieksekusi di
mesin ini (Hyprland 0.56.2 dengan bar 34 px, niri + Noctalia dengan bar 35 px,
Eww 0.6.0, awww 0.12.1, ImageMagick 7, 1366×768 skala 1).

Referensi pemakaian sehari-hari ada di [`README.md`](README.md).

---

## 0. Prasyarat

```sh
eww --version          # 0.6.0, dukungan Wayland
awww query             # wallpaper aktif terbaca (niri: noctalia msg wallpaper-get)
magick -version        # ImageMagick 7 (`magick`, bukan `convert`)
jq --version           # meta.json dan geometri compositor
sha1sum --version      # slug direktori cache (coreutils)
rembg --version        # engine default; lewati kalau hanya memakai --engine key
systemd-run --user --scope -q -p MemoryMax=3400M -- true   # opsional: batas memori
fc-match 'Noto Serif Display'
```

Yang dipakai: Eww (jam + jendela transparan), awww/Noctalia (wallpaper),
ImageMagick (foreground), `rembg` (engine default, model AI), `jq` + `sha1sum`
(cache dan geometri), dan `systemd-run` untuk batas memori bila tersedia. Satu
font display. Tidak ada Quickshell, daemon baru, atau ffmpeg.

Konsepnya tiga lapisan:

```text
awww/Noctalia   wallpaper asli
Eww bg layer    label jam live + PNG foreground transparan (statis)
jendela biasa   terminal/browser di atas jam
```

---

## 1. Pilih engine dan parameter

Dua engine, dipilih saat build; tidak ada daftar wallpaper di config.

| Engine | Cocok untuk | Biaya |
|---|---|---|
| `rembg` (default) | latar ramai/gradien, rambut detail | belasan detik (`u2netp`) s/d menit (`isnet-anime`), sekali per wallpaper |
| `key` | latar rata (kertas, studio, ilustrasi) | sekejap, tanpa model |

### Engine `key`

```sh
WP="$HOME/Pictures/Wallpaper/Nyx Bright.png"
magick "$WP" -format '%wx%h\n' info:                 # 1920x1080
magick "$WP" -format %c histogram:info:- | sort -rn | head -3
```

Histogram Nyx: `(240,235,217)` mendominasi → itu warna latar `#F0EBD9`. Angka
itu masuk ke build, bukan ke config:

```sh
~/.dotfile/eww/script/depth-ctl generate "$WP" --engine key --bg '#F0EBD9' --fuzz 5 --area 1000
```

| Flag | Arti | Cara menebak |
|---|---|---|
| `--bg` | warna dominan di belakang subjek | histogram di atas |
| `--fuzz` | 0–100, jarak warna yang masih dianggap latar | mulai 5; naik kalau sisa latar ikut, turun kalau rambut/objek terang terpotong |
| `--area` | komponen < N piksel wallpaper asli dibuang | mulai 1000; `0` mematikan |

### Engine `rembg`

Tidak perlu warna latar; cukup modelnya. `u2netp` (default) cepat, `isnet-anime`
lebih halus di rambut tapi butuh menit:

```sh
~/.dotfile/eww/script/depth-ctl generate ~/Pictures/Wallpaper/"Katana Girl.jpg" --model isnet-anime
```

Latar tidak rata dan `key` tidak bisa? Pakai `rembg`. Tanpa cutout, jam tidak
muncul untuk wallpaper itu (lebih baik daripada foreground salah posisi).

Pilihan model, angka RAM/waktu, dan batas mesin ini (jangan pakai `bria-rmbg`)
ada di [`MASK_TUNING.md`](MASK_TUNING.md).

---

## 2. Bangun foreground (sekali per wallpaper + resolusi)

```sh
~/.dotfile/eww/script/depth-ctl generate ~/Pictures/Wallpaper/"Nyx Bright.png"
# foreground: build.png (484x580, 388K)
# build: Nyx_Bright-72ba241e/build.png
```

Hasil engine ditulis ke `~/.cache/eww-depth-clock/assets/<slug>/build.png`
beserta `meta.json`. Folder itu dipakai ulang saat wallpaper kembali aktif, dan
`build.png` hanya dibangun ulang kalau tanda tangannya (wallpaper, geometri,
engine, parameter) berubah.

Untuk engine `rembg`, jalur maskernya berbeda (model lalu pembersihan alpha):

```sh
magick "$WP" -resize "1366x768^" -gravity center -extent 1366x768 +repage \
  -crop 1366x580+0+0 +repage -colorspace sRGB \
  -define png:color-type=2 band-rgb.png      # wajib 3 kanal: -a bisu di grayscale
systemd-run --user --scope -q -p MemoryMax=3400M -- \
  rembg i -m isnet-anime -a -af 250 -ab 5 -ae 6 -om band-rgb.png mask.png
magick mask.png -level '40%,75%' -morphology Close Disk:2 \
  -morphology Erode Disk:1 -blur 0x0.8 mask-refined.png
```

Sisanya (crop simetris + `CopyOpacity`) sama untuk kedua engine. Pipeline engine
`key` bisa dicoba manual untuk debugging:

```sh
cd /tmp && W=1366 H=768 BAND=580
magick "$WP" -resize "${W}x${H}^" -gravity center -extent "${W}x${H}" +repage wp.png
magick wp.png -crop "${W}x${BAND}+0+0" +repage band.png

# 1) silhouette dari selisih warna latar
magick band.png \( +clone -fill '#F0EBD9' -colorize 100 \) \
  -compose difference -composite -colorspace gray -threshold 5% raw.png
# 2) isi lubang latar yang tertutup subjek (floodfill dari pojok)
magick raw.png -negate bg.png
magick bg.png -fill black -draw 'color 0,0 floodfill' pockets.png
magick raw.png pockets.png -compose lighten -composite solid.png
# 3) buang debu kertas
magick solid.png -define connected-components:area-threshold=500 \
  -define connected-components:mean-color=true -connected-components 8 large.png
# 4) erode 1px (hilangkan rim latar) lalu feather
magick large.png -morphology Erode Disk:1 -blur 0x0.8 mask.png
# 5) jadikan alpha pada potongan wallpaper, crop simetris ke tengah layar
magick band.png mask.png -alpha off -compose CopyOpacity -composite fg.png
```

Cek hasilnya di atas warna kontras (bukan di atas wallpaper):

```sh
magick -size 484x580 xc:'#c02020' fg.png -compose over -composite /tmp/cek.png
```

Harus terlihat subjek dengan tepi bersih, tanpa kotak atau rim krem. Kalau ada
sisa latar besar, naikkan toleransi; kalau rambut hilang, turunkan.

`depth-ctl` menolak hasil yang gagal: cakupan masker harus 2–60% (`key`) atau
2–90% (`rembg`), corner transparan, dan kanal alpha harus ada. Kalau keluar
`[ERR]`, perbaiki warna latar/toleransi atau ganti engine, jangan lanjutkan.

---

## 3. Pasang widget Eww

Tambah include di `eww/eww.yuck` dan import SCSS di `eww/eww.scss`:

```lisp
(include "window/depth-clock.yuck")
```

```scss
@import "style/depth-clock";
```

Isi `eww/window/depth-clock.yuck` (ringkas):

```lisp
(deflisten depth-clock-time
  :initial "00:00"
  `bash -c 'while :; do date +%H:%M; sleep $((60 - 10#$(date +%S))); done'`)

(defwidget depth-clock-layer []
  (overlay
    (label :class "depth-clock" :text depth-clock-time
      :halign "center" :valign "start")
    (image :class "depth-clock-fg"
      :path "/home/rascal/.cache/eww-depth-clock/foreground.png"
      :halign "center" :valign "start" :preserve-aspect-ratio false)))

(defwindow depth-clock
  :monitor 0 :stacking "bg" :focusable "none" :exclusive false
  :geometry (geometry :x "0" :y "0" :width "100%" :height "580px" :anchor "top left")
  (depth-clock-layer))
```

Kunci-kunci yang penting:

- `:stacking "bg"` → layer background Wayland (di bawah jendela biasa).
- `:exclusive false` → tidak memesan ruang desktop.
- `:focusable "none"` → tanpa fokus keyboard.
- `overlay` menggambar label dulu, gambar **sesudahnya**.
- `halign "center"` + PNG simetris ke tengah layar = isi PNG jatuh tepat di
  koordinat wallpaper.
- Jam dicetak sekali per batas menit, bukan polling per detik.

---

## 4. Setel tampilan di SCSS

`eww/style/_depth-clock.scss` — warna memakai variabel tema (bukan hex), geometri
diatur di sini:

```scss
$depth-clock-font: "Noto Serif Display";
$depth-clock-weight: 400;
$depth-clock-size: 380px;
$depth-clock-padding-top: 49px;
$depth-clock-shadow: 10px 12px 10px rgba($layer-lowest, 0.55);

.depth-clock {
  color: $primary-accent;
  font-family: $depth-clock-font;
  font-weight: $depth-clock-weight;
  font-size: $depth-clock-size;
  padding-top: $depth-clock-padding-top;
  text-shadow: $depth-clock-shadow;
}
```

Angka awal yang dipakai (cocok dengan acuan ±70% lebar layar, tepi atas ±23%
tinggi layar):

| Parameter | Nilai | Efek |
|---|---|---|
| `font-size` | 380 px | `12:00` ≈ 960 px (70% dari 1366) |
| `padding-top` | 49 px | glyph atas di ±180 px |
| `letter-spacing` | 0 | serif tidak perlu dirapatkan |
| bayangan | 10×12 px, blur 10, `$layer-lowest` 55% | kedalaman |

**Wajib ASCII.** Satu em dash di `.scss` membuat libsass menulis
`@charset "UTF-8";` dan GTK menolaknya (`error: unknown @ rule`) → seluruh
stylesheet gagal dimuat.

Sesuaikan tinggi band supaya foreground menutupi seluruh line box label:

```sh
# padding + line box (380px font ≈ 520px) + margin
DEPTH_BAND_HEIGHT=580      # eww/config/depth-clock.conf
:height "580px"            # eww/window/depth-clock.yuck
```

Lalu bangun ulang aset dan muat ulang:

```sh
~/.dotfile/eww/script/depth-ctl reload
```

---

## 5. Buka jendela dan cek posisinya

`depth-ctl` yang membuka jendela (bukan `eww open` polos), karena ia mengukur
output, mengompensasi ruang yang dipesan bar, dan memastikan daemon sudah
dikelola `eww-ctl` lewat `eww-ctl daemon start`:

```sh
~/.dotfile/eww/script/depth-ctl start
# depth clock: open on LVDS-1 (1366x580, top offset 35px)
```

Kenapa ada "top offset": layer surface ditempatkan di dalam *usable area*.
Selama bar memesan ruang di atas, jendela `y=0` mendarat di bawah bar dan seluruh
foreground bergeser sebesar ruang itu. `depth-ctl` membaca `reserved` dari
`hyprctl -j monitors` (Hyprland, mis. 34 px) atau memakai `DEPTH_TOP_RESERVED`
(niri + Noctalia bar: 35 px), lalu membuka dengan `--pos 0x-<reserved>` sehingga
band mulai di `y=0`.

Verifikasi:

```sh
hyprctl -j layers | jq -c '[.[] | .levels[][] | select(.namespace=="gtk-layer-shell") | {x,y,w,h}]'
# [{"x":0,"y":0,"w":1366,"h":580}]      <- y harus 0
hyprctl -j monitors | jq -c '[.[] | {name,reserved}]'
# [{"name":"LVDS-1","reserved":[0,34,0,0]}]   <- Hyprland, tidak bertambah
niri msg layers | grep -A3 gtk-layer-shell          # niri: surface ada di output ini
eww --force-wayland -c ~/.dotfile/eww get depth-clock-time   # harus sama dengan `date +%H:%M`
```

Ambil screenshot di workspace kosong:

```sh
grim -o LVDS-1 /tmp/depth.png
```

Yang harus terlihat: angka besar, subjek menutupi sebagian digit, latar
sepenuhnya transparan (wallpaper terlihat di sela), bar tetap di atas, tanpa
kotak gelap.

---

## 6. Verifikasi piksel (bukan cuma "kelihatan benar")

```sh
W=1366; H=768; X=441          # X = (1366 - lebar PNG) / 2
magick /tmp/depth.png -crop 484x580+$X+0 +repage live_fg.png
magick /tmp/depth.png -format "%[pixel:p{300,400}]\n" info:   # warna angka = token tema
```

Dipilih beberapa uji yang benar-benar membuktikan efeknya:

| Uji | Cara | Hasil yang diharapkan |
|---|---|---|
| warna dari tema | histogram area jam | persis `$primary-accent` (mis. `#8BA4B0`), bukan putih |
| latar transparan | bandingkan area jendela tanpa glyph dengan wallpaper | RMSE < 0,1% (hanya noise resampling) |
| subjek menutupi jam | `compare` live vs wallpaper di dalam area opaque PNG | `mean` ≈ 0 dan hampir nol piksel berwarna aksen |
| keselarasan | komposit PNG di offset `X` di atas wallpaper | `AE=0`, `RMSE=0` |
| jam hidup | `get depth-clock-time` vs `date +%H:%M` | sama; berubah pada menit berikutnya |
| aset statis | `stat` PNG sebelum/sesudah pergantian menit | mtime + ukuran tidak berubah |

---

## 7. Sambungkan ke ganti wallpaper dan render tema

Wallpaper sekarang lewat `atlanta/verbs/wallpaper.sh`: `apply_wallpaper()`
memanggil `sync_depth "$path"` setelah `awww img`, dan helper itu me-resolve
`depth-ctl` lalu menjalankan `depth-ctl wallpaper "$path"`.

```sh
# di dalam apply_wallpaper(), setelah awww img ...
"$HOME/.dotfile/eww/script/depth-ctl" wallpaper "$CHOSEN" >/dev/null 2>&1 || true
```

Binding `Mod+W` memakai `constellia wallpaper pick`, yang di atlanta berakhir di
jalur ini. `hypr/sources/scripts/nextwall.sh` adalah skrip lama dan tidak lagi
dipanggil binding.

Perilakunya: wallpaper punya cutout (`final.png`/`build.png`) → jam tampil;
tidak punya → jam ditutup, jadi foreground lama tidak pernah tertinggal di atas
wallpaper lain. Untuk wallpaper baru, jalankan `depth-ctl generate` sekali dulu.

Tema: setelah tema dirender, `eww-ctl reload` lalu `depth-ctl refresh`. Keduanya
biasanya sudah dirangkai oleh skrip render tema; jalankan manual kalau tema
diganti dengan cara lain.

`eww-ctl reload` wajib karena CSS hanya dibaca ulang saat reload (stylesheet tema
berada di luar config Eww). `depth-ctl refresh` memulihkan ukuran dan offset
jendela yang hilang setelah reload. Detail pipeline tema tidak dibahas di
dokumen ini.

Batasan yang diketahui: `refresh` tidak melakukan apa-apa kalau jam sedang
tertutup. Setelah pindah ke wallpaper tanpa cutout (jam ditutup), kembali ke
wallpaper ber-cutout lewat jalur render tema tidak membuka jam lagi; panggil
`depth-ctl wallpaper "<path>"` atau `depth-ctl use` sekali. Belum diperbaiki.

---

## 8. Perintah harian

```sh
~/.dotfile/eww/script/depth-ctl use|start                   # tampilkan cutout yang sudah ada
~/.dotfile/eww/script/depth-ctl stop|toggle|status
~/.dotfile/eww/script/depth-ctl generate "<gambar>"         # bikin/ganti build.png
~/.dotfile/eww/script/depth-ctl generate "<gambar>" --force  # paksa bangun ulang
~/.dotfile/eww/script/depth-ctl list                        # semua wallpaper tersimpan
~/.dotfile/eww/script/depth-ctl refresh                     # reposisi setelah `eww-ctl reload`
~/.dotfile/eww/script/depth-ctl wallpaper "<gambar>"
```

Cutout disimpan per wallpaper di `~/.cache/eww-depth-clock/assets/<slug>/`,
dan `foreground.png` adalah symlink ke `final.png` (hasil rapikan tangan) atau
`build.png`. Ganti wallpaper hanya memindah symlink; tidak ada render ulang.

```sh
$ ~/.dotfile/eww/script/depth-ctl list
SLUG                           WALLPAPER                    ENGINE   ASSET  EDITED       SIZE
Katana_Girl-8b9e2a13           Katana Girl.jpg              rembg    final  2026-12-01   148K *
Nyx_Bright-72ba241e            Nyx Bright.png               key      final  2026-12-02   340K
```

`*` menandai cutout yang sedang aktif. Merapikan hasil engine: sunting
`build.png`, simpan sebagai `final.png` di folder yang sama, lalu `use`; build
berikutnya tidak pernah menyentuh `final.png`.

---

## 9. Kalau ada yang salah

| Gejala | Penyebab | Perbaikan |
|---|---|---|
| Jam tidak muncul | wallpaper belum punya cutout | `depth-ctl generate "<gambar>"`, lalu `use`; cek `depth-ctl list` |
| Jam bergeser turun sebesar reserved bar dari subjek | offset bar tidak dipakai | pastikan dibuka lewat `depth-ctl start`, bukan `eww open`; `eww-ctl open depth-clock` aman karena mendelegasikan |
| Angka putih dan latar hitam | stylesheet ditolak GTK | cari non-ASCII di `.scss`; cek log `~/.cache/eww/eww_<hash>.log` |
| Angka tetap jam lama | listener tidak mencetak baris baru | uji perintahnya: `bash -c 'while :; do date +%H:%M; sleep 5; done'` |
| Foreground memotong rambut | toleransi terlalu tinggi | turunkan angka toleransi, `depth-ctl generate` lagi |
| Ada rim/kotak krem di tepi subjek | tidak ada erode / masker mentah dipakai | pastikan langkah `-morphology Erode Disk:1 -blur 0x0.8` dipakai |
| `[ERR] mask coverage ...` | warna latar salah atau latar tidak rata | ambil warna dari histogram; kalau latar bergradasi, build ulang dengan `--engine rembg` |
| Sisa latar/kabut di rambut | model 320 px atau pembersihan kurang | build ulang dengan `--model isnet-anime`, lalu naikkan `DEPTH_REFINE_CLOSE` / `DEPTH_REFINE_LO`; lihat [`MASK_TUNING.md`](MASK_TUNING.md) |
| `rembg` mati tanpa pesan | scope memori membunuhnya | naikkan `DEPTH_REMBG_MEM_MB` (jangan pakai `bria-rmbg`/`birefnet-*` di mesin ini) |
| Bar hilang setelah utak-atik | modul island tidak berjalan | `~/.dotfile/eww/eww-ctl bar island start` |

---

## 10. Kenapa ringan

- ImageMagick jalan sekali per wallpaper+resolusi; hasilnya disimpan di
  `~/.cache/eww-depth-clock/assets/<slug>/`, sementara
  `~/.cache/eww-depth-clock/foreground.png` cuma symlink ke cutout aktif
  (±150–390 KB, tergantung wallpaper).
- Saat menit berganti hanya teks label yang berubah; wallpaper, PNG, dan awww
  tidak disentuh.
- Satu daemon Eww (yang sudah ada), satu listener `bash` + `sleep` per menit,
  tanpa polling detik.
- Terukur di mesin ini: RSS daemon +3 MiB saat jendela terbuka, CPU ≈0,07%
  selama 30 detik.
