# ClipHistory

**Bahasa Indonesia** · [English](README.en.md)

Riwayat clipboard untuk macOS, tampilannya ala **Windows + V**. Tekan `⇧⌘V` di app mana pun, pilih item, lalu item langsung ter-paste.

- Merekam teks (lengkap dengan format), link, gambar, dan file
- Panel melayang di dekat kursor: cari, pin, hapus, navigasi keyboard
- Paste otomatis ke app yang sedang dipakai
- Isi dari password manager tidak pernah direkam; semua data tetap di Mac Anda
- Bahasa Indonesia & English, terbuka otomatis saat login

Butuh **macOS 14 Sonoma** atau lebih baru. Jalan di Mac Apple Silicon dan Intel.

<p align="center">
  <img src="docs/screenshots/panel-id.png" alt="Panel riwayat ClipHistory" height="440">
  <img src="docs/screenshots/settings-id.png" alt="Jendela Pengaturan ClipHistory" height="440">
</p>

## Instal

1. Unduh **`ClipHistory-<versi>.dmg`** dari halaman [Releases](https://github.com/diegoray/ClipHistory/releases/latest).
2. Buka DMG, lalu seret **ClipHistory** ke **Applications**.
3. Buka ClipHistory. Karena app ini belum dinotarisasi Apple, macOS akan memblokirnya. Izinkan **sekali**:
   - **macOS 15 atau lebih baru:** System Settings → Privacy & Security → gulir ke bawah → **Open Anyway**
   - **macOS 14:** klik kanan ClipHistory di Applications → **Open** → **Open**
4. Tekan `⇧⌘V`, klik banner oranye **"Paste otomatis belum aktif"**, lalu nyalakan ClipHistory di **Accessibility**.

Setelah itu ikon clipboard muncul di menu bar (tanpa ikon di Dock), dan ClipHistory terbuka sendiri setiap login.

## Cara pakai

| Tombol | Aksi |
|---|---|
| `⇧⌘V` | Buka / tutup panel (bisa diganti di Pengaturan) |
| Ketik apa saja | Cari di riwayat |
| `↑` `↓` | Pilih item |
| `⏎` / klik | Paste ke app aktif (atau hanya salin jika paste otomatis mati) |
| `⌘P` | Pin / lepas pin (item yang di-pin tampil paling atas dan tidak ikut terhapus) |
| `⌘⌫` | Hapus item |
| `esc` | Kosongkan pencarian; tekan lagi untuk menutup panel |

Klik di luar panel juga menutupnya.

## Pengaturan

Buka dari ikon menu bar → **Pengaturan…** (`⌘,`) atau ikon ⚙︎ di panel.

- **Umum:** bahasa, shortcut, paste otomatis, jumlah riwayat (25 / 50 / 100 / 200 item), buka saat login
- **Privasi & Data:** app yang tidak direkam, jeda perekaman, buka folder data, hapus semua riwayat

## Privasi

- Data hanya disimpan di `~/Library/Application Support/ClipHistory/`. Tidak ada koneksi internet.
- Isi yang ditandai rahasia oleh password manager (1Password, Bitwarden, dll.) tidak direkam.
- App tertentu bisa dikecualikan di **Pengaturan → Privasi & Data**.
- Izin Accessibility hanya dipakai untuk mengirim `⌘V` ke app yang sedang aktif.

---

## Untuk developer

### Kebutuhan

macOS 14+ dan Command Line Tools (`xcode-select --install`). Xcode tidak wajib.

### Build & instal

```bash
./scripts/install.sh      # build → pindah ke /Applications → jalankan
./scripts/build-app.sh    # hanya build, hasilnya di build/ClipHistory.app
swift test                # 42 unit test
```

Riwayat, pengaturan, dan izin Accessibility tetap terbawa saat instal ulang.

### Sertifikat signing

`build-app.sh` otomatis menandatangani app dengan sertifikat **"ClipHistory Dev"** dari Keychain login. Dengan sertifikat yang tetap, izin Accessibility bertahan setelah build ulang, di Mac Anda maupun di Mac penerima DMG.

Tanpa sertifikat itu, script memakai ad-hoc signing, dan izin harus diberikan ulang setiap kali build.

### Merilis versi baru

1. Naikkan `CFBundleShortVersionString` di `Resources/Info.plist`.
2. Buat DMG universal (Apple Silicon + Intel):
   ```bash
   ./scripts/make-dmg.sh   # → dist/ClipHistory-<versi>.dmg
   ```
3. Commit, buat tag, lalu terbitkan Release:
   ```bash
   git tag -a v<versi> -m "ClipHistory <versi>" && git push origin main v<versi>
   gh release create v<versi> dist/ClipHistory-<versi>.dmg --title "ClipHistory <versi>" --notes "..."
   ```

### Struktur proyek

| Lokasi | Isi |
|---|---|
| `Sources/ClipHistoryCore/` | Logika inti yang bisa di-test: model, penyimpanan, monitor clipboard, paste, teks UI dua bahasa (`Localization.swift`) |
| `Sources/ClipHistory/` | App: menu bar, panel, Pengaturan, shortcut global, buka saat login |
| `Tests/ClipHistoryCoreTests/` | Unit test (Swift Testing) |
| `Resources/` | `Info.plist`, ikon app, panduan instal di dalam DMG |
| `scripts/` | `build-app.sh`, `install.sh`, `make-dmg.sh`, `make-icon.swift`, `make-screenshots.sh` |
| `docs/screenshots/` | Gambar README, dibuat ulang dengan `./scripts/make-screenshots.sh` (contoh data, bukan riwayat Anda) |
| [PLANNING.md](PLANNING.md) | Rencana awal dan keputusan desain |

Untuk menambah atau mengubah teks UI, edit `Localization.swift`. Setiap teks ditulis berpasangan: `t("Indonesia", "English")`.

### Troubleshooting

**Paste otomatis tidak jalan, padahal toggle Accessibility sudah ON.** Izin yang tersimpan kemungkinan milik build lama dengan signature berbeda. Reset izinnya, lalu nyalakan ulang toggle-nya:

```bash
tccutil reset Accessibility local.cliphistory.app
```

**Membaca log diagnosis.** Pakai `/usr/bin/log`, karena di zsh `log` adalah perintah bawaan shell:

```bash
/usr/bin/log show --last 10m --predicate 'subsystem == "local.cliphistory.app"'
```
