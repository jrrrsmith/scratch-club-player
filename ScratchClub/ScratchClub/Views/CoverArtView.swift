import SwiftUI

struct CoverArtView: View {
    @ObservedObject var album: Album

    var body: some View {
        Group {
            if let image = album.coverArtImage {
                #if os(macOS)
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                #else
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                #endif
            } else {
                ZStack {
                    #if os(macOS)
                    Color(.controlBackgroundColor)
                    #else
                    Color(.secondarySystemBackground)
                    #endif
                    Image(systemName: album.type.icon)
                        .font(.system(size: 32))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
