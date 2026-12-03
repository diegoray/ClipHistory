import CryptoKit
import Foundation

/// Jenis isi clipboard yang direkam.
public enum ClipKind: String, Codable, Sendable {
    case text
    case url
    case image
    case files
}

/// Isi clipboard yang baru dibaca, sebelum disimpan ke riwayat.
public enum CapturedContent: Equatable, Sendable {
    case text(String)
    case url(String)
    /// Data gambar dalam format PNG.
    case image(Data)
    /// Path file yang di-copy dari Finder.
    case files([String])

    public var kind: ClipKind {
        switch self {
        case .text: .text
        case .url: .url
        case .image: .image
        case .files: .files
        }
    }

    /// Hash isi, dipakai untuk mendeteksi item duplikat.
    public var contentHash: String {
        var hasher = SHA256()
        hasher.update(data: Data(kind.rawValue.utf8))
        switch self {
        case .text(let s), .url(let s):
            hasher.update(data: Data(s.utf8))
        case .image(let data):
            hasher.update(data: data)
        case .files(let paths):
            hasher.update(data: Data(paths.joined(separator: "\n").utf8))
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

/// Satu entri di riwayat clipboard.
public struct ClipboardItem: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var kind: ClipKind
    /// Isi teks / URL. Kosong untuk gambar dan file.
    public var text: String?
    /// Nama file PNG di folder `images/` (khusus gambar).
    public var imageFile: String?
    /// Path file (khusus `.files`).
    public var filePaths: [String]?
    public var sourceAppBundleID: String?
    public var createdAt: Date
    public var isPinned: Bool
    public var contentHash: String

    public init(
        id: UUID = UUID(),
        kind: ClipKind,
        text: String? = nil,
        imageFile: String? = nil,
        filePaths: [String]? = nil,
        sourceAppBundleID: String? = nil,
        createdAt: Date = Date(),
        isPinned: Bool = false,
        contentHash: String
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.imageFile = imageFile
        self.filePaths = filePaths
        self.sourceAppBundleID = sourceAppBundleID
        self.createdAt = createdAt
        self.isPinned = isPinned
        self.contentHash = contentHash
    }

    /// Teks singkat untuk ditampilkan di daftar.
    public var previewText: String {
        switch kind {
        case .text, .url:
            return text ?? ""
        case .image:
            return "Gambar"
        case .files:
            let names = (filePaths ?? []).map { ($0 as NSString).lastPathComponent }
            return names.joined(separator: ", ")
        }
    }
}
