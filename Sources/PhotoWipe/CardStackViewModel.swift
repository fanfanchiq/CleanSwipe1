import Photos
import SwiftUI

final class CardStackViewModel: ObservableObject {
    @Published var deck: [AssetCard] = []
    @Published var kept: [AssetCard] = []
    @Published var toDelete: [AssetCard] = []

    @Published var currentMonth: Int = Calendar.current.component(.month, from: Date())
    @Published var currentYear: Int = Calendar.current.component(.year, from: Date())
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let fetcher = PhotoFetcher()

    func load() {
        isLoading = true
        errorMessage = nil
        DispatchQueue.global(qos: .userInitiated).async {
            let items = self.fetcher.fetchAssets(month: self.currentMonth, year: self.currentYear)
            DispatchQueue.main.async {
                self.deck = items
                self.kept = []
                self.toDelete = []
                self.isLoading = false
            }
        }
    }

    var totalCount: Int { deck.count + kept.count + toDelete.count }
    var processedCount: Int { kept.count + toDelete.count }

    func swipe(_ card: AssetCard, keep: Bool) {
        guard let idx = deck.firstIndex(of: card) else { return }
        let removed = deck.remove(at: idx)
        if keep { kept.append(removed) } else { toDelete.append(removed) }
    }

    func undoLast() {
        if let last = kept.popLast() { deck.insert(last, at: 0); return }
        if let last = toDelete.popLast() { deck.insert(last, at: 0) }
    }

    func confirmDeletion(completion: @escaping (Bool, String?) -> Void) {
        let assets = toDelete.map { $0.asset }
        guard !assets.isEmpty else { completion(true, nil); return }
        fetcher.deleteAssets(assets) { ok, err in
            DispatchQueue.main.async {
                if ok {
                    self.toDelete.removeAll()
                    completion(true, nil)
                } else {
                    completion(false, err?.localizedDescription ?? "Неизвестная ошибка")
                }
            }
        }
    }
}
