# Matugen

`matugen-ctl` adalah **engine** untuk warna dan rasa. Pemanggil menyebut sumber
palet atau profil rasa; `matugen-ctl` merender ke store lalu berhenti. Flip
`current` dan reload konsumen milik flipper, `constellia theme palette` dan
`constellia feel`.

## Pemanggilan

```bash
# Apply lewat flipper (render + flip + reload)
constellia theme palette ~/Pictures/Wallpaper/nyx.png
constellia theme palette ~/.dotfile/matugen/core/palette/kanagawa-dragon-lotus/blueprint/dark.json
constellia feel default

# Engine saja (render ke generated/, tanpa flip/reload)
~/.config/matugen/matugen-ctl palette ~/Pictures/Wallpaper/nyx.png --dry-run
~/.config/matugen/matugen-ctl palette ~/Pictures/Wallpaper/nyx.png --scheme scheme-vibrant
~/.config/matugen/matugen-ctl palette ~/Pictures/Wallpaper/nyx.png --mode light
~/.config/matugen/matugen-ctl feel default --wm hypr
~/.config/matugen/matugen-ctl porter kanagawa-dragon-lotus
~/.config/matugen/matugen-ctl list
```

| Perintah | Hasil |
|---|---|
| `palette <gambar>` | Render palet turunan wallpaper (alur A); tanpa flip/reload |
| `palette <blueprint.json>` | Render palet tetap dari `core/palette/<tema>/blueprint/<varian>.json` (alur B) |
| `feel <profil>` | Render rasa dari `core/feel/profiles/<profil>/` untuk WM aktif |
| `porter <tema>` | Gabung `blueprint/{dark,light}.json` lalu render satu palette custom Noctalia ke `~/.config/noctalia/palettes/<tema>.json` |
| `list` | Palet + varian dan profil rasa |

`palette` meneruskan opsi ke `script/palette.sh`, jadi `--dry-run` tetap sah.
`--target <nama>` (bisa diulang) membatasi render ke template tertentu; grup
target dan `--list-targets` ada di `constellia theme palette`. Tanpa `--target`,
seluruh template dirender ulang. Dengan `--target`, output target lain di
direktori lengkap yang sudah ada dipertahankan dan hasil gabungan divalidasi
sebelum dipublikasikan; manifest sampingan di
`generated/.meta/<engine>/<nama>.meta` mencatat identitas sumber/varian.
`THEME_ROOT` dan `FEEL_ROOT` mengarahkan kedua store ke tempat lain.

`--scheme <nama>` (atau `-s`) hanya berlaku untuk sumber gambar: nilainya
diteruskan sebagai `matugen image --type`, mis. `scheme-vibrant`. Tanpa opsi
itu, matugen memakai skema yang sekarang (`scheme-tonal-spot`), jadi perilaku
lama tidak berubah. Blueprint `.json` menolak `--scheme` (exit `2`) karena
warnanya sudah tertulis di berkas. `matugen-ctl palette --schemes` mencetak
daftar kanoniknya (sepuluh nilai `scheme-*`); nilai lain ditolak (exit `2`)
dengan daftar pilihannya.

`--mode <light|dark>` (atau `-m`, tanpa `smart`) juga hanya berlaku untuk sumber gambar:
nilainya diteruskan sebagai `matugen image --mode`. Tanpa opsi itu matugen
memakai `dark`, jadi perilaku lama tidak berubah. Blueprint `.json` menolak
`--mode` (exit `2`) karena warnanya (dan modenya) sudah tertulis di berkas.
Alur A memisah per mode. Sebelas template yang warnanya berubah antar mode
tinggal di `template/dark/` dan `template/light/`, dengan token mode tertulis
(`{{ colors.primary.dark.hex }}`), jadi berkas yang Anda pilih adalah mode yang
Anda dapat. Lima template sisanya (`herdr`, `yazi`, `yazi-tmtheme`, `hypr`,
`niri`) tetap di `template/` dan membaca `.default`, sehingga `--mode` masih
menentukan warnanya. Tidak ada lagi blok `<* if {{ is_dark_mode }} *>`.

Exit: `0` berhasil, `1` render gagal, `2` salah pakai, `127` matugen tidak
ada di `PATH`.

## Porter ke palette custom Noctalia

`porter <tema>` menerjemahkan blueprint alur B menjadi palette custom Noctalia
di `~/.config/noctalia/palettes/<tema>.json` (`NOCTALIA_PALETTES_DIR`
mengarahkan tujuan). Ia menggabung `blueprint/dark.json` dan
`blueprint/light.json` menjadi satu input (`{dark, light}`), lalu menjalankan
**satu** kali `matugen json` dengan `core/palette/<tema>/porter/config.toml`.
Template `porter/noctalia-palette.json` membaca key ber-prefix `dark.*` dan
`light.*`, jadi ia tidak boleh didaftarkan di `config.toml` biasa.
Hasilnya artefak statis yang bisa dipilih langsung di GUI Noctalia; setelah
mengubah blueprint, jalankan ulang `porter` untuk memperbarui artefak. Orkestrasi
penerapan tema bernama ada di `constellia theme apply <tema> --mode dark`, yang
menjalankan `porter`, render Matugen, lalu memilih custom palette + mode lewat
IPC Noctalia.

```bash
~/.config/matugen/matugen-ctl porter kanagawa-dragon-lotus --dry-run
~/.config/matugen/matugen-ctl porter kanagawa-dragon-lotus
```

### Target warna GTK (tema bernama)

`core/palette/kanagawa-dragon-lotus/template/gtk-colors.css` menghasilkan
`gtk/colors.css` berisi deklarasi `@define-color` untuk GTK3/libadwaita
(`theme_*`, `window_*`, `accent_*`, `destructive_*`, status). Target ini
terpisah dari template feel `core/feel/template/apps/gtk{3,4}.css` yang hanya
mengatur font. File `gtk.css` milik user tidak ditimpa: import/symlink manual
diperlukan, dan ini bukan pengganti seluruh ~304 variabel tema Kanagawa GTK
yang ada di `~/.config/gtk-4.0/source.css`.

## Registrasi ke PATH

```bash
~/.dotfile/matugen/install.sh --dry-run   # lihat rencana, tidak mengubah apa pun
~/.dotfile/matugen/install.sh             # pasang symlink, aman diulang
~/.dotfile/matugen/install.sh --remove    # cabut, hanya symlink milik checkout ini
```

Installer hanya mengurus Matugen dan membuat dua symlink:
`~/.local/bin/matugen-ctl` dan `~/.config/fish/completions/matugen-ctl.fish`.
Tidak ada render, store, atau config yang disentuh. Ia idempoten, menolak menimpa
berkas biasa atau symlink milik pihak lain (exit `1`), dan menerima `BIN_DIR` /
`FISH_COMPLETION_DIR` untuk mengarahkan tujuan saat menguji.

## Warna dan rasa

Dua sumbu terpisah; jangan mencampurnya dalam satu config matugen.

| | A — wallpaper | B — palet tetap | C — rasa |
|---|---|---|---|
| Config | `core/palette/wallpaper-based/config.<mode>.toml` | `core/palette/<tema>/config.toml` | `core/feel/config.apps.toml` + `config.hypr.toml` + `config.niri.toml` |
| Sumber | gambar | `blueprint/<varian>.json` tulis tangan | `profiles/<profil>/{apps,hypr,niri}.json` |
| Kosakata template | `{{ colors.<role>.<scheme>.<format> }}` | `{{ accent.primary }}`, `{{ syntax.keyword }}`, … | `{{ font.* }}`, `{{ chrome.* }}`, … |
| Output | `~/.myenv/theme/palette/generated/matugen/wallpaper-based/` | `~/.myenv/theme/palette/generated/matugen/<tema>/` | `~/.myenv/theme/feel/generated/<profil>/` |

Template alur B gagal di `matugen image` (tidak ada `accent.*`), dan `colors.*`
tidak ada di `matugen json`. Karena itu config dan templatenya dipisah per alur.

Aturan profil rasa: semua key yang dipakai template wajib ada — matugen 4.2
tidak punya filter `default` maupun `{% if %}` (key hilang = `ResolveError`),
`null` tercetak `Null`, dan `feel.sh` menolak hasil yang masih menyisakan
placeholder. Nama key mengikuti peran (`font.ui.text`), bukan nama alat.

Satu profil adalah **direktori** dengan tiga pemilik yang terpisah:

| Berkas | Pemilik | Dirender saat |
|---|---|---|
| `apps.json` | kitty, foot, alacritty, rofi, waybar/swaync (font) | WM apa pun |
| `hypr.json` | Hyprland: shape, surface, material, motion, chrome | hanya sesi Hyprland |
| `niri.json` | niri: shape, surface, material, overview, tab indicator | hanya sesi niri |

`matugen-ctl feel` mendeteksi WM dari sesi (`HYPRLAND_INSTANCE_SIGNATURE`,
`NIRI_SOCKET`, lalu `XDG_CURRENT_DESKTOP`) dan hanya merender bagian WM itu
plus `apps.json`; WM lain tidak pernah ikut dirender. Di sesi niri,
`niri.json` menghasilkan `niri/feel.kdl`; palette tetap menghasilkan
`niri/palette.kdl` karena warna dan rasa punya config terpisah. Menambah
rasa = satu direktori di `core/feel/profiles/`; `template/` dan `config.*.toml`
tidak disentuh. `--wm auto|hypr|niri` menimpa deteksi (untuk uji/cron).

## Struktur

```text
matugen/
├── matugen-ctl                 # titik masuk engine: palet, rasa, list
├── install.sh                  # pasang symlink matugen-ctl + completion fish
├── completions/matugen-ctl.fish # completion fish (profil dinamis)
├── script/
│   ├── palette.sh              # render palet → generated/matugen/<nama>
│   ├── feel.sh                 # render profil rasa → generated/<profil>
│   ├── porter.sh               # blueprint → palette custom Noctalia
│   ├── lib.sh                  # helper: stage, validate, target filter, publish + manifest
│   └── wm.sh                   # deteksi WM (hypr/niri/unknown)
├── core/
│   ├── palette/
│   │   ├── wallpaper-based/    # alur A: config.<mode>.toml + template/<mode>/
│   │   └── kanagawa-dragon-lotus/
│   │       ├── blueprint/      # dark.json, light.json (+ README key)
│   │       ├── porter/         # config.toml + noctalia-palette.json
│   │       └── template/
│   └── feel/                   # profiles/<profil>/{apps,hypr,niri}.json
│                               # template/apps + template/hypr + template/niri
│                               # config.apps.toml + config.hypr.toml + config.niri.toml
├── docs/                       # dokumen rinci (lihat daftar di bawah)
└── tests/test_matugen_ctl.py   # kontrak perintah dan passthrough
```

Completion fish ada di `completions/matugen-ctl.fish`; fish memuatnya hanya bila
berkasnya terbaca sebagai `~/.config/fish/completions/matugen-ctl.fish`. Daftar
profil rasa dibaca dari checkout tempat symlink `matugen-ctl` menunjuk, jadi
tidak ikut basi saat profil ditambah.

## Cara satu render menjadi aktif

Config palet dan rasa menulis `output_path` **relatif** (`/kitty/theme.conf`).
`palette.sh`/`feel.sh` yang menyuplai `-p` ke folder store, merender ke
`generated/<engine>/.<nama>.tmp`, menolak hasil kosong atau placeholder tersisa,
baru memindahkannya ke `generated/<engine>/<nama>`. Flip `current` bukan tugas
engine: `constellia theme palette` / `constellia feel` yang melakukannya, lalu
me-reload konsumen. `<engine>` adalah `matugen` atau `noctalia` — satu folder per
engine, supaya keduanya bisa punya palet `wallpaper-based` tanpa bertabrakan.
Render gagal tidak pernah mengganti tema yang sedang dipakai.

Store dari layout lama yang datar (`palette/generated/<nama>`) tidak dibaca
lagi: pindahkan ke `palette/generated/matugen/<nama>` atau render ulang.
`generated/noctalia-wallpaper/` juga tidak dipakai lagi; nama barunya
`generated/noctalia/wallpaper-based/`.

Reload berjalan sesudah flip, di `constellia/lib/reload.sh`: hanya proses yang
benar-benar hidup yang disentuh, setiap panggilan dibungkus `timeout`, dan
`hyprctl reload` hanya dijalankan di sesi Hyprland. herdr memakai satu server
per sesi, jadi reload disebut per sesi yang `running` (`--session <nama>`),
bukan lewat socket `default` yang biasanya mati di luar pane herdr.
`~/.myenv/theme/current-status.json` bukan milik folder ini: itu state lama
untuk switcher dan tidak ditulis lagi, sementara yang benar-benar aktif adalah
tujuan symlink `theme/palette/current` dan `theme/feel/current`.
`constellia theme status [--json]` melaporkan engine, nama palet, varian, dan
profil feel dari kedua symlink itu.

## Konsumen

| Konsumen | Membaca |
|---|---|
| `kitty/kitty.conf` | `theme/palette/current/kitty/theme.conf` + `theme/feel/current/kitty/feel.conf` |
| `alacritty/alacritty.toml` | `theme/palette/current/alacritty/theme.toml` + `theme/feel/current/alacritty/feel.toml` |
| `foot/foot.ini` | `theme/palette/current/foot/theme.ini` + `theme/feel/current/foot/feel.ini` |
| `rofi/themes/shared/theme.rasi` | `theme/palette/current/rasi/theme.rasi` + `theme/feel/current/rasi/feel.rasi` |
| `waybar/style.css`, `wlogout/style.css`, `swaync/style.css` | `theme/palette/current/css/theme.css` |
| `eww/eww.scss` | `theme/palette/current/scss/theme` |
| `nvim/lua/core/theme.lua` | `theme/palette/current/nvim/theme.lua` |
| `yazi/flavors/matugen.yazi/*` | `theme/palette/current/yazi/` |
| `hypr/config/appearance/palette.lua` + `feel.lua` | `theme/palette/current/hypr/theme.lua` (warna) + `theme/feel/current/hypr/feel.lua` (rasa) |
| `niri/config.kdl` | `theme/palette/current/niri/palette.kdl` (warna) + `theme/feel/current/niri/feel.kdl` (rasa) |
| `lazygit`, `herdr` | `theme/palette/current/lazygit/config.yml`, `theme/palette/current/herdr/config.toml` |
| `hermes` | `theme/palette/current/hermes/constellia.yml` → symlink `~/.hermes/skins/constellia.yaml` (dibuat sekali saat setup); reload lewat `touch`, gateway me-repaint `skin.changed` bila skin aktif `constellia` (~1 detik) |
| `wal` (pywalfox) | `theme/palette/current/wal/colors.json` → symlink `~/.cache/wal/colors.json`, lalu `pywalfox update` |

`wal/colors.json` bukan tabel ANSI: pywalfox membaca slot sebagai peran. Mode
light memakai `color7` (frame + hover), `color0` (teks), `color3`/`color5`
(aksen), sedangkan mode dark memakai `color0` (semua latar), `color10`/`color13`
(aksen), `color15` (teks). Karena itu template flow B memetakan `color3`/`color5`
dari `accent.*`, `color7` dari `surface.low`, dan `special.background` dari
`background` — jangan meneruskan slot ANSI mentah ke file ini. Mode pywalfox
sendiri diselaraskan oleh `constellia` saat palet diganti.

`Background` di template light pywalfox bukan slot bebas: ia diturunkan dari
`color7` (`×1.1`, clamp 205–220), dan `BackgroundExtra` memakai `color7` apa
adanya — jadi warna latar tema tidak pernah bisa menjadi Background lewat
`color7`. Karena itu template ini menyimpan `background` di slot `color12`
(tidak dibaca template light maupun dark secara default); petakan peran
**Background** ke swatch 12 di Settings → Palette template untuk memakainya.

## Pemeriksaan

```bash
bash -n ~/.config/matugen/matugen-ctl
bash -n ~/.config/matugen/install.sh
bash -n ~/.config/matugen/script/palette.sh
bash -n ~/.config/matugen/script/feel.sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s ~/.config/matugen/tests -v
```

Tes memakai perintah `--dry-run`; tidak merender, tidak membalik symlink, tidak
me-reload aplikasi. Untuk uji nyata, arahkan store ke folder sementara:

```bash
THEME_ROOT=/tmp/theme-test matugen-ctl palette --dry-run /tmp/wall.png
```

Menulis template baru: baca `docs/MATUGEN_SKILLS.md` lebih dulu, lalu uji ke
`/tmp` sebelum menyentuh `core/`.

## Dokumentasi

Semua dokumen **diverifikasi terhadap repo**; baris yang tidak cocok lagi dengan
kode adalah bug dokumentasi.

| Dokumen | Bahasa | Isi |
|---|---|---|
| [`docs/MATUGEN_SKILLS.md`](docs/MATUGEN_SKILLS.md) | EN | Menulis, mendaftarkan, menguji, dan me-reload template; fakta engine + resep per aplikasi |
| [`docs/CHEATSHEETS.md`](docs/CHEATSHEETS.md) | ID | Kosakata *role* Material You → pekerjaan UI |
| [`docs/VOCABULARY.md`](docs/VOCABULARY.md) | ID | Contoh `matugen --show-colors` dan cara membacanya |
| [`docs/WM_FEEL_MATRIX.md`](docs/WM_FEEL_MATRIX.md) | ID | Fitur rasa Hyprland 0.57 vs niri 26.04, jebakan include |
| [`docs/NVIM_MAPPING.md`](docs/NVIM_MAPPING.md) | ID | Key palet → highlight group Neovim |
| [`core/palette/kanagawa-dragon-lotus/blueprint/README.md`](core/palette/kanagawa-dragon-lotus/blueprint/README.md) | ID | Referensi setiap key JSON blueprint (alur B) |

Gambaran repo menyeluruh (sync config, daftar tool, setup mesin baru):
[`../README.md`](../README.md) dan [`../AGENTS.md`](../AGENTS.md).
