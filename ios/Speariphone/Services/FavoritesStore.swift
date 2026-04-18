//
//  FavoritesStore.swift
//  Speariphone
//

import Foundation
import Combine

@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var ids: Set<String>
    private let key = "speariphone.favorites.v1"

    init() {
        let stored = UserDefaults.standard.stringArray(forKey: key) ?? []
        self.ids = Set(stored)
    }

    func isFavorite(_ site: DiveSite) -> Bool { ids.contains(site.id) }

    func toggle(_ site: DiveSite) {
        if ids.contains(site.id) { ids.remove(site.id) }
        else { ids.insert(site.id) }
        persist()
    }

    var favoriteSites: [DiveSite] {
        DiveSites.all.filter { ids.contains($0.id) }
    }

    private func persist() {
        UserDefaults.standard.set(Array(ids), forKey: key)
    }
}
