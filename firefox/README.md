# Firefox

Chrome dan new-tab Firefox diwarnai lewat **pywalfox**, bukan lewat template
matugen/noctalia. Folder ini hanya berisi CSS dan skrip autoconfig; tidak ada
`@import` ke file tema, dan tidak ada template Firefox di `matugen/` maupun
`noctalia/`.

```text
palette (matugen/noctalia)
  └─ ~/.cache/wal/colors.json
       └─ pywalfox (ekstensi + native host)
            ├─ Firefox Theme API vars  →  userChrome.css / userContent.css
            └─ mode light|dark         →  template chrome yang dipakai
```

Karena itu Firefox bisa tetap memakai warna lama walau tema desktop sudah
berganti: yang perlu diganti bukan hanya palet, tetapi juga **mode** pywalfox.
Sinkronisasi itu dilakukan consumer `wal` di
[`constellia`](../constellia/README.md) — `pywalfox light|dark` dijalankan
sebelum `pywalfox update`, memakai variant tema yang tercatat.

## File

| File | Isi |
|---|---|
| `userChrome.css` | Import chrome, berurutan: `variables.css`, `pywalfox-chrome.css`, `autohide.css`, `urlbar.css`, `tabs.css` |
| `userContent.css` | Import `newtab.css` untuk halaman new tab |
| `styles/variables.css` | Knob `--ff-*`: peek, durasi, easing, lebar address bar, offset vertical tabs |
| `styles/pywalfox-chrome.css` | Alias `--pywalfox-*` dari variabel Theme API; perbaikan menu, panel, sidebar, status bar |
| `styles/autohide.css` | Toolbar mengambang, reveal triggers, tombol navigasi, reservasi ruang halaman |
| `styles/urlbar.css` | Address bar ringkas dan overlay domain (dibuat `autoconfig.js`) |
| `styles/tabs.css` | Bentuk tab dan scrollbar chrome |
| `styles/newtab.css` | Kartu top sites/highlights di `about:newtab` |
| `autoconfig.js` | Keymap toggle toolbar, pref mode, dan label domain (lihat bawah) |

Semua file di `styles/` adalah CSS lokal (bukan file yang di-generate
pywalfox), jadi aman diedit. Yang dipasok pywalfox hanya variabelnya:
`--lwt-accent-color`, `--arrowpanel-background`, `--arrowpanel-color`,
`--toolbar-color`, `--toolbar-bgcolor`, `--toolbar-field-*`,
`--lwt-sidebar-*`, dan `--newtab-*`. Tanpa pywalfox, variabel itu jatuh ke
nilai tema bawaan Firefox.

## Instalasi

### 1. Symlink `chrome`

Firefox membaca `chrome/` dari **profile**, bukan dari `~/.config`:

```bash
# cari profile: about:support -> "Profile Directory"
ln -sfn ~/.dotfile/firefox \
  ~/.mozilla/firefox/<profile-id>/chrome
```

`tools.list` sudah memuat entri ini:

```text
# Change the path below to your Firefox profile (about:support -> Profile Directory)
firefox:~/.mozilla/firefox/x69e6q3c.default-1792147627284/chrome
```

Ganti `<profile-id>` di baris itu; komentar harus berada di baris sendiri
(komentar di belakang entri ikut dianggap bagian dari path). Setelah itu
`synchronizer` bisa me-link atau me-restore seperti tool lain.

### 2. Pref userChrome

Firefox hanya memuat `userChrome.css`/`userContent.css` bila pref ini aktif:

```text
toolkit.legacyUserProfileCustomizations.stylesheets = true
```

Set lewat `about:config`, atau dari Nix:

```nix
programs.firefox.profiles.<name>.settings = {
  "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
};
```

### 3. Pywalfox

Butuh ekstensi pywalfox **dan** native host-nya (`pywalfox` di `PATH`).
Setelah palet dirender, `pywalfox update` memasang warna baru; mode
`light`/`dark` diatur oleh `constellia` seperti dijelaskan di atas. Status
mode tersimpan di `~/.config/pywalfox/config.json` (`theme_mode`).

Restart Firefox setelah mengubah symlink, pref, atau autoconfig — reload CSS
saja tidak cukup untuk perubahan autoconfig.

## Autoconfig (fitur yang tidak bisa dilakukan CSS)

CSS tidak bisa membuat elemen, keybinding, atau menyimpan state. Tiga hal
berikut berasal dari `autoconfig.js`:

| Fitur | Kontrak |
|---|---|
| Toggle mode toolbar | Key `Ctrl+Alt+Shift+Y` (`accel,alt,shift` + `y`) membalik pref `userChrome.autohide.alwaysVisible` |
| Mode selalu tampil | Pref di atas men-set atribut `data-toolbar-always-visible` di `#main-window`; `autohide.css` membaca atribut itu |
| Domain-only URL | Skrip menambah `#ff-domain-display` di `.urlbar-input-box` dan men-set `data-ff-domain-only` di `#urlbar`; CSS menampilkan host saat URL bar tidak fokus |

Host yang ditampilkan adalah `displayHostPort` tanpa prefiks `www.`, hanya
untuk skema `http`/`https`, dan hanya saat `pageproxystate="valid"`. Klik atau
fokus ke URL bar akan menampilkan URL lengkap kembali.

### Wiring di Nix

Autoconfig butuh dua bagian: file JS (opsi `autoConfig`) dan pref yang
mematikan sandbox-nya (`general.config.sandbox_enabled`).

```nix
programs.firefox = {
  enable = true;

  package = pkgs.unstable.firefox.override {
    extraAutoConfig = ''
      pref("general.config.sandbox_enabled", false);
    '';
  };

  # Isi harus sama dengan ~/.dotfile/firefox/autoconfig.js.
  # Baris pertama wajib komentar (`//`); Nix yang menempatkan berkas ini
  # sebagai autoconfig Firefox.
  autoConfig = builtins.readFile ./firefox-autoconfig.js;
};
```

`builtins.readFile` hanya praktis bila evaluasi Nix mengizinkan path di luar
store (non-flake/impure). Pada setup pure-flake, salin isi
`~/.dotfile/firefox/autoconfig.js` ke string `autoConfig = '' … '';` dan
perbarui salinan itu setiap kali file di repo berubah — repo ini adalah sumber
kebenarannya.

Mematikan sandbox autoconfig memberi kode itu akses chrome penuh. Lakukan
hanya untuk konfigurasi sendiri, dan jangan menyalin pref ini ke mesin yang
tidak membutuhkannya.

### Verifikasi

1. Buka `about:config`, cari `userChrome.autohide.alwaysVisible`; tekan
   `Ctrl+Alt+Shift+Y` dan pastikan nilainya berbalik serta toolbar tetap
   tampil setelah restart.
2. Buka situs `https://…`, klik area halaman: URL bar harus menampilkan host
   saja. Klik URL bar: URL lengkap kembali.
3. `about:support` → "Profile Directory" harus menunjuk profile yang punya
   symlink `chrome`.

## Troubleshooting

| Gejala | Penyebab | Perbaikan |
|---|---|---|
| Tidak ada perubahan sama sekali | Pref userChrome mati, symlink tidak ada, atau Firefox memakai profile lain | Cek pref, `readlink ~/.mozilla/firefox/<id>/chrome`, dan profile default di `profiles.ini` |
| Chrome tetap terang/gelap saat tema berganti | Mode pywalfox tidak ikut berganti | Jalankan reload consumer `wal` lewat `constellia`, atau `pywalfox light\|dark` manual |
| Warna sama sekali tidak mengikuti palet | Ekstensi/native host pywalfox tidak aktif | Pasang ekstensi + `pywalfox` di `PATH`, lalu `pywalfox update` |
| Label domain tidak muncul | Autoconfig tidak termuat | Pastikan `autoConfig` terpasang, pref `general.config.sandbox_enabled=false`, lalu restart |
| Keymap tidak bereaksi | Autoconfig gagal atau key bentrok | Cek console browser untuk `[FirefoxCustomization]`, lihat `about:config` pref di atas |
| Toolbar tidak pernah autohide | Mode always-visible aktif | Tekan `Ctrl+Alt+Shift+Y` |

## Batas

- Selektor chrome (`#navigator-toolbox`, `.urlbar-input-box`, `#urlbar-input`,
  `#vertical-tabs`) adalah internal Firefox dan bisa berubah pada update.
- Tata letak mengasumsikan vertical tabs (`sidebar.verticalTabs = true`) dan
  toolbar mengambang; tanpa itu sebagian spacing tidak relevan.
- Tidak ada integrasi tema langsung: mengganti palet tanpa pywalfox tidak
  mengubah Firefox.
- Profile ID berbeda di tiap mesin; jangan menganggap path di `tools.list`
  berlaku universal.
