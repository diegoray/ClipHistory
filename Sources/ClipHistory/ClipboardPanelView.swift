import ClipHistoryCore
import SwiftUI

/// Isi panel ala Windows + V: kotak cari, header "Clipboard" + Clear all,
/// daftar kartu, dan petunjuk keyboard.
struct ClipboardPanelView: View {
    @Bindable var model: PanelViewModel
    @FocusState private var searchFocused: Bool

    private var strings: Strings { model.settings.strings }

    var body: some View {
        let items = model.visibleItems

        VStack(spacing: 0) {
            searchField
                .padding([.horizontal, .top], 12)

            header
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 6)

            if model.needsAccessibility {
                accessibilityBanner
                    .padding(.horizontal, 12)
                    .padding(.bottom, 6)
            }

            if items.isEmpty {
                emptyState
            } else {
                list(items)
            }

            Divider()
            footer
        }
        .frame(width: PanelController.panelSize.width, height: PanelController.panelSize.height)
        .onAppear { searchFocused = true }
        .onChange(of: model.openCount) { searchFocused = true }
    }

    // MARK: - Bagian-bagian

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(strings.searchPlaceholder, text: $model.query)
                .textFieldStyle(.plain)
                .focused($searchFocused)
            if !model.query.isEmpty {
                Button {
                    model.query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
    }

    private var header: some View {
        HStack {
            Text(strings.clipboardHeader)
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            Button(strings.clearAll) { model.clearAll() }
                .buttonStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(Color.accentColor)
                .disabled(model.store.items.allSatisfy(\.isPinned))
            Button {
                model.onOpenSettings()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(strings.settings)
            .padding(.leading, 6)
        }
    }

    private func list(_ items: [ClipboardItem]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        ClipboardItemCard(
                            item: item,
                            isSelected: index == model.selectedIndex,
                            imageURL: model.store.imageURL(for: item),
                            now: model.openedAt,
                            strings: strings,
                            onChoose: { model.choose(item) },
                            onTogglePin: { model.togglePin(item) },
                            onDelete: { model.delete(item) }
                        )
                        .id(item.id)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }
            .onChange(of: model.selectedIndex) {
                if let id = model.selectedItem?.id {
                    withAnimation(.easeOut(duration: 0.12)) { proxy.scrollTo(id) }
                }
            }
            .onChange(of: model.openCount) {
                if let id = items.first?.id { proxy.scrollTo(id, anchor: .top) }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: model.query.isEmpty ? "doc.on.clipboard" : "magnifyingglass")
                .font(.system(size: 28))
                .foregroundStyle(.tertiary)
            Text(model.query.isEmpty
                 ? strings.emptyHistory
                 : strings.noMatches(model.query))
                .multilineTextAlignment(.center)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
    }

    /// Muncul jika paste otomatis aktif tapi izin Accessibility belum ada.
    private var accessibilityBanner: some View {
        Button {
            model.onRequestAccessibility()
        } label: {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(strings.autoPasteInactiveTitle)
                        .font(.system(size: 12, weight: .semibold))
                    Text(strings.autoPasteInactiveBody)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(8)
            .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        Text(strings.footer(autoPaste: model.willAutoPaste))
            .font(.system(size: 10.5))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
    }
}
