import Foundation

#if os(macOS)
import AppKit
#endif

class LibraryStore: ObservableObject {

    @Published var seasons: [Season] = []
    @Published var rootURL: URL?
    @Published var isLoading = false

    #if os(iOS)
    @Published var showFolderPicker = false
    #endif

    #if os(macOS)
    @Published var showConversionPanel = false
    #endif

    private let bookmarkKey = "libraryBookmark"

    init() {
        restoreLibrary()
    }

    func chooseFolder() {
        #if os(macOS)
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.message = "Select your Scratch Club audio folder"
        panel.prompt = "Select Folder"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        _ = url.startAccessingSecurityScopedResource()
        rootURL = url
        saveBookmark(for: url)
        scanLibrary(at: url)
        #else
        showFolderPicker = true
        #endif
    }

    #if os(iOS)
    func handlePickedFolder(_ url: URL) {
        _ = url.startAccessingSecurityScopedResource()
        rootURL = url
        saveBookmark(for: url)
        scanLibrary(at: url)
    }
    #endif

    func rescan() {
        guard let url = rootURL else { return }
        scanLibrary(at: url)
    }

    // MARK: - Private

    private func restoreLibrary() {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return }
        var isStale = false
        guard let url = try? URL(
            resolvingBookmarkData: data,
            options: bookmarkResolutionOptions,
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        ) else { return }
        _ = url.startAccessingSecurityScopedResource()
        rootURL = url
        if isStale { saveBookmark(for: url) }
        scanLibrary(at: url)
    }

    private func scanLibrary(at url: URL) {
        isLoading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = LibraryScanner.scan(rootURL: url)
            DispatchQueue.main.async {
                self.seasons = result
                self.isLoading = false
            }
        }
    }

    private func saveBookmark(for url: URL) {
        guard let data = try? url.bookmarkData(
            options: bookmarkCreationOptions,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        ) else { return }
        UserDefaults.standard.set(data, forKey: bookmarkKey)
    }

    // Computed to avoid inline #if inside function call arguments
    private var bookmarkCreationOptions: URL.BookmarkCreationOptions {
        #if os(macOS)
        return .withSecurityScope
        #else
        return []
        #endif
    }

    private var bookmarkResolutionOptions: URL.BookmarkResolutionOptions {
        #if os(macOS)
        return .withSecurityScope
        #else
        return []
        #endif
    }
}
