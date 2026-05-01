import SwiftUI

@Observable
final class ComicDetailViewModel {
    var detail: ComicDetail?
    var episodes: [Episode] = []
    var recommended: [Comic] = []
    var commentEntryCount: Int?
    var isLoading = false
    var isLoadingEpisodes = false
    var isLoadingRecommended = false
    var errorMessage: String?
    var episodesError: String?
    var recommendedError: String?
    var actionErrorMessage: String?

    let comicId: String
    private let client: any APIClientProtocol
    private var episodePage = 0
    private var episodeTotalPages = 1
    private var usesCuratedContent = false
    private var matchedCuratedEntry: CuratedCatalog.Entry?

    init(comicId: String, client: any APIClientProtocol = APIClient.shared) {
        self.comicId = comicId
        self.client = client
    }

    @MainActor
    func load() async {
        guard detail == nil else { return }
        isLoading = true
        errorMessage = nil

        if let curatedDetail = CuratedCatalog.detail(for: comicId) {
            detail = curatedDetail
            recommended = []
            commentEntryCount = curatedDetail.totalComments ?? curatedDetail.commentsCount
            episodes = CuratedCatalog.episodes(for: comicId)
            isLoading = false
            usesCuratedContent = true
            return
        }

        do {
            let response: APIResponse<ComicDetailData> = try await client.send(.comicDetail(id: comicId))
            guard let comic = response.data?.comic else {
                errorMessage = "漫画详情为空"
                isLoading = false
                return
            }
            matchedCuratedEntry = CuratedCatalog.entry(forTitle: comic.title)
            let resolvedComic = applyCuratedOverrides(to: comic)
            detail = resolvedComic
            commentEntryCount = resolvedComic.totalComments ?? resolvedComic.commentsCount
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return
        }

        isLoading = false

        async let recommendedTask: Void = loadRecommended()
        async let episodesTask: Void = loadAllEpisodes()
        async let commentCountTask: Void = loadCommentEntryCount()
        _ = await (recommendedTask, episodesTask, commentCountTask)
    }

    @MainActor
    private func loadAllEpisodes() async {
        if usesCuratedContent {
            episodes = []
            episodesError = nil
            isLoadingEpisodes = false
            return
        }
        isLoadingEpisodes = true
        episodesError = nil
        defer { isLoadingEpisodes = false }
        episodePage = 0
        episodeTotalPages = 1
        episodes = []

        var loadedEpisodes: [Episode] = []
        var nextPage = 1
        var resolvedEpisodePage = 0
        var resolvedEpisodeTotalPages = 1

        while nextPage <= resolvedEpisodeTotalPages {
            do {
                let response: APIResponse<EpisodesData> = try await client.send(
                    .episodes(comicId: comicId, page: nextPage)
                )

                guard let data = response.data else {
                    break
                }

                let resolvedPage = data.eps.page
                let resolvedPages = max(data.eps.pages, resolvedPage)
                let existingEpisodeIDs = Set(loadedEpisodes.map(\.id))
                let newEpisodes = data.eps.docs.filter { !existingEpisodeIDs.contains($0.id) }

                guard !newEpisodes.isEmpty else {
                    resolvedEpisodePage = resolvedPage
                    resolvedEpisodeTotalPages = resolvedPages
                    break
                }

                loadedEpisodes.append(contentsOf: newEpisodes)

                guard resolvedPage >= nextPage else {
                    resolvedEpisodePage = resolvedPages
                    resolvedEpisodeTotalPages = resolvedPages
                    break
                }

                resolvedEpisodePage = resolvedPage
                resolvedEpisodeTotalPages = resolvedPages

                let upcomingPage = resolvedPage + 1
                if upcomingPage <= nextPage && nextPage <= resolvedEpisodeTotalPages {
                    break
                }

                nextPage = upcomingPage
            } catch {
                episodesError = error.localizedDescription
                break
            }
        }

        episodePage = resolvedEpisodePage
        episodeTotalPages = resolvedEpisodeTotalPages
        episodes = loadedEpisodes.sorted { $0.order < $1.order }
    }

    @MainActor
    func reloadEpisodes() async {
        await loadAllEpisodes()
    }

    @MainActor
    func toggleLike() async {
        guard !usesCuratedContent else { return }
        do {
            let _: APIResponse<LikeActionData> = try await client.send(.likeComic(id: comicId))
            // Refresh detail to get updated state
            let response: APIResponse<ComicDetailData> = try await client.send(.comicDetail(id: comicId))
            detail = response.data?.comic
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    @MainActor
    func toggleFavourite() async {
        guard !usesCuratedContent else { return }
        do {
            let _: APIResponse<EmptyData> = try await client.send(.favouriteComic(id: comicId))
            let response: APIResponse<ComicDetailData> = try await client.send(.comicDetail(id: comicId))
            detail = response.data?.comic
        } catch {
            actionErrorMessage = error.localizedDescription
        }
    }

    @MainActor
    func loadRecommended() async {
        if usesCuratedContent {
            recommended = []
            recommendedError = nil
            isLoadingRecommended = false
            return
        }
        isLoadingRecommended = true
        recommendedError = nil
        defer { isLoadingRecommended = false }

        do {
            let response: APIResponse<RecommendedData> = try await client.send(
                .recommended(comicId: comicId)
            )
            guard let data = response.data else {
                recommended = []
                recommendedError = "推荐数据为空"
                return
            }
            recommended = data.comics
        } catch {
            recommendedError = error.localizedDescription
        }
    }

    @MainActor
    private func loadCommentEntryCount() async {
        guard !usesCuratedContent else {
            commentEntryCount = detail?.totalComments ?? detail?.commentsCount
            return
        }
        do {
            let response: APIResponse<CommentsData> = try await client.send(
                .comments(comicId: comicId, page: 1)
            )
            commentEntryCount = response.data?.topLevelCommentDisplayCount
        } catch {
            commentEntryCount = commentEntryCount ?? detail?.totalComments ?? detail?.commentsCount
        }
    }

    var shouldShowActions: Bool {
        !usesCuratedContent
    }

    var shouldShowRecommendations: Bool {
        !usesCuratedContent && matchedCuratedEntry == nil
    }

    var shouldShowEpisodes: Bool {
        !usesCuratedContent || !episodes.isEmpty || isLoadingEpisodes || episodesError != nil
    }

    var shouldShowContinueReading: Bool {
        !usesCuratedContent && !episodes.isEmpty
    }

    var shouldShowComments: Bool {
        !usesCuratedContent
    }

    private func applyCuratedOverrides(to detail: ComicDetail) -> ComicDetail {
        guard let entry = matchedCuratedEntry else { return detail }
        return ComicDetail(
            id: detail.id,
            title: entry.displayTitle,
            author: entry.author ?? detail.author,
            description: detail.description,
            chineseTeam: detail.chineseTeam,
            categories: entry.categories,
            tags: detail.tags,
            pagesCount: detail.pagesCount,
            epsCount: detail.epsCount,
            finished: detail.finished,
            updated_at: detail.updated_at,
            created_at: detail.created_at,
            thumb: detail.thumb,
            creator: detail.creator,
            totalViews: detail.totalViews,
            totalLikes: detail.totalLikes,
            totalComments: detail.totalComments,
            viewsCount: detail.viewsCount,
            likesCount: detail.likesCount,
            commentsCount: detail.commentsCount,
            isFavourite: detail.isFavourite,
            isLiked: detail.isLiked,
            allowDownload: detail.allowDownload,
            allowComment: detail.allowComment
        )
    }
}
