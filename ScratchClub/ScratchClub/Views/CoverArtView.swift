import SwiftUI

struct CoverArtView: View {
    @ObservedObject var album: Album

    var body: some View {
        Group {
            if let image = album.coverArtImage {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    Color(.controlBackgroundColor)
                    Image(systemName: album.type.icon)
                        .font(.system(size: 32))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
