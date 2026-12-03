# Planning: ClipHistory — Clipboard Manager untuk macOS (ala Windows + V)

## 1. Tujuan

Membuat aplikasi macOS ringan yang:

- Merekam riwayat clipboard (teks, gambar, file, link) secara otomatis di background.
- Menampilkan panel riwayat clipboard dengan **shortcut global** (default `⌘ ⇧ V`), mirip panel **Windows + V**.
- Klik / Enter pada item → item disalin ke clipboard **dan langsung di-paste** ke aplikasi yang sedang aktif.
- Mendukung **Pin**, **Hapus item**, dan **Clear all**, seperti di Windows.

> Kenapa bukan `⌘ V`? `⌘ V` adalah shortcut paste standar macOS, jadi tidak boleh diambil alih. `⌘ ⇧ V` adalah konvensi umum (dipakai juga oleh clipboard manager lain) dan bisa diubah di Settings.

---

## 2. Referensi Tampilan Windows + V

Elemen yang akan ditiru:

| Elemen di Windows + V | Implementasi di macOS |
|---|---|
| Panel melayang kecil (~360×450) dekat kursor/caret | `NSPanel` floating, muncul di dekat posisi mouse (atau caret bila bisa dideteksi) |
| Sudut membulat, efek blur (Mica/Acrylic) | `NSVisualEffectView` (material `.popover` / `.hudWindow`) + corner radius 12 |
| Tab di atas (Emoji, GIF, Kaomoji, Simbol, Clipboard) | Fase 1: hanya tab **Clipboard**. Tab Emoji/Simbol opsional di fase lanjutan |
| Header "Clipboard" + tombol **Clear all** | Header SwiftUI + tombol "Clear all" (item yang di-pin tidak ikut terhapus) |
| Kartu per item, preview teks 3–4 baris / thumbnail gambar | Kartu SwiftUI dengan preview teks terpotong atau thumbnail gambar |
| Tombol `…` per kartu → Pin / Delete | Menu `…` (hover) dengan aksi Pin/Unpin, Delete |
| Navigasi keyboard (↑ ↓, Enter, Esc) | Didukung penuh |
| Panel tertutup saat klik di luar | Panel otomatis tertutup saat kehilangan fokus |

### Sketsa tampilan

```
┌──────────────────────────────────────┐
│  🔍 Cari...                           │
├──────────────────────────────────────┤
│  Clipboard                Clear all  │
├──────────────────────────────────────┤
│ ┌──────────────────────────────────┐ │
│ │ 📌 alamat kantor: Jl. Sudirman…  │…│
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ git commit -m "fix login bug"    │…│  ← item terpilih (highlight)
│ │ git push origin main             │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ [thumbnail gambar]  1280×720     │…│
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ https://github.com/…             │…│
│ └──────────────────────────────────┘ │
└──────────────────────────────────────┘
```

Tambahan yang tidak ada di Windows tapi berguna: **kotak pencarian** di atas (langsung bisa mengetik untuk memfilter).

---

## 3. Fitur

### MVP (Fase 1–3)
1. Monitor clipboard di background (teks, RTF, gambar, URL, file).
2. Simpan riwayat (default 50 item, bisa diatur), item duplikat dipindah ke atas, tidak disimpan dua kali.
3. Panel ala Windows + V via shortcut global.
4. Pilih item → salin + auto-paste ke app aktif.
5. Pin / Unpin, Delete per item, Clear all.
6. Navigasi keyboard + pencarian.
7. Ikon di menu bar (tanpa ikon di Dock), menu: Buka riwayat, Pause, Settings, Quit.
8. Riwayat tetap ada setelah app/komputer restart.

### Fase lanjutan (opsional)
- Settings: ganti shortcut, jumlah maksimum item, launch at login, daftar app yang diabaikan.
- Paste sebagai plain text (`⌥ Enter`).
- Tab Emoji / Simbol / Kaomoji seperti Windows.
- Shortcut angka `⌘1`–`⌘9` untuk paste cepat.
- Sinkronisasi antar perangkat (iCloud) — kemungkinan besar tidak perlu.

---

## 4. Pilihan Teknologi

| Aspek | Pilihan | Alasan |
|---|---|---|
| Bahasa | **Swift 6** | Native, ringan, akses penuh API macOS |
| UI | **SwiftUI** di dalam **AppKit `NSPanel`** | SwiftUI untuk tampilan kartu, AppKit untuk kontrol window (floating, non-activating) |
| Target OS | **macOS 14 Sonoma+** | Mesin ini macOS 14.8 |
| Build | **Swift Package Manager** + script bundling `.app` | Mesin ini hanya punya **Command Line Tools** (belum ada Xcode). SPM cukup untuk build; Xcode opsional |
| Monitor clipboard | `NSPasteboard.general.changeCount` di-poll tiap ~0,5 detik | macOS tidak punya notifikasi perubahan clipboard; polling adalah cara standar dan murah |
| Shortcut global | Carbon `RegisterEventHotKey` (atau package `KeyboardShortcuts` dari sindresorhus) | Tidak butuh izin Accessibility untuk *mendaftarkan* hotkey |
| Auto-paste | `CGEvent` mensimulasikan `⌘ V` | Butuh izin **Accessibility** |
| Penyimpanan | File JSON (metadata) + folder gambar di `~/Library/Application Support/ClipHistory/` | Sederhana, tanpa dependency. SwiftData di-skip karena macro-nya butuh toolchain Xcode penuh |
| Launch at login | `SMAppService.mainApp` | API resmi sejak macOS 13 |

### Distribusi
App **tidak bisa memakai App Sandbox** karena simulasi keystroke (`CGEvent`) diblokir sandbox → tidak bisa masuk Mac App Store dalam bentuk ini. Untuk pemakaian pribadi cukup build lokal; kalau mau dibagikan, perlu code signing + notarization (butuh Apple Developer account).

---

## 5. Arsitektur

```
┌────────────────┐   changeCount berubah   ┌──────────────────┐
│ ClipboardMonitor│ ─────────────────────▶ │  HistoryStore     │
│ (Timer 0.5 dtk) │   ClipboardItem baru    │ (array + JSON)    │
└────────────────┘                          └────────┬─────────┘
                                                     │ @Observable
┌────────────────┐   ⌘⇧V ditekan            ┌────────▼─────────┐
│ HotkeyManager  │ ─────────────────────▶  │ PanelController   │
└────────────────┘                          │ (NSPanel+SwiftUI) │
                                            └────────┬─────────┘
                                                     │ item dipilih
                                            ┌────────▼─────────┐
                                            │ PasteService      │
                                            │ tulis pasteboard  │
                                            │ + kirim ⌘V        │
                                            └──────────────────┘
```

### Alur paste (bagian paling krusial)
1. Saat panel dibuka, **simpan app yang sedang aktif** (`NSWorkspace.shared.frontmostApplication`).
2. Panel dibuat sebagai `NSPanel` dengan style `.nonactivatingPanel` agar fokus app asal sebisa mungkin tidak hilang.
3. User memilih item → tulis item ke `NSPasteboard.general` (tandai agar monitor tidak merekamnya ulang sebagai item baru, cukup dipindah ke atas).
4. Tutup panel → aktifkan kembali app asal → tunggu ~50–100 ms → kirim `⌘ V` via `CGEvent`.

### Model data
```swift
struct ClipboardItem: Codable, Identifiable {
    let id: UUID
    var kind: Kind            // .text, .rtf, .image, .url, .file
    var text: String?         // isi teks / URL / path
    var imageFile: String?    // nama file PNG di folder images/
    var sourceAppBundleID: String?
    var createdAt: Date
    var isPinned: Bool
    var hash: String          // untuk deteksi duplikat
}
```

### Privasi & keamanan
- **Abaikan** isi clipboard yang ditandai `org.nspasteboard.ConcealedType` atau `org.nspasteboard.TransientType` (dipakai password manager seperti 1Password/Bitwarden) — password tidak ikut tersimpan.
- Data hanya disimpan lokal, tidak ada network.
- Tombol "Pause recording" di menu bar.
- Batas ukuran gambar (mis. maks 10 MB per item) agar disk tidak membengkak.

---

## 6. Struktur Folder (rencana)

```
clipboard-manager/
├── PLANNING.md
├── Package.swift
├── Sources/ClipHistory/
│   ├── App/
│   │   ├── ClipHistoryApp.swift   # entry point, menu bar (MenuBarExtra)
│   │   └── AppDelegate.swift
│   ├── Core/
│   │   ├── ClipboardMonitor.swift
│   │   ├── HistoryStore.swift
│   │   ├── ClipboardItem.swift
│   │   ├── HotkeyManager.swift
│   │   └── PasteService.swift
│   ├── UI/
│   │   ├── PanelController.swift       # NSPanel floating
│   │   ├── ClipboardPanelView.swift    # layout ala Win+V
│   │   ├── ClipboardItemCard.swift
│   │   └── SettingsView.swift
│   └── Resources/
│       └── Info.plist                  # LSUIElement = YES (tanpa ikon Dock)
├── Tests/ClipHistoryTests/
└── scripts/
    └── build-app.sh                    # swift build → bungkus jadi .app
```

---

## 7. Tahapan Pengerjaan

| Fase | Isi | Hasil yang bisa dicek |
|---|---|---|
| **0. Setup** | `Package.swift`, app menu bar kosong, script `build-app.sh` | Ikon muncul di menu bar |
| **1. Monitor & Store** | `ClipboardMonitor`, `HistoryStore`, simpan ke JSON, filter password | Copy teks/gambar → tercatat & bertahan setelah restart |
| **2. Panel UI** | `NSPanel` + SwiftUI ala Win+V, hotkey `⌘⇧V`, keyboard nav, pencarian | Tekan `⌘⇧V` → panel muncul di dekat kursor |
| **3. Paste** | `PasteService`, permintaan izin Accessibility, Pin/Delete/Clear all | Pilih item → langsung ter-paste di app aktif |
| **4. Polish** | Settings, launch at login, ikon app, animasi buka/tutup, dark/light mode | App siap dipakai harian |
| **5. Opsional** | Tab Emoji/Simbol, paste plain text, `⌘1–9` | — |

Unit test untuk: deteksi duplikat, batas jumlah item, pin tidak ikut terhapus saat Clear all, filter tipe concealed.

---

## 8. Risiko & Catatan

| Risiko | Mitigasi |
|---|---|
| Auto-paste gagal karena izin Accessibility belum diberikan | Tampilkan onboarding yang membuka System Settings → Privacy & Security → Accessibility; fallback: hanya salin ke clipboard |
| Izin Accessibility "hilang" setiap kali app di-rebuild (signature berubah) | Sign dengan sertifikat lokal yang tetap (self-signed / Apple Development) saat development |
| Panel mencuri fokus sehingga `⌘V` masuk ke app yang salah | `.nonactivatingPanel` + aktifkan ulang app asal sebelum kirim `⌘V` |
| Posisi caret teks sulit didapat di semua app | Pakai posisi mouse sebagai default; posisi caret via Accessibility API sebagai peningkatan |
| Hotkey bentrok dengan app lain | Shortcut bisa diubah di Settings |
| Hanya Command Line Tools, tanpa Xcode | SPM + script bundling sudah cukup; install Xcode jika butuh debugger visual / Instruments |

---

## 9. Keputusan (dikonfirmasi 3 Des 2026)

| Topik | Keputusan |
|---|---|
| Nama aplikasi | **ClipHistory** |
| Shortcut default | **`⌘ ⇧ V`** (bisa diubah di Settings) |
| Posisi panel | **Dekat kursor mouse** |
| Jumlah riwayat | **50 item** (item yang di-pin tidak dihitung) |
| Tab Emoji/Simbol | **Nanti saja** — tetap di Fase 5 (opsional) |
