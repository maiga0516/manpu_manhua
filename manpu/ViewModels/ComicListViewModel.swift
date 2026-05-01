import SwiftUI

@Observable
final class ComicListViewModel {
    var comics: [Comic] = []
    var isLoading = false
    var currentPage = 0
    var totalPages = 1
    var sortMode: SortMode = .defaultSort
    var lastVisitedPage = 0
    var errorMessage: String?
    var pendingRestoreComicID: String?

    let category: String
    private let client: any APIClientProtocol
    private let keyValueStore: any KeyValueStore
    private let navigationStateStore: NavigationStateStore
    private var storageKey: String { "lastPage_category_\(category)" }
    private var restorationKey: String { "comicList_\(category)" }
    private var activeRequestID = 0
    private var initialPageToLoad: Int?

    init(
        category: String,
        client: any APIClientProtocol = APIClient.shared,
        keyValueStore: any KeyValueStore = AppDependencies.shared.keyValueStore,
        navigationStateStore: NavigationStateStore = .shared
    ) {
        self.category = category
        self.client = client
        self.keyValueStore = keyValueStore
        self.navigationStateStore = navigationStateStore
        self.lastVisitedPage = keyValueStore.integer(forKey: storageKey)

        if let savedState = navigationStateStore.comicListState(for: restorationKey) {
            sortMode = SortMode(rawValue: savedState.sortModeRawValue) ?? .defaultSort
            initialPageToLoad = max(savedState.currentPage, 1)
            pendingRestoreComicID = savedState.anchorComicID
        }
    }

    func loadFirstPage() async {
        guard comics.isEmpty else { return }
        let initialPage = initialPageToLoad ?? max(lastVisitedPage, 1)
        initialPageToLoad = nil
        await loadPage(initialPage)
    }

    func loadPage(_ page: Int) async {
        guard page >= 1 else { return }
        if CuratedCatalog.isCuratedCategory(category) {
            errorMessage = nil
            comics = []
            currentPage = 1
            totalPages = 1
            lastVisitedPage = 1
            saveNavigationState(anchorComicID: nil)
            return
        }
        let requestID = beginRequest()
        let requestedSort = sortMode

        do {
            let response: APIResponse<ComicsData> = try await client.send(
                .comics(category: category, page: page, sort: requestedSort)
            )
            guard requestID == activeRequestID else { return }
            if let data = response.data {
                comics = data.comics.docs
                currentPage = data.comics.page
                totalPages = data.comics.pages
                lastVisitedPage = data.comics.page
                saveNavigationState(anchorComicID: pendingRestoreComicID)
            }
        } catch {
            guard requestID == activeRequestID else { return }
            errorMessage = error.localizedDescription
        }

        finishRequest(requestID)
    }

    func nextPage() async {
        guard currentPage < totalPages else { return }
        lastVisitedPage = currentPage
        await loadPage(currentPage + 1)
    }

    func prevPage() async {
        guard currentPage > 1 else { return }
        lastVisitedPage = currentPage
        await loadPage(currentPage - 1)
    }

    func goToLastVisited() async {
        guard lastVisitedPage > 0, lastVisitedPage <= totalPages else { return }
        await loadPage(lastVisitedPage)
    }

    func changeSort(_ mode: SortMode) async {
        guard mode != sortMode else { return }
        sortMode = mode
        lastVisitedPage = currentPage
        errorMessage = nil
        comics = []
        currentPage = 0
        totalPages = 1
        pendingRestoreComicID = nil
        saveNavigationState(anchorComicID: nil)
        await loadPage(1)
    }

    func persistPage() {
        guard currentPage > 0 else { return }
        keyValueStore.set(currentPage, forKey: storageKey)
        saveNavigationState(anchorComicID: pendingRestoreComicID)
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
        let state = ComicListNavigationState(
            currentPage: max(currentPage, lastVisitedPage),
            sortModeRawValue: sortMode.rawValue,
            anchorComicID: anchorComicID
        )
        navigationStateStore.saveComicListState(state, for: restorationKey)
    }
}
