import Foundation

struct GurbaniAng: Identifiable, Hashable {
    let number: Int
    let lines: [GurbaniLine]
    var id: Int { number }
}

