import AppKit
import ClipHistoryCore
import SwiftUI

/// Satu kartu di panel: preview isi + tombol pin & hapus.
struct ClipboardItemCard: View {
    let item: ClipboardItem
    let isSelected: Bool
    let imageURL: URL?
    let now: Date
    let strings: Strings
    let onChoose: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void

    @State private var hovering = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                content
                metadata
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            actions
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(isSelected ? Color.accentColor.opacity(0.8) : .clear, lineWidth: 1.5)
        )
        .contentShape(RoundedRectangle(cornerRadius: 8))
        .onTapGesture(perform: onChoose)
        .onHover { hovering = $0 }
    }

    private var backgroundColor: Color {
        if isSelected { return Color.accentColor.opacity(0.18) }
        if hovering { return Color.primary.opacity(0.09) }
        return Color.primary.opacity(0.045)
    }

    // MARK: - Isi

    @ViewBuilder
    private var content: some View {
        switch item.kind {
        case .text:
            Text(item.text ?? "")
                .font(.system(size: 12.5))
                .lineLimit(4)
                .truncationMode(.tail)
        case .url:
            Label {
                Text(item.text ?? "")
                    .lineLimit(2)
                    .truncationMode(.middle)
            } icon: {
                Image(systemName: "link")
            }
            .font(.system(size: 12.5))
            .foregroundStyle(Color.accentColor)
        case .image:
            if let url = imageURL, let image = ThumbnailCache.shared.image(at: url) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 96, alignment: .leading)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                Label(strings.imageNotFound, systemImage: "photo")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        case .files:
            let paths = item.filePaths ?? []
            HStack(spacing: 6) {
                if let first = paths.first {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: first))
                        .resizable()
                        .frame(width: 20, height: 20)
                }
                Text(item.previewText)
                    .font(.system(size: 12.5))
                    .lineLimit(2)
                    .truncationMode(.middle)
            }
        }
    }

    private var metadata: some View {
        HStack(spacing: 4) {
            if let name = AppNameCache.shared.name(for: item.sourceAppBundleID) {
                Text(name)
                Text("·")
            }
            Text(RelativeTime.string(from: item.createdAt, to: now, strings: strings))
            if item.isRichText {
                Text("·")
                Text(strings.formatted)
                    .help(strings.formattedHelp)
            }
        }
        .font(.system(size: 10.5))
        .foregroundStyle(.tertiary)
        .lineLimit(1)
    }

    // MARK: - Tombol

    private var actions: some View {
        let showButtons = hovering || isSelected
        return VStack(spacing: 4) {
            if showButtons || item.isPinned {
                iconButton(
                    item.isPinned ? "pin.fill" : "pin",
                    help: item.isPinned ? strings.unpinHelp : strings.pinHelp,
                    action: onTogglePin
                )
                .foregroundStyle(item.isPinned ? Color.accentColor : .secondary)
            }
            if showButtons {
                iconButton("trash", help: strings.deleteHelp, action: onDelete)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 22)
    }

    private func iconButton(_ systemName: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11))
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

// MARK: - Helper

/// Thumbnail gambar disimpan di memori agar scroll tetap lancar.
@MainActor
final class ThumbnailCache {
    static let shared = ThumbnailCache()
    private let cache = NSCache<NSURL, NSImage>()

    func image(at url: URL) -> NSImage? {
        if let cached = cache.object(forKey: url as NSURL) { return cached }
        guard let image = NSImage(contentsOf: url) else { return nil }
        cache.setObject(image, forKey: url as NSURL)
        return image
    }
}

/// Nama app sumber ("Safari", "Notes") dari bundle ID.
@MainActor
final class AppNameCache {
    static let shared = AppNameCache()
    private var names: [String: String] = [:]

    func name(for bundleID: String?) -> String? {
        guard let bundleID else { return nil }
        if let cached = names[bundleID] { return cached }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let name = FileManager.default.displayName(atPath: url.path)
            .replacingOccurrences(of: ".app", with: "")
        names[bundleID] = name
        return name
    }
}

enum RelativeTime {
    @MainActor private static var formatters: [AppLanguage: RelativeDateTimeFormatter] = [:]

    @MainActor
    static func string(from date: Date, to now: Date, strings: Strings) -> String {
        if now.timeIntervalSince(date) < 60 { return strings.justNow }
        return formatter(for: strings.language).localizedString(for: date, relativeTo: now)
    }

    @MainActor
    private static func formatter(for language: AppLanguage) -> RelativeDateTimeFormatter {
        if let cached = formatters[language] { return cached }
        let f = RelativeDateTimeFormatter()
        f.locale = language.locale
        f.unitsStyle = .short
        formatters[language] = f
        return f
    }
}
