# ClipHistory

Clipboard manager untuk macOS, tampilannya ala **Windows + V**. Rencana lengkap: [PLANNING.md](PLANNING.md).

## Status

- [x] Fase 0 — app menu bar, script build `.app`
- [x] Fase 1 — rekam riwayat clipboard (teks, link, gambar, file), simpan ke disk, filter password manager
- [x] Fase 2 — panel ala Windows + V dengan shortcut `⌘ ⇧ V`, cari, Pin/Hapus, navigasi keyboard
- [x] Fase 3 — auto-paste ke app aktif (izin Accessibility), toggle "Paste otomatis"
- [x] Fase 4 — Pengaturan (shortcut, jumlah riwayat, app yang diabaikan, hapus semua), launch at login, ikon app, animasi panel
- [ ] Fase 5 (opsional) — tab Emoji/Simbol, paste plain text, `⌘1`–`⌘9`

## Build & jalankan

Butuh macOS 14+ dan Command Line Tools (Xcode tidak wajib).

```bash
./scripts/build-app.sh
open build/ClipHistory.app
```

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

- **Umum:** ganti shortcut, paste otomatis, jumlah riwayat (25/50/100/200), buka saat login
  (menyala otomatis saat app pertama kali dibuka; jika dimatikan, tetap mati)
- **Privasi & Data:** daftar app yang tidak direkam, jeda perekaman, hapus semua riwayat

Ikon app dibuat ulang dengan `swift scripts/make-icon.swift`.

Test:

```bash
swift test
```

Data riwayat disimpan di `~/Library/Application Support/ClipHistory/`.
