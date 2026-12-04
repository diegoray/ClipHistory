# ClipHistory

[Bahasa Indonesia](README.md) · **English**

Clipboard history for macOS, styled after **Windows + V**. Press `⇧⌘V` in any app, choose an item, and it's pasted right away.

- Records text (with its formatting), links, images, and files
- Floating panel near the cursor: search, pin, delete, keyboard navigation
- Pastes automatically into the app you're using
- Password manager content is never recorded; all data stays on your Mac
- English & Bahasa Indonesia, opens automatically at login

Requires **macOS 14 Sonoma** or later. Runs on Apple Silicon and Intel Macs.

<p align="center">
  <img src="docs/screenshots/panel-en.png" alt="ClipHistory history panel" height="440">
  <img src="docs/screenshots/settings-en.png" alt="ClipHistory Settings window" height="440">
</p>

## Install

1. Download **`ClipHistory-<version>.dmg`** from the [Releases](https://github.com/diegoray/ClipHistory/releases/latest) page.
2. Open the DMG and drag **ClipHistory** into **Applications**.
3. Open ClipHistory. The app isn't notarized by Apple yet, so macOS blocks it. Allow it **once**:
   - **macOS 15 or later:** System Settings → Privacy & Security → scroll down → **Open Anyway**
   - **macOS 14:** right-click ClipHistory in Applications → **Open** → **Open**
4. Press `⇧⌘V`, click the orange banner, then turn on ClipHistory under **Accessibility**.

A clipboard icon then appears in the menu bar (there's no Dock icon), and ClipHistory opens by itself at every login.

> **Switch to English:** the app starts in Bahasa Indonesia. Click the menu bar icon → **Pengaturan…** → **Umum** → **Bahasa** → **English**. The change applies right away.

## Usage

| Key | Action |
|---|---|
| `⇧⌘V` | Open / close the panel (can be changed in Settings) |
| Type anything | Search your history |
| `↑` `↓` | Select an item |
| `⏎` / click | Paste into the active app (or just copy when automatic paste is off) |
| `⌘P` | Pin / unpin (pinned items stay on top and are never cleared) |
| `⌘⌫` | Delete an item |
| `esc` | Clear the search; press again to close the panel |

Clicking outside the panel also closes it.

## Settings

Open from the menu bar icon → **Settings…** (`⌘,`) or the ⚙︎ icon in the panel.

- **General:** language, shortcut, automatic paste, history size (25 / 50 / 100 / 200 items), open at login
- **Privacy & Data:** apps not to record, pause recording, open data folder, delete all history

## Privacy

- Data is stored only in `~/Library/Application Support/ClipHistory/`. There's no network access.
- Content that password managers mark as secret (1Password, Bitwarden, etc.) is never recorded.
- You can exclude specific apps under **Settings → Privacy & Data**.
- Accessibility access is used only to send `⌘V` to the active app.

---

## For developers

### Requirements

macOS 14+ and the Command Line Tools (`xcode-select --install`). Xcode isn't required.

### Build & install

```bash
./scripts/install.sh      # build → move to /Applications → launch
./scripts/build-app.sh    # build only, output in build/ClipHistory.app
swift test                # 42 unit tests
```

History, settings, and the Accessibility grant carry over when you reinstall.

### Code signing certificate

`build-app.sh` signs the app with the **"ClipHistory Dev"** certificate from the login keychain. Because the certificate stays the same, the Accessibility grant survives rebuilds, both on your Mac and on the Macs of people you share the DMG with.

Without that certificate, the script falls back to ad-hoc signing, and the grant has to be given again after every build.

### Releasing a new version

1. Bump `CFBundleShortVersionString` in `Resources/Info.plist`.
2. Build the universal DMG (Apple Silicon + Intel):
   ```bash
   ./scripts/make-dmg.sh   # → dist/ClipHistory-<version>.dmg
   ```
3. Commit, tag, and publish the release:
   ```bash
   git tag -a v<version> -m "ClipHistory <version>" && git push origin main v<version>
   gh release create v<version> dist/ClipHistory-<version>.dmg --title "ClipHistory <version>" --notes "..."
   ```

### Project layout

| Path | Contents |
|---|---|
| `Sources/ClipHistoryCore/` | Testable core: model, storage, clipboard monitor, paste, bilingual UI text (`Localization.swift`) |
| `Sources/ClipHistory/` | The app: menu bar, panel, Settings, global shortcut, open at login |
| `Tests/ClipHistoryCoreTests/` | Unit tests (Swift Testing) |
| `Resources/` | `Info.plist`, app icon, install guide shipped in the DMG |
| `scripts/` | `build-app.sh`, `install.sh`, `make-dmg.sh`, `make-icon.swift`, `make-screenshots.sh` |
| `docs/screenshots/` | README images, regenerated with `./scripts/make-screenshots.sh` (sample data, not your history) |
| [PLANNING.md](PLANNING.md) | Original plan and design decisions (in Indonesian) |

To add or change UI text, edit `Localization.swift`. Each string is written as a pair: `t("Indonesian", "English")`.

### Troubleshooting

**Automatic paste doesn't work even though the Accessibility toggle is on.** The saved grant probably belongs to an older build with a different signature. Reset it, then turn the toggle on again:

```bash
tccutil reset Accessibility local.cliphistory.app
```

**Reading the diagnostic log.** Use `/usr/bin/log`, because in zsh `log` is a shell built-in:

```bash
/usr/bin/log show --last 10m --predicate 'subsystem == "local.cliphistory.app"'
```
