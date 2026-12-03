# ClipHistory

Clipboard manager untuk macOS, tampilannya ala **Windows + V**. Rencana lengkap: [PLANNING.md](PLANNING.md).

## Status

- [x] Fase 0 — app menu bar, script build `.app`
- [x] Fase 1 — rekam riwayat clipboard (teks, link, gambar, file), simpan ke disk, filter password manager
  - teks berformat (bold, warna, font, link) disimpan sebagai RTF/HTML dan di-paste dengan formatnya
- [x] Fase 2 — panel ala Windows + V dengan shortcut `⌘ ⇧ V`, cari, Pin/Hapus, navigasi keyboard
- [x] Fase 3 — auto-paste ke app aktif (izin Accessibility), toggle "Paste otomatis"
- [x] Fase 4 — Pengaturan (shortcut, jumlah riwayat, app yang diabaikan, hapus semua), launch at login, ikon app, animasi panel
- [ ] Fase 5 (opsional) — tab Emoji/Simbol, paste plain text, `⌘1`–`⌘9`

## Build & jalankan

Butuh macOS 14+ dan Command Line Tools (Xcode tidak wajib).

**Instal untuk dipakai sehari-hari** (build → pindah ke `/Applications` → jalankan):

```bash
./scripts/install.sh
```

Hanya build, tanpa instal (hasilnya di `build/ClipHistory.app`):

```bash
./scripts/build-app.sh
```

Riwayat, pengaturan, dan izin Accessibility tetap terbawa saat instal ulang.
"Buka saat login" otomatis diperbarui ke lokasi app yang baru.

## Membagikan ke orang lain

```bash
./scripts/make-dmg.sh
```

Hasilnya `dist/ClipHistory-<versi>.dmg` (universal: Apple Silicon + Intel, macOS 14+),
berisi app, shortcut ke Applications, dan panduan instal dua bahasa.

App tidak dinotarisasi Apple, jadi penerima perlu mengizinkannya sekali:
macOS 15+ → System Settings → Privacy & Security → **Open Anyway**;
macOS 14 → klik kanan app → **Open**.

## Shortcut di panel

| Tombol | Aksi |
|---|---|
| `⌘ ⇧ V` | Buka / tutup panel |
| `↑` `↓` | Pilih item |
| `⏎` / klik | Paste ke app aktif (atau hanya salin jika "Paste otomatis" mati / belum diizinkan) |
| `⌘ P` | Pin / lepas pin |
| `⌘ ⌫` | Hapus item |
| `esc` | Kosongkan pencarian, tekan lagi untuk menutup |
| Ketik apa saja | Cari di riwayat |

## Izin Accessibility (untuk paste otomatis)

1. Buka panel (`⌘ ⇧ V`), klik banner oranye **"Paste otomatis belum aktif"**
2. Di System Settings → Privacy & Security → Accessibility, nyalakan **ClipHistory**

`build-app.sh` otomatis sign dengan sertifikat **"ClipHistory Dev"** di Keychain login,
sehingga izin cukup diberikan sekali dan bertahan setelah build ulang. Tanpa sertifikat itu,
script memakai ad-hoc signing dan izin harus diberikan ulang setiap build.

## Pengaturan

Buka dari ikon menu bar → **Pengaturan…** (`⌘ ,`) atau ikon ⚙︎ di panel.

- **Umum:** bahasa (Bahasa Indonesia / English, langsung berlaku), ganti shortcut, paste otomatis, jumlah riwayat (25/50/100/200), buka saat login
  (menyala otomatis saat app pertama kali dibuka; jika dimatikan, tetap mati)
- **Privasi & Data:** daftar app yang tidak direkam, jeda perekaman, hapus semua riwayat

Ikon app dibuat ulang dengan `swift scripts/make-icon.swift`.

Test:

```bash
swift test
```

Data riwayat disimpan di `~/Library/Application Support/ClipHistory/`.
