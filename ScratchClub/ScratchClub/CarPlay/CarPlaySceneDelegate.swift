#if os(iOS)
import CarPlay
import UIKit

class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    var interfaceController: CPInterfaceController?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController
        interfaceController.setRootTemplate(makeRootTemplate(), animated: false, completion: nil)
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
    }

    // MARK: - Templates

    private func makeRootTemplate() -> CPTemplate {
        let browseTemplate = makeBrowseTemplate()
        let nowPlayingTemplate = CPNowPlayingTemplate.shared
        nowPlayingTemplate.tabImage = UIImage(systemName: "play.circle.fill")
        return CPTabBarTemplate(templates: [browseTemplate, nowPlayingTemplate])
    }

    private func makeBrowseTemplate() -> CPListTemplate {
        let seasons = AppEnvironment.shared.library.seasons

        let items: [CPListItem] = seasons.map { season in
            let item = CPListItem(text: season.displayName, detailText: "\(season.volumes.count) volumes")
            item.handler = { [weak self] _, completion in
                self?.showSeason(season)
                completion()
            }
            return item
        }

        let template = CPListTemplate(title: "Scratch Club", sections: [CPListSection(items: items)])
        template.tabImage = UIImage(systemName: "music.note.list")
        return template
    }

    // MARK: - Drill-down navigation

    private func showSeason(_ season: Season) {
        let items: [CPListItem] = season.volumes.map { volume in
            let albumCount = volume.albums.count
            let item = CPListItem(
                text: volume.displayName,
                detailText: "\(albumCount) \(albumCount == 1 ? "album" : "albums")"
            )
            item.handler = { [weak self] _, completion in
                self?.showVolume(volume)
                completion()
            }
            return item
        }
        let template = CPListTemplate(title: season.displayName, sections: [CPListSection(items: items)])
        interfaceController?.pushTemplate(template, animated: true, completion: nil)
    }

    private func showVolume(_ volume: Volume) {
        let items: [CPListItem] = volume.albums.map { album in
            let item = CPListItem(
                text: album.type.displayName,
                detailText: "\(album.tracks.count) tracks"
            )
            item.handler = { [weak self] _, completion in
                self?.showAlbum(album)
                completion()
            }
            return item
        }
        let template = CPListTemplate(title: volume.displayName, sections: [CPListSection(items: items)])
        interfaceController?.pushTemplate(template, animated: true, completion: nil)
    }

    private func showAlbum(_ album: Album) {
        let items: [CPListItem] = album.tracks.map { track in
            let detail = track.bpm.map { "BPM: \(Int($0))" }
            let item = CPListItem(text: track.displayName, detailText: detail)
            item.handler = { [weak self] _, completion in
                AppEnvironment.shared.player.play(track: track, in: album)
                // Switch to the Now Playing tab (index 1)
                if let tabBar = self?.interfaceController?.rootTemplate as? CPTabBarTemplate {
                    tabBar.selectTemplate(at: 1)
                }
                completion()
            }
            return item
        }
        let template = CPListTemplate(title: album.type.displayName, sections: [CPListSection(items: items)])
        interfaceController?.pushTemplate(template, animated: true, completion: nil)
    }
}
#endif
