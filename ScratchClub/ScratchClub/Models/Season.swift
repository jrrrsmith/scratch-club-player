import Foundation

class Season: ObservableObject, Identifiable {
    let id: UUID
    let number: Int
    let volumes: [Volume]

    init(number: Int, volumes: [Volume]) {
        self.id = UUID()
        self.number = number
        self.volumes = volumes
    }

    var displayName: String { "Season \(number)" }
}
