import SwiftUI

@Observable
final class LeaderboardViewModel {
    var comics: [Comic] = []
    var isLoading = false
    var selectedType: LeaderboardType = .hour24
    var errorMessage: String?
    var pendingRestoreComicID: String?

    private let client: any APIClientProtocol
    private let navigationStateStore: NavigationStateStore
    private var activeRequestID = 0

    init(
        client: any APIClientProtocol = APIClient.shared,
        navigationStateStore: NavigationStateStore = .shared
    ) {
        self.client = client
        self.navigationStateStore = navigationStateStore

        if let savedState = navigationStateStore.loadLeaderboardState() {
            selectedType = LeaderboardType(rawValue: savedState.selectedTypeRawValue) ?? .hour24
            pendingRestoreComicID = savedState.anchorComicID
        }
    }

    func loadIfNeeded() async {
        guard comics.isEmpty else { return }
        await load()
    }

    func load() async {
        let requestID = beginRequest()
        errorMessage = nil

        let client = self.client
        let resolvedComics = await withTaskGroup(of: (Int, Comic?).self, returning: [Comic].self) { group in
            for (index, entry) in CuratedCatalog.leaderboardEntries.enumerated() {
                group.addTask {
                    do {
                        let response: APIResponse<ComicsData> = try await client.send(
                            .search(keyword: entry.searchKeyword, page: 1, sort: .defaultSort)
                        )
                        let docs = response.data?.comics.docs ?? []
                        return (index, CuratedCatalog.matchedComic(for: entry, in: docs))
                    } catch {
                        return (index, nil)
                    }
                }
            }

            var ordered = Array<Comic?>(repeating: nil, count: CuratedCatalog.leaderboardEntries.count)
            for await (index, comic) in group {
                ordered[index] = comic
            }

            return ordered.enumerated().map { index, comic in
                CuratedCatalog.leaderboardComic(
                    for: CuratedCatalog.leaderboardEntries[index],
                    matchedComic: comic
                )
            }
        }

        guard requestID == activeRequestID else { return }
        comics = resolvedComics
        saveNavigationState(anchorComicID: pendingRestoreComicID)

        finishRequest(requestID)
    }

    func switchType(_ type: LeaderboardType) async {
        guard type != selectedType else { return }
        selectedType = type
        comics = []
        errorMessage = nil
        pendingRestoreComicID = nil
        saveNavigationState(anchorComicID: nil)
        await load()
    }

    func rememberNavigationAnchor(comicID: String) {
        pendingRestoreComicID = comicID
        saveNavigationState(anchorComicID: comicID)
    }

    func consumePendingRestoreComicID() {
        pendingRestoreComicID = nil
        saveNavigationState(anchorComicID: nil)
    }

    private func beginRequest() -> Int {
        activeRequestID += 1
        isLoading = true
        return activeRequestID
    }

    private func finishRequest(_ requestID: Int) {
        guard requestID == activeRequestID else { return }
        isLoading = false
    }

    private func saveNavigationState(anchorComicID: String?) {
        let state = LeaderboardNavigationState(
            selectedTypeRawValue: selectedType.rawValue,
            anchorComicID: anchorComicID
        )
        navigationStateStore.saveLeaderboardState(state)
    }
}
