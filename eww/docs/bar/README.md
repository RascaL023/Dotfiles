# Island Eww — pulau minimalis

> Dokumen ini menjelaskan modul island di `eww/bar/island/` dan konfigurasinya
> (`island.yuck`, `window.yuck`, `widgets/`, `styles/`, `scripts/`). Berkas
> runtime ada di folder tersebut, bukan di `eww/docs/`.

Island mandiri untuk **Eww 0.6.0 + Wayland**, dengan adapter **Hyprland dan Niri**,
target awal 1366×768. Satu jendela transparan menampung kelompok kiri, jam,
dan tiga pulau kanan, masing-masing setinggi 30 px. Padding atas 4 px dan bawah
0 px membuat area eksklusif **34 px**. Margin horizontal 4 px, radius 10 px,
border 1 px; teks mengikuti font UI feel pada 11 px dan ikon 13 px. Launcher memakai ikon
NixOS. Jam `HH:MM` tetap di tengah layar; klik membuka kalender. Bagian kiri
memiliki indikator musik yang membuka panel kontrol tersendiri. Workspace berupa
pil tanpa angka: 6 px ketika tidak aktif, memanjang menjadi 20 px ketika aktif,
dengan transisi 160 ms. Tooltip tetap menampilkan identitas workspace.
Padding bawah bar sudah nol; jarak tambahan dari pengaturan gap compositor
tetap mengikuti konfigurasi Niri/Hyprland Anda.

## Menjalankan

```sh
~/.dotfile/eww/eww-ctl bar island doctor
~/.dotfile/eww/eww-ctl bar island start
~/.dotfile/eww/eww-ctl bar island start --monitor LVDS-1
~/.dotfile/eww/eww-ctl bar island toggle
~/.dotfile/eww/eww-ctl bar island reload
~/.dotfile/eww/eww-ctl bar island status
~/.dotfile/eww/eww-ctl bar island stop
~/.dotfile/eww/eww-ctl daemon restart
```

`--monitor` menerima nama konektor atau indeks Eww dan berlaku untuk
`start`/`toggle`. Dukungan awal satu monitor pilihan. `reload` menutup lalu
membuka kembali jendela island dan collector-nya, mempertahankan monitor
terakhir; daemon tetap hidup.
Setelah mengganti monitor default di pengaturan, gunakan
`stop` lalu `start`. Reload ketika island berhenti tidak membuka island.

`eww-ctl` adalah satu-satunya jalur start daemon. Daemon dijalankan dengan
`eww --config <path absolut eww/> --force-wayland --no-daemonize`, membawa
`EWW_ISLAND_EVENTS`, dan identitas PID-nya disimpan supaya `stop` tidak pernah
menyentuh proses lain. Ini mencegah Eww 0.6.0 membuat daemon kedua ketika
respons IPC melebihi timeout internal 100 ms. Setelah `open`, launcher
memeriksa jendela yang benar-benar terbuka, termasuk bila klien lebih dulu
timeout. Daemon yang lahir di luar `eww-ctl` tidak membawa variabel itu;
`eww-ctl daemon restart` mengambil alih.

`island stop` hanya menutup `islands`, `calendar-popup`, dan `music-popup` lalu
menghentikan collector; jendela root `profile`, `distro`, dan `depth-clock`
tetap hidup. Hanya `eww-ctl daemon stop` yang mematikan daemon. Autostart
Autostart Hyprland/Niri (lewat `constellia` → `atlanta start`) dan on-click
Waybar sudah memanggil `eww-ctl` (`daemon start|restart`, `toggle <window>`,
`bar island toggle`), sehingga daemon selalu membawa `EWW_ISLAND_EVENTS`. `eww-ctl close` tidak menghidupkan
daemon, jadi `power-ctl` memakainya saat logout. Pemanggilan `eww` mentah yang
tersisa disengaja: `power-menu` memakai `eww close profile` agar hover tidak
menjalankan Python, `depth-ctl` membuka/menutup dengan `--size`/`--pos` hasil
pengukuran (setelah memastikan daemon lewat `eww-ctl daemon start`), dan widget
memakai `eww update` agar tidak menjalankan Python tiap hover.
Bila bar lain aktif, compositor dapat menjumlahkan area eksklusif keduanya.
Tidak ada perubahan konfigurasi widget lama, Waybar, folder referensi, atau
konfigurasi Matugen.

## Pengaturan dan dependensi

Edit **`settings.json`**, lalu jalankan `eww-ctl bar island reload`:

- `monitor`: konektor awal (`LVDS-1`) atau indeks.
- `compositor`: `auto` (default), `hyprland`, atau `niri`. Deteksi otomatis
  mendahulukan `XDG_CURRENT_DESKTOP`, lalu lingkungan socket sesi.
- `modules`: tampilkan/sembunyikan modul; collector tidak membuka listener untuk
  modul data yang dinonaktifkan.
- `workspaces`: workspace dasar Hyprland, awalnya 1–5. Workspace positif lain
  yang terisi atau aktif ditambahkan otomatis; special workspace tidak ditampilkan.
  Niri mengikuti workspace dinamis yang tersedia pada output bar, termasuk
  workspace kosong terakhir. Klik memakai ID stabil, bukan indeks yang bisa
  berubah. Bar tidak membuat workspace/config Niri tambahan.
- `intervals`: baterai 30 detik, penggabungan peristiwa 150 ms, batas reconnect
  30 detik, timeout per perintah 3 detik. Jam mengikuti batas menit berikutnya.
- `music`: aktifkan MPD/MPRIS, urutan preferensi, nama bridge MPD, batas judul
  1–24 karakter. MPD memakai `MPD_HOST`/`MPD_PORT` dari lingkungan `mpc`.
- `brightness.device`: `auto` memilih backlight sysfs (raw, platform, firmware),
  atau isi nama perangkat persis seperti `intel_backlight`. Mengontrol panel
  melalui `/sys/class/backlight`; monitor eksternal yang memerlukan DDC tidak
  termasuk adapter ini. Modul tersembunyi jika tidak ada backlight.
- `commands`: **array argv**, misalnya `["kitty", "nmtui"]`. `~` diekspansi.
  Pipe, `&&`, `$HOME`, dan substitusi shell tidak dievaluasi. Gunakan path
  executable/script jika memerlukan logika tambahan.

Sesi Hyprland yang diuji memakai 0.56.2 dengan konfigurasi Lua. Aksi workspace
memakai `hl.dsp.focus({ workspace = N })`, dengan fallback dispatcher lama
untuk konfigurasi Hyprlang. `commands.logout: null` memilih logout otomatis:
`hl.dsp.exit()` pada Hyprland, `niri msg action quit --skip-confirmation` pada
Niri. Konfirmasi tetap dilakukan terlebih dahulu oleh menu Rofi. Untuk
Hyprland dengan konfigurasi lama, override dengan `["hyprctl", "dispatch", "exit"]`.

Wajib: Eww dengan dukungan Wayland, Python **3.10+** (standard library saja),
Hyprland atau Niri. Font: font UI dan ikon dari feel aktif (profil saat ini
MapleMono NF dan JetBrainsMono Nerd Font); ukuran teks/ikon tetap 11/13 px.
Dependensi modul:

| Modul | Perintah / sumber |
|---|---|
| Workspace | `hyprctl` + socket Hyprland, atau `niri` + socket JSON `$NIRI_SOCKET` |
| Volume | `wpctl`, `pw-dump` (PipeWire/WirePlumber) |
| Brightness | `brightnessctl`, `udevadm`, `/sys/class/backlight/*` |
| Jaringan | `nmcli`, NetworkManager; `kitty` + `nmtui` untuk klik |
| Musik | `playerctl` + `dbus-monitor` untuk MPRIS; `mpc` untuk MPD |
| Baterai | `/sys/class/power_supply/*` |
| Notifikasi | `swaync-client`, SwayNC |
| Launcher / daya | `rofi-ctl` (dari `PATH`), `hyprlock`, `systemctl`, perintah logout compositor aktif |

`eww-ctl bar island doctor` memeriksa pengaturan, executable, lingkungan sesi, resolusi font,
dan ketersediaan modul pada instance berjalan. Modul yang kehilangan layanan
tetap memiliki state lengkap: musik menampilkan ikon dan keadaan kosong,
baterai tersembunyi, workspace tidak aktif,
volume/notifikasi tidak dapat diklik; jaringan tetap dapat membuka `nmtui`.

## Interaksi

Kelompok kanan terdiri dari `[volume · brightness]`, `[jaringan · baterai]`,
dan `[notifikasi · daya]`, dengan jarak 8 px antarpulau. Area ikon seragam
16×16 px dalam target 28×24 px. Tray dan chevron telah dihapus.

Masing-masing kontrol memiliki slider di sebelah kiri ikonnya. Hover volume
membuka `[slider volume · ikon volume]`; hover brightness membuka
`[slider brightness · ikon brightness]`, sehingga pointer tidak perlu melewati
volume untuk meraih slider brightness. Hanya satu slider terbuka pada satu
waktu. Status hover memakai `defvar` dan `eww update`; animasi `revealer`
dengan durasi `$control-transition` dikerjakan Eww. Meninggalkan kontrol memulai animasi menutup, tanpa
timer penutupan tambahan. Area hover mencakup ikon beserta slidernya.

Klik jam membuka panel `[tanggal hari ini | kalender bulanan]` tepat di tengah,
8 px di bawah area bar. Sisi kiri selalu menunjukkan tanggal hari ini; sisi
kanan mulai Senin, menandai hari ini, dan menyediakan panah bulan sebelumnya/
berikutnya. Tombol **Today** kembali ke bulan saat ini; membuka ulang panel
juga kembali ke bulan saat ini. Tooltip jam hanya berisi tanggal hari ini.
Panel mengikuti monitor pilihan bar, tidak mengambil fokus atau menambah
ruang eksklusif. Animasi buka/tutup memakai `revealer` Eww dengan durasi
`$calendar-transition`; perpindahan bulan memakai slide `$calendar-slide`
(240 ms) searah panah, dengan dua nama kelas bergantian agar animasi tetap
berputar saat panah yang sama ditekan berkali-kali.
Klik jam lagi untuk menutup; keluar dari panel tidak menutupnya.

Penutupan memakai **toggle saja**; klik di luar dan Esc tidak menutup panel.
Eww 0.6.0 tidak menyediakan handler tombol keyboard di Yuck. Opsi ini
menghindari listener keyboard tambahan dan lapisan penangkap klik selayar penuh.
Sesudah animasi menutup, jendela popup benar-benar ditutup. Klik cepat untuk
membuka ulang membatalkan penutupan tertunda. Tidak ada proses latar atau
polling tambahan: kalender diperbarui saat navigasi dan pergantian tanggal
melalui timer jam yang sudah ada; bulan yang sedang dijelajahi tetap dipertahankan.

Klik indikator musik di kiri membuka panel berisi sumber/status pemutar,
judul dan artis, serta tombol previous, play/pause, dan next. Panel berada
di sisi kiri, 8 px di bawah area bar, pada monitor pilihan yang sama. Klik
indikator lagi atau tombol **Close** untuk menutup. Klik tengah pada indikator
tetap dapat play/pause langsung; gulir atas/bawah berpindah lagu sebelumnya/
berikutnya. Saat tidak ada pemutar Playing/Paused, indikator hanya berupa ikon
dan panel menunjukkan **No active player** dengan kontrol nonaktif. Panel
tetap bisa ditutup bila pemutar hilang, lalu pulih saat pemutar tersedia lagi.

Panel musik memakai warna/font bar dan animasi `revealer` 300 ms, mengikuti
token `$music-transition`. Judul bar tetap maksimal `music.title_limit`
karakter; panel mendapat judul/artis lengkap dari snapshot yang sama, dengan
teks panjang dipotong sesuai ruang dan tooltip metadata lengkap. Tidak ada
cover art, polling posisi lagu, unduhan, atau listener baru. Callback musik
menggunakan FIFO yang sama dengan kontrol kanan agar scroll tidak menunggu
startup Python. Semua tombol mengontrol sumber MPD/MPRIS yang ditampilkan.
Popup tidak mengambil fokus atau menambah ruang eksklusif; penutupan menunggu
animasi selesai dan dapat dibatalkan ketika panel segera dibuka ulang. Panel
kalender dan musik berada satu lapis di bawah bar, sehingga tooltip bar tetap
tampil di atas panel.

Seluruh tooltip bawaan menggunakan bahasa Inggris. Tooltip bagian kanan hanya
menampilkan nilai atau status, tanpa petunjuk klik maupun gulir. Nama workspace,
koneksi, serta metadata musik tetap mengikuti data aslinya.

| Area | Aksi |
|---|---|
| Launcher | Klik membuka Rofi drun |
| Workspace | Pil aktif memanjang; klik berpindah, tooltip menunjukkan nomor/nama, gulir horizontal/touchpad untuk workspace tambahan |
| Musik | Klik toggle panel; klik tengah play/pause; gulir atas sebelumnya, bawah berikutnya; panel menyediakan tombol kontrol dan metadata lengkap |
| Jam | Hanya waktu 24 jam; tooltip tanggal hari ini; klik toggle kalender |
| Volume | Hover: slider 0–100% dan persentase; klik ikon: mute; gulir ±5%, maksimum 100%; ikon mengikuti level dan mute |
| Brightness | Hover: slider 0–100% dan persentase; gulir ±5%; ikon mengikuti level, tanpa aksi klik |
| Jaringan | Ikon Wi-Fi dengan lengkungan membulat; tooltip koneksi aktif; klik membuka nmtui di Kitty |
| Baterai | Hanya ikon kapasitas per 10%, dengan varian petir saat mengisi; persentase/status tiap baterai di tooltip; rendah ≤20% mendapat warna warning |
| Notifikasi | Klik panel SwayNC; klik kanan DND; tooltip jumlah dan status DND |
| Daya | Rofi: kunci, suspend, logout, restart, shutdown; tiga aksi terakhir memerlukan pilihan konfirmasi |

Bila beberapa baterai tersedia, angka ringkas adalah rata-rata persentasenya;
tooltip tetap menampilkan nilai dan status masing-masing. Nama interface,
nama baterai, UID, dan socket Hyprland tidak di-hardcode.
Ikon volume/baterai memakai data yang sudah dibaca, tanpa proses atau timer
tambahan. Wi-Fi tetap menampilkan status koneksi; tidak memantau kekuatan
sinyal atau melakukan scan berkala.

## Tema

Warna, font, ukuran, spacing, dan radius dikendalikan dari
**`styles/_tokens.scss`**. Komponen di `_island.scss` hanya memakai token semantik.
Ukuran memakai px dan durasi memakai ms. Token `$right-*`, `$slider-*`
dan `$control-transition` mengatur kelompok kanan.
Token `$calendar-*` mengatur ukuran, jarak, dan durasi panel kalender;
komponennya berada di `_calendar.scss` dan `widgets/calendar.yuck`.
Token `$music-*` mengatur panel musik; komponen berada di `_music.scss` dan
`widgets/music.yuck`. Posisi horizontal popup mengikuti `$outer-x`.
Tinggi geometri Yuck 1 px hanya batas minimum;
tinggi sebenarnya berasal dari token SCSS, sehingga tidak ada salinan 34 px
yang perlu disinkronkan di Yuck.
Lebar area pil mengikuti jumlah workspace hingga batas `$workspace-area`;
lebih dari batas itu dapat digulir. Area klik tetap 24 px tinggi meskipun pil
hanya setinggi 6 px. Transisi hanya berjalan ketika status workspace berubah.

Warna dan font mengikuti tema aktif tanpa salinan lokal: `eww.scss` mengimpor
`theme/palette/current/scss/theme` dan `theme/feel/current/scss/feel` sebelum
partial island, lalu `_tokens.scss` memetakan token semantik ke variabelnya.

| Token island | Sumber |
|---|---|
| `$surface` | `$layer-medium` |
| `$text` | `$text-primary` |
| `$muted` | `$text-muted` |
| `$accent` | `$primary-accent` |
| `$on-accent` | `$on-primary` |
| `$border` | `$border-default` |
| `$warning` | `$status-warning` |
| `$hover` | `$layer-high` (palet tidak punya token hover khusus) |
| `$font` | `$font-ui-text` |
| `$icon-font` | `$font-icon` |
| `$clock-weight` | `$font-weight-strong` |

Bobot teks biasa memakai `$font-weight` dari feel. Ukuran, spacing, dan radius
tetap lokal karena feel hanya membawa font dan bobot. Jangan menulis warna
literal di partial island; tambahkan token semantik di `_tokens.scss` agar satu
berkas tetap menjadi sumbernya.

`matugen/script/palette.sh` sudah memanggil `eww-ctl reload` setelah palet atau
feel dirender, bila daemon Eww hidup. Kalau tema diganti di luar pipeline itu,
jalankan `eww-ctl bar island reload` (atau `eww-ctl reload`) secara manual.
Cara tema dihasilkan tidak dibahas di dokumen Eww ini; lihat `matugen/README.md`.

## Adapter dan lifecycle

`eww.yuck` hanya memiliki **satu `deflisten`**:

```sh
cd ~/.dotfile/eww
python3 bar/island/scripts/adapter.py listen   # satu objek JSON lengkap per baris
python3 scripts/adapter.py snapshot    # baca state instance berjalan
./eww-ctl bar island action volume-mute
./eww-ctl bar island action volume-set 50
./eww-ctl bar island action brightness-set 50
./eww-ctl bar island action music-scroll down
./eww-ctl bar island action music-panel-toggle
./eww-ctl bar island action music-previous
./eww-ctl bar island action music-next
./eww-ctl bar island action calendar-toggle
```

`scripts/common.py` mendefinisikan pengaturan dan schema state.
`sources.py` memisahkan parser, snapshot dan adapter compositor `Hyprland`/`Niri`.
`adapter.py` mengatur event loop, penggabungan peristiwa, timer, reconnect,
popup kalender, dan socket aksi. `music_panel.py` mengelola lifecycle popup
musik dalam collector yang sama. `calendar_data.py` menyusun grid enam minggu
dengan Python standard library, termasuk tahun kabisat dan batas tahun 1–9999.
Grid memakai `for`/`label` biasa agar awal minggu dan nama hari Inggris tetap
konsisten tanpa mengubah locale sesi. `actions.py` membatasi nama aksi serta menjalankan argv tanpa
shell. `widgets/right.yuck` memisahkan kelompok kontrol, status, dan aksi;
semuanya tetap berada dalam satu jendela bar. Kalender dan musik memakai
jendela popup tambahan hanya ketika dibuka, pada daemon yang sama. Yuck menggunakan `for` biasa dan `label :text`; tidak ada `literal`,
Pango markup dari metadata, atau penyisipan nama jaringan/judul ke command.
Nilai dinamis dalam command Yuck berupa ID workspace, arah scroll, pilihan
dan persentase slider. Adapter memvalidasi allowlist,
rentang 0–100 dan angka finite; metadata tidak masuk ke command.

Callback perubahan nilai, scroll, mute, notifikasi, kalender, dan musik menulis pesan pendek melalui builtin shell `printf` ke
`$EWW_ISLAND_EVENTS`, FIFO privat yang disiapkan `eww-ctl` dan dibaca collector.
Ini menghindari startup interpreter pada setiap pergeseran slider. Callback
hover langsung menjalankan `eww --config . --no-daemonize update` pada instance
bar yang sama; setiap kontrol memiliki variabel buka/tutupnya sendiri.
Eww 0.6.0 memakai timeout 200 ms pada callback hover/scroll yang diperiksa;
`timeout "5s"` pada eventbox tidak diterapkan ke handler tersebut di binary
ini. Perintah perangkat dikerjakan collector, sementara callback segera selesai.
`eww-ctl bar island action` tetap memakai socket JSON dengan respons untuk CLI.

Untuk compositor lain, implementasikan `snapshot`, `socket_path`, `subscribe`,
`relevant`, dan `focus` sebagai adapter baru; perbarui pemilihan adapter dan validasi
`compositor`. Widget serta schema JSON tidak perlu diganti. Untuk mengganti
pengumpul secara keseluruhan, pertahankan schema lengkap dan kontrak aksi IPC,
atau ubah pemanggilan `eww-ctl bar island action` secara bersamaan.

Alur data:

- Workspace Hyprland: snapshot awal dan setelah event relevan pada `.socket2.sock`.
- Workspace Niri: langganan JSON `EventStream`, snapshot setelah event workspace
  atau penambahan/penghapusan jendela. Event layout/animasi diabaikan. Fokus
  memakai request JSON `FocusWorkspace` dengan `Id`, tanpa evaluasi nama workspace.
- Audio: stream `pw-dump --monitor --no-colors` menyuplai level dan mute default
  sink; `wpctl get-volume` hanya dipakai saat stream belum siap atau terputus.
  Parser incremental hanya meneruskan perubahan volume/mute sink, penambahan/
  penghapusan sink, dan metadata default sink. Level channel PipeWire bersifat
  linear, sedangkan `wpctl` menampilkan/menerima volume kubik, jadi persentase
dihitung dari akar tiga level channel. Event klien `wpctl` sendiri diabaikan
  agar pembacaan volume tidak membuat loop event.
- Brightness: `udevadm monitor --udev --subsystem-match=backlight` memberi
  event perubahan, kemudian nilai dibaca dari sysfs. Perubahan lewat tombol
  keyboard ikut tersinkron tanpa polling berkala. Penulisan melalui
  `brightnessctl` ke perangkat yang ditampilkan. Driver perlu mengirim uevent
  backlight agar perubahan dari luar bar langsung terbaca.
- Drag slider: hanya nilai terakhir per kontrol yang disimpan. Worker
  menggabungkan masukan selama 50 ms sebelum menulis, sehingga pergeseran
  pointer tidak membuat antrean perintah perangkat yang panjang.
- Jaringan: `nmcli monitor`, snapshot status perangkat; tidak ada scan Wi-Fi.
- MPRIS: D-Bus `PropertiesChanged` untuk Metadata/PlaybackStatus dan
  `NameOwnerChanged`. Perubahan posisi saja diabaikan. Metadata/kontrol melalui
  playerctl dengan instance spesifik.
- MPD: `mpc idleloop player options playlist`; metadata/kontrol melalui mpc.
- Notifikasi: JSON `swaync-client -s`.
- Baterai: sysfs tiap 30 detik. Jam: batas menit berikutnya. Tidak ada tick satu
  detik, cover art, unduhan, atau perhitungan progres lagu.

Pemutar Playing mengalahkan Paused. Jika beberapa Playing, pilihan saat ini
dipertahankan; preferensi dipakai saat perlu memilih pengganti. Bridge MPRIS
bernama `mpd`/`mpd-mpris` (termasuk suffix `.instance...`) disisihkan ketika
MPD asli tersedia. Tambahkan nama bridge lain ke `mpd_bridges`. Jika memakai
bridge ke **server MPD berbeda**, hapus namanya dari daftar tersebut.
Kontrol menggunakan pemutar yang dikirim pada state terakhir, tanpa memilih
ulang saat klik. Pemutar stopped tidak memenuhi syarat untuk ditampilkan;
jika tidak ada Playing/Paused, ikon musik tetap membuka keadaan kosong.
Nilai `label_*` pada state musik menggandakan backslash untuk tahap unescape
label Eww 0.6.0. Field metadata asli dan tooltip tetap berupa teks aslinya;
metadata tidak dipakai sebagai markup atau perintah.

Stream yang berhenti mencoba lagi setelah 1, 2, 4, 8, 16, lalu maksimal 30 detik;
koneksi stabil selama 30 detik mengembalikan backoff ke awal. Penggabungan event
memakai jendela waktu tetap agar stream ramai tidak menunda refresh selamanya.
State hanya dicetak ketika isinya berubah.

File runtime berada di `$XDG_RUNTIME_DIR/eww-island-<hash direktori config eww>/`, mode 0700.
Lock mencegah collector dan operasi lifecycle ganda. SIGTERM/SIGINT/SIGHUP
membatalkan tugas dan menghentikan serta me-reap child process. `island stop` menutup jendela island dan menunggu lock collector
bebas; `daemon stop` mematikan daemon dan seluruh child-nya. Aplikasi yang sengaja dibuka
pengguna (Kitty/Rofi/layar kunci) boleh hidup setelah bar berhenti.

## Pemeriksaan dan troubleshooting

```sh
python3 -m unittest discover -s ~/.dotfile/eww/bar/island/tests -v
tail -f "$XDG_RUNTIME_DIR"/eww-island-*/daemon.log
~/.dotfile/eww/eww-ctl status
python3 ~/.dotfile/eww/bar/island/scripts/adapter.py snapshot
```

Tes unit mencakup kutip/backslash/Unicode/newline, layanan kosong, deduplikasi
bridge, prioritas pemutar, argv aksi, konfirmasi daya dengan pengganti perintah,
penggabungan event, reconnect stream/socket, dan reaping child.
Tes kalender mencakup tahun kabisat, awal minggu Senin, pergantian tahun/
tanggal, navigasi, pembukaan gagal yang dapat dicoba ulang, dan pembatalan
penutupan saat toggle cepat.
Tes musik memeriksa metadata lengkap dan backslash label, kontrol ke sumber
MPD/MPRIS yang ditampilkan, hilang/pulihnya pemutar ketika panel terbuka,
timeout IPC Eww, dan pembatalan penutupan saat toggle cepat.
Tes socket membutuhkan izin socket Unix lokal.

Pemeriksaan desktop yang **secara eksplisit mengubah keadaan sementara**:

```sh
python3 bar/island/tests/live_checks.py cycles --count 20
python3 bar/island/tests/live_checks.py workspaces
python3 bar/island/tests/live_checks.py controls
python3 bar/island/tests/live_checks.py measure --seconds 60 --label idle
python3 bar/island/tests/live_checks.py music-measure --seconds 60
```

Jalankan dari direktori `eww/`. `cycles` meninggalkan bar berjalan. `controls`
memerlukan MPD paused dan bridge MPRIS; menguji workspace, volume/mute, DND,
play/pause dan next/previous, lalu mengembalikan pengaturan serta posisi
lagu. Tidak menjalankan aksi daya.
`measure` tidak mengubah playback. `music-measure` memerlukan MPD paused,
memainkan musik dengan sink di-mute, lalu memulihkan lagu, posisi, dan mute.
CPU dihitung dari `/proc` untuk seluruh pohon proses bar,
termasuk CPU child yang sudah di-reap; RSS adalah jumlah RSS proses (shared
pages dapat terhitung lebih dari sekali). Hasil sesi implementasi ada di
[`VERIFICATION.md`](VERIFICATION.md).

- Bar tidak muncul: jalankan dari lingkungan sesi Wayland, cek monitor dengan
  `hyprctl -j monitors` atau `niri msg -j outputs`, lalu `eww-ctl bar island doctor` dan log Eww.
- Ikon kotak: cek `fc-match 'JetBrainsMono Nerd Font'`.
- Musik **No active player**: cek `playerctl -l` dan `mpc status`; periksa lingkungan MPD
  pada proses yang menjalankan bar.
- Jaringan/notifikasi kosong: cek service pengguna dan D-Bus sesi. Modul lain
  tetap berjalan; setelah service kembali, stream reconnect otomatis.
- Brightness tersembunyi: periksa `/sys/class/backlight`, `brightnessctl -l`,
  `modules.brightness`, dan `brightness.device`. Jika slider gagal menulis,
  periksa izin perangkat dan log collector; adapter tidak memakai sudo.
- Setelah edit Yuck/SCSS/settings: gunakan `eww-ctl bar island reload`, terutama setelah
  mengganti schema atau token UI. Eww juga dapat reload otomatis saat file
  berubah; lock collector mencegah duplikasi.
- Log utama: `$XDG_RUNTIME_DIR/eww-island-<hash direktori config>/daemon.log`. Karena daemon
  dimulai tanpa terminal, Eww 0.6.0 tidak mengalihkan stderr sendiri ke
  `eww logs`; controller mengarahkannya ke berkas ini. Pesan IPC `channel closed`
  sesekali dapat muncul jika `open` melebihi timeout klien 100 ms; controller
  memeriksa hasil aktual dan tidak membuat daemon lain.

## Referensi

- [Konfigurasi Eww v0.6.0](https://github.com/elkowar/eww/blob/v0.6.0/docs/src/configuration.md)
- [Implementasi widget Eww v0.6.0](https://github.com/elkowar/eww/blob/v0.6.0/crates/eww/src/widgets/widget_definitions.rs)
- [API dispatcher Hyprland](https://wiki.hypr.land/Configuring/Basics/Dispatchers/)
- [Protokol IPC Niri](https://github.com/YaLTeR/niri/blob/main/niri-ipc/src/lib.rs)
- [Pemetaan ikon Nerd Fonts](https://github.com/ryanoasis/nerd-fonts/blob/master/css/nerd-fonts-generated.css) — NixOS, volume, dan tingkat baterai
- [`../monasm-config.example.bak/`](../../monasm-config.example.bak/) — pola tray/workspace lokal (di-ignore git, jadi hanya ada di mesin ini)
- [Arin oleh adi1090x](https://github.com/adi1090x/widgets/tree/main/eww/arin) — referensi kelompok visual

Implementasi ini memakai satu window bar, popup kalender/musik opsional, dan adapter event sendiri; referensi
dipakai sebagai acuan desain, tanpa menyalin pola polling satu detiknya.
