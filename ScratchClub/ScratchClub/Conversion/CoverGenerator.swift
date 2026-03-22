#if os(iOS)
import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

@MainActor
class CoverGenerator: ObservableObject {
    @Published var isGenerating = false
    @Published var progress: Double = 0
    @Published var completedCount = 0
    @Published var totalCount = 0

    // Hue shifts in radians per season (Core Image uses radians)
    private let hueShifts: [Int: Float] = [
        1:  0,
        2: -1.83,   // ~-105°
        3:  2.53    // ~+145°
    ]

    func generate(for volumes: [Volume]) async {
        let albums = volumes.flatMap { $0.albums }
        totalCount = albums.count
        completedCount = 0
        progress = 0
        isGenerating = true

        for album in albums {
            await generateCover(for: album)
            completedCount += 1
            progress = Double(completedCount) / Double(totalCount)
        }

        isGenerating = false
    }

    private func generateCover(for album: Album) async {
        guard let logo = UIImage(named: "ScratchClubLogo") else { return }

        let season = seasonFor(album: album)
        let hueShift = hueShifts[season] ?? 0
        let size = CGSize(width: 1000, height: 1000)

        let image = await Task.detached(priority: .utility) {
            let renderer = UIGraphicsImageRenderer(size: size)
            return renderer.image { ctx in
                // Black background
                UIColor.black.setFill()
                ctx.fill(CGRect(origin: .zero, size: size))

                // Hue-shifted logo
                let shiftedLogo = Self.shiftHue(of: logo, by: hueShift) ?? logo
                let padding: CGFloat = 60
                let maxLogoSize = size.width - padding * 2
                let logoSize = Self.aspectFit(shiftedLogo.size, into: CGSize(width: maxLogoSize, height: maxLogoSize))
                let logoX = (size.width - logoSize.width) / 2
                let logoY = (size.height - logoSize.height) / 2 - 40
                shiftedLogo.draw(in: CGRect(origin: CGPoint(x: logoX, y: logoY), size: logoSize))

                // Text
                let volumeText = "Season \(season)  ·  Vol \(Self.volumeNumberFor(album: album))"
                let typeText = album.type.displayName

                let volAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 44, weight: .bold),
                    .foregroundColor: UIColor.white
                ]
                let typeAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 32, weight: .regular),
                    .foregroundColor: UIColor.lightGray
                ]

                let volSize = (volumeText as NSString).size(withAttributes: volAttrs)
                let typeSize = (typeText as NSString).size(withAttributes: typeAttrs)

                let textY = logoY + logoSize.height + 20
                let volX = (size.width - volSize.width) / 2
                (volumeText as NSString).draw(at: CGPoint(x: volX, y: textY), withAttributes: volAttrs)

                let typeX = (size.width - typeSize.width) / 2
                (typeText as NSString).draw(at: CGPoint(x: typeX, y: textY + volSize.height + 8), withAttributes: typeAttrs)
            }
        }.value

        guard let jpeg = image.jpegData(compressionQuality: 0.92) else { return }
        try? jpeg.write(to: album.coverArtURL)

        // Reload the in-memory cover art
        if let reloaded = UIImage(data: jpeg) {
            album.coverArtImage = reloaded
        }
    }

    // MARK: - Helpers

    private static func shiftHue(of image: UIImage, by radians: Float) -> UIImage? {
        guard radians != 0,
              let cgImage = image.cgImage else { return image }
        let ciImage = CIImage(cgImage: cgImage)
        let filter = CIFilter.hueAdjust()
        filter.inputImage = ciImage
        filter.angle = radians
        guard let output = filter.outputImage else { return image }
        let context = CIContext()
        guard let result = context.createCGImage(output, from: output.extent) else { return image }
        return UIImage(cgImage: result, scale: image.scale, orientation: image.imageOrientation)
    }

    private static func aspectFit(_ size: CGSize, into bounds: CGSize) -> CGSize {
        let scale = min(bounds.width / size.width, bounds.height / size.height)
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    private func seasonFor(album: Album) -> Int {
        FolderNameParser.parseVolume(from: album.folderURL.deletingLastPathComponent().lastPathComponent)?.season ?? 1
    }

    private static func volumeNumberFor(album: Album) -> Int {
        FolderNameParser.parseVolume(from: album.folderURL.deletingLastPathComponent().lastPathComponent)?.volume ?? 0
    }
}
#endif
