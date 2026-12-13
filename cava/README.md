# cava

Konfigurasi cava untuk visualizer audio. Warna berasal dari palette aktif;
`cava/config` tidak menyimpan nilai warna.

## Kenapa tidak ada assembler

cava tidak punya `include` untuk seluruh config, tetapi section `[color]`
menerima opsi `theme` yang memuat satu file warna terpisah:

```ini
[color]
theme = 'current'
```

cava membuka `$XDG_CONFIG_HOME/cava/themes/current` (di sini
`~/.config/cava/themes/current`). `~/.config/cava` adalah symlink ke direktori
ini, jadi `cava/themes/current` adalah symlink ke theme store:

```text
/home/rascal/.myenv/theme/palette/current/cava/theme
```

Path absolut dipakai agar sama dengan symlink `yazi/flavors/matugen.yazi/*`;
konsekuensinya target ini terikat ke username `rascal`. Kalau repo dipakai di
mesin lain, buat ulang symlink dengan `$HOME` yang sesuai.

Theme hanya mengatur section `[color]`. `general`, `input`, `output`, dan
`smoothing` tetap statis di `config`.

- `background` **sengaja tidak diatur** oleh template. Tanpa key itu cava memakai
default `background = default`, yaitu warna background terminal — jadi bar
mengambang transparan di atas wallpaper, bukan kotak gelap.
- `foreground` adalah warna bar saat `gradient = 0`. Dengan `gradient = 1`
warna bar datang dari `gradient_color_1..N`, jadi `foreground` hanya berfungsi
sebagai fallback kalau gradient dimatikan.
- Gradient dibaca dari bawah ke atas dan sengaja dibuat aksen-dominan: stop
bawah tenang (surface), sisanya keluarga aksen. Dark:
`surface_container_lowest` → `primary_container` → `primary` → `primary_fixed`.
Light: `surface_container_low` → `primary_container` → `primary_fixed_dim` →
`primary`. Flow B hanya punya `accent.*`, jadi tiga stop: `surface.lowest` →
`accent.primary_container` → `accent.primary`.

## Alur render

| Flow | Template | Output di theme store |
|---|---|---|
| A — wallpaper (matugen) | `matugen/core/palette/wallpaper-based/template/{dark,light}/cava.ini` | `<store>/cava/theme` |
| B — kanagawa (matugen) | `matugen/core/palette/kanagawa-dragon-lotus/template/cava.ini` | `<store>/cava/theme` |
| Noctalia — wallpaper | `noctalia/core/palette/wallpaper-based/template/{dark,light}/cava.ini` | `<store>/cava/theme` |

Semuanya menulis nama file `theme`; `constellia theme palette` yang memilih
theme aktif lewat `theme/palette/current`.

Render lewat flipper (sekaligus reload consumer):

```bash
constellia theme palette ~/.dotfile/matugen/core/palette/kanagawa-dragon-lotus/blueprint/dark.json
```

Untuk wallpaper, ganti sumbernya dengan path gambar. Engine Noctalia memakai
perintah yang sama dengan `--engine noctalia`:

```bash
constellia theme palette --engine noctalia ~/Pictures/Wallpaper/nyx.png
```

## Reload

cava membaca ulang config dan theme saat menerima `SIGUSR1`:

```bash
pkill -SIGUSR1 cava
```

`constellia/lib/reload.sh` melakukan ini otomatis lewat consumer `cava`, dan
hanya jika proses cava sedang berjalan. `SIGUSR2` hanya me-reload warna dan
tidak memperbarui `background` di cava 0.10.7 (issue #784), jadi jangan dipakai.

## Kalau cava gagal start

Pesan:

```text
Error loading config. Unable to open theme file '.../themes/current', exiting...
```

berarti theme belum ada atau symlink salah. cava tidak punya fallback ke warna
inline, jadi:

1. render palette (lihat di atas), lalu
2. cek `readlink cava/themes/current` dan `realpath cava/themes/current`.

Lookup theme memakai `$XDG_CONFIG_HOME/cava`, bukan direktori dari `-p`.
Theme lama yang belum punya `cava/theme` juga akan memicu pesan ini sampai
dirender ulang.

## Verifikasi

```bash
readlink cava/themes/current
realpath cava/themes/current
pkill -SIGUSR1 cava
```

`cava/sources/` sudah dihapus karena tidak ada config yang dirakit. Theme
`cava/themes/solarized_dark` dan `tricolor` tetap tersedia untuk dipilih manual
dengan mengubah nilai `theme`.
