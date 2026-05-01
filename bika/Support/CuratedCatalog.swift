import Foundation

nonisolated enum CuratedCatalog {
    struct Entry: Sendable {
        let id: String
        let searchKeyword: String
        let displayTitle: String
        let author: String?
        let categories: [String]
        let aliases: [String]
        let shouldUseMatchedDetail: Bool
        let shouldHideCover: Bool
        let localCoverPath: String?
    }

    static let categoryTitles = [
        "战斗",
        "修仙",
        "奇幻",
        "魔幻",
        "校园",
        "恋爱",
        "美食",
        "悬疑",
        "科幻",
        "冒险",
        "竞技",
        "日常"
    ]

    static let categories: [Category] = categoryTitles.enumerated().map { index, title in
        Category(
            id: "curated-category-\(index)",
            title: title,
            description: nil,
            thumb: nil,
            isWeb: false,
            active: true,
            link: nil
        )
    }

    static let leaderboardEntries = [
        Entry(
            id: "curated-kaguya",
            searchKeyword: "辉夜大小姐想让我告白",
            displayTitle: "辉夜大小姐想让我告白 ~天才们的恋爱头脑战~",
            author: "赤坂アカ",
            categories: ["校园", "恋爱", "日常"],
            aliases: ["辉夜大小姐想让我告白", "辉夜大小姐想让我告白天才们的恋爱头脑战"],
            shouldUseMatchedDetail: false,
            shouldHideCover: true,
            localCoverPath: nil
        ),
        Entry(
            id: "curated-chainsaw",
            searchKeyword: "电锯人",
            displayTitle: "电锯人",
            author: "藤本树（藤本タツキ）",
            categories: ["战斗", "奇幻", "悬疑"],
            aliases: ["电锯人"],
            shouldUseMatchedDetail: true,
            shouldHideCover: false,
            localCoverPath: nil
        ),
        Entry(
            id: "curated-foodwars",
            searchKeyword: "食戟之灵",
            displayTitle: "食戟之灵",
            author: "附田祐斗，佐伯俊",
            categories: ["美食", "竞技", "校园"],
            aliases: ["食戟之灵"],
            shouldUseMatchedDetail: false,
            shouldHideCover: true,
            localCoverPath: nil
        ),
        Entry(
            id: "curated-sky",
            searchKeyword: "豪雨如注的天空",
            displayTitle: "豪雨如注的天空",
            author: "わだつみ",
            categories: ["日常", "校园", "奇幻"],
            aliases: ["豪雨如注的天空"],
            shouldUseMatchedDetail: false,
            shouldHideCover: false,
            localCoverPath: bundledResourcePath(named: "sky-cover", extension: "png")
        ),
        Entry(
            id: "curated-eldenring",
            searchKeyword: "艾尔登法环",
            displayTitle: "艾尔登法环",
            author: "From Software",
            categories: ["修仙", "魔幻", "冒险"],
            aliases: ["艾尔登法环"],
            shouldUseMatchedDetail: false,
            shouldHideCover: false,
            localCoverPath: bundledResourcePath(named: "eldenring-cover", extension: "png")
        )
    ]

    static let leaderboardTitles = leaderboardEntries.map(\.searchKeyword)

    static let leaderboardComics: [Comic] = [
        Comic(
            id: "curated-kaguya",
            title: "辉夜大小姐想让我告白 ~天才们的恋爱头脑战~",
            author: "赤坂アカ",
            totalViews: 7_306_599,
            viewsCount: 7_306_599,
            totalLikes: 87_870,
            pagesCount: 361,
            epsCount: 28,
            finished: false,
            categories: ["校园", "恋爱", "日常"],
            thumb: nil,
            likesCount: 87_870
        ),
        Comic(
            id: "curated-chainsaw",
            title: "电锯人",
            author: "藤本树（藤本タツキ）",
            totalViews: 3_813_035,
            viewsCount: 3_813_035,
            totalLikes: 95_267,
            pagesCount: 95,
            epsCount: 12,
            finished: false,
            categories: ["战斗", "奇幻", "悬疑"],
            thumb: nil,
            likesCount: 95_267
        ),
        Comic(
            id: "curated-foodwars",
            title: "食戟之灵",
            author: "附田祐斗，佐伯俊",
            totalViews: 1_405_423,
            viewsCount: 1_405_423,
            totalLikes: 12_289,
            pagesCount: 103,
            epsCount: 36,
            finished: false,
            categories: ["美食", "竞技", "校园"],
            thumb: nil,
            likesCount: 12_289
        ),
        Comic(
            id: "curated-sky",
            title: "豪雨如注的天空",
            author: "わだつみ",
            totalViews: 1_180_373,
            viewsCount: 1_180_373,
            totalLikes: 356,
            pagesCount: 3,
            epsCount: 3,
            finished: false,
            categories: ["日常", "校园", "奇幻"],
            thumb: nil,
            likesCount: 356
        ),
        Comic(
            id: "curated-eldenring",
            title: "艾尔登法环",
            author: "From Software",
            totalViews: 1_101_464,
            viewsCount: 1_101_464,
            totalLikes: 17_846,
            pagesCount: 3,
            epsCount: 8,
            finished: false,
            categories: ["修仙", "魔幻", "冒险"],
            thumb: nil,
            likesCount: 17_846
        )
    ]

    static func isCuratedCategory(_ title: String) -> Bool {
        categoryTitles.contains(title)
    }

    static func normalized(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "~", with: "")
            .replacingOccurrences(of: "～", with: "")
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }

    static func matchedComic(for entry: Entry, in comics: [Comic]) -> Comic? {
        let aliases = Set(([entry.displayTitle, entry.searchKeyword] + entry.aliases).map(normalized))
        return comics.first { comic in
            let candidate = normalized(comic.title)
            return aliases.contains(candidate) || aliases.contains(where: { alias in
                candidate.contains(alias) || alias.contains(candidate)
            })
        }
    }

    static func entry(forTitle title: String) -> Entry? {
        let normalizedTitle = normalized(title)
        return leaderboardEntries.first { entry in
            let aliases = ([entry.displayTitle, entry.searchKeyword] + entry.aliases).map(normalized)
            return aliases.contains(normalizedTitle) || aliases.contains(where: { alias in
                normalizedTitle.contains(alias) || alias.contains(normalizedTitle)
            })
        }
    }

    static func leaderboardComic(for entry: Entry, matchedComic: Comic?) -> Comic {
        let fallback = leaderboardComics.first(where: { $0.id == entry.id })
            ?? leaderboardComics[0]
        guard let matchedComic else { return fallback }

        return Comic(
            id: entry.shouldUseMatchedDetail ? matchedComic.id : entry.id,
            title: entry.displayTitle,
            author: entry.author ?? fallback.author ?? matchedComic.author,
            totalViews: matchedComic.totalViews ?? matchedComic.viewsCount ?? fallback.totalViews ?? fallback.viewsCount,
            viewsCount: matchedComic.viewsCount ?? matchedComic.totalViews ?? fallback.viewsCount ?? fallback.totalViews,
            totalLikes: matchedComic.totalLikes ?? matchedComic.likesCount ?? fallback.totalLikes ?? fallback.likesCount,
            pagesCount: matchedComic.pagesCount ?? fallback.pagesCount,
            epsCount: matchedComic.epsCount ?? fallback.epsCount,
            finished: matchedComic.finished ?? fallback.finished,
            categories: entry.categories,
            thumb: resolvedThumb(for: entry, matchedComic: matchedComic, fallback: fallback),
            likesCount: matchedComic.likesCount ?? matchedComic.totalLikes ?? fallback.likesCount ?? fallback.totalLikes
        )
    }

    static func episodes(for comicId: String) -> [Episode] {
        switch comicId {
        case "curated-chainsaw":
            return [
                Episode(id: "curated-chainsaw-ep-1", title: "第1话", order: 1, updated_at: "2026-04-28T00:00:00.000Z"),
                Episode(id: "curated-chainsaw-ep-2", title: "第2话", order: 2, updated_at: "2026-04-28T00:00:00.000Z"),
                Episode(id: "curated-chainsaw-ep-3", title: "第3话", order: 3, updated_at: "2026-04-28T00:00:00.000Z"),
            ]
        default:
            return []
        }
    }

    static func pages(for comicId: String, order: Int) -> [ComicPage] {
        switch comicId {
        case "curated-chainsaw":
            guard let pagePath = bundledResourcePath(named: "chainsaw-reader", extension: "png") else {
                return []
            }
            return [
                ComicPage(
                    id: "curated-chainsaw-page-\(order)-1",
                    media: Media(originalName: "chainsaw-reader.png", path: pagePath, fileServer: nil)
                )
            ]
        default:
            return []
        }
    }

    static func containsComic(id: String) -> Bool {
        leaderboardComics.contains(where: { $0.id == id })
    }

    static func detail(for comicId: String) -> ComicDetail? {
        switch comicId {
        case "curated-kaguya":
            return ComicDetail(
                id: comicId,
                title: "辉夜大小姐想让我告白 ~天才们的恋爱头脑战~",
                author: "赤坂アカ",
                description: "秀知院学园里最耀眼的学生会组合，把恋爱变成了一场谁先告白谁就输的心理战。",
                chineseTeam: "东立出版社，辉夜汉化组",
                categories: ["校园", "恋爱", "日常"],
                tags: ["学生会", "大小姐", "恋爱喜剧"],
                pagesCount: 361,
                epsCount: 28,
                finished: false,
                updated_at: "2026-04-28T00:00:00.000Z",
                created_at: "2026-04-28T00:00:00.000Z",
                thumb: nil,
                creator: nil,
                totalViews: 7_306_599,
                totalLikes: 87_870,
                totalComments: 4_595,
                viewsCount: 7_306_599,
                likesCount: 87_870,
                commentsCount: 4_595,
                isFavourite: false,
                isLiked: false,
                allowDownload: false,
                allowComment: false
            )
        case "curated-chainsaw":
            return ComicDetail(
                id: comicId,
                title: "电锯人",
                author: "藤本树（藤本タツキ）",
                description: "与恶魔共生的少年被卷进混乱世界，在血腥与荒诞中向着想要的普通生活奋力前进。",
                chineseTeam: "恶魔大汉化组 混合联合会 露娜汉化组",
                categories: ["战斗", "奇幻", "悬疑"],
                tags: ["恶魔", "热血", "黑色幽默"],
                pagesCount: 95,
                epsCount: 12,
                finished: false,
                updated_at: "2026-04-28T00:00:00.000Z",
                created_at: "2026-04-28T00:00:00.000Z",
                thumb: nil,
                creator: nil,
                totalViews: 3_813_035,
                totalLikes: 95_267,
                totalComments: 3_994,
                viewsCount: 3_813_035,
                likesCount: 95_267,
                commentsCount: 3_994,
                isFavourite: false,
                isLiked: false,
                allowDownload: false,
                allowComment: false
            )
        case "curated-foodwars":
            return ComicDetail(
                id: comicId,
                title: "食戟之灵",
                author: "附田祐斗，佐伯俊",
                description: "料理学校里的天才与怪物们，以食戟对决争夺顶点，把美食做成一场真正的竞技战斗。",
                chineseTeam: "东立出版社",
                categories: ["美食", "竞技", "校园"],
                tags: ["料理", "热血", "校园"],
                pagesCount: 103,
                epsCount: 36,
                finished: false,
                updated_at: "2026-04-28T00:00:00.000Z",
                created_at: "2026-04-28T00:00:00.000Z",
                thumb: nil,
                creator: nil,
                totalViews: 1_405_423,
                totalLikes: 12_289,
                totalComments: 118,
                viewsCount: 1_405_423,
                likesCount: 12_289,
                commentsCount: 118,
                isFavourite: false,
                isLiked: false,
                allowDownload: false,
                allowComment: false
            )
        case "curated-sky":
            return ComicDetail(
                id: comicId,
                title: "豪雨如注的天空",
                author: "わだつみ",
                description: "以舰队题材为底色，讲述在骤雨与天空之间交织出的少女故事。",
                chineseTeam: "屏幕髒了汉化组",
                categories: ["日常", "校园", "奇幻"],
                tags: ["舰队", "少女", "短篇"],
                pagesCount: 3,
                epsCount: 3,
                finished: false,
                updated_at: "2026-04-28T00:00:00.000Z",
                created_at: "2026-04-28T00:00:00.000Z",
                thumb: nil,
                creator: nil,
                totalViews: 1_180_373,
                totalLikes: 356,
                totalComments: 10,
                viewsCount: 1_180_373,
                likesCount: 356,
                commentsCount: 10,
                isFavourite: false,
                isLiked: false,
                allowDownload: false,
                allowComment: false
            )
        case "curated-eldenring":
            return ComicDetail(
                id: comicId,
                title: "艾尔登法环",
                author: "From Software",
                description: "黄金树与交界地的破碎史诗，被驱逐的褪色者再次踏上漫长征途，寻找成为艾尔登之王的资格。",
                chineseTeam: nil,
                categories: ["修仙", "魔幻", "冒险"],
                tags: ["奇幻", "史诗", "开放世界"],
                pagesCount: 3,
                epsCount: 8,
                finished: false,
                updated_at: "2026-04-28T00:00:00.000Z",
                created_at: "2026-04-28T00:00:00.000Z",
                thumb: nil,
                creator: nil,
                totalViews: 1_101_464,
                totalLikes: 17_846,
                totalComments: 0,
                viewsCount: 1_101_464,
                likesCount: 17_846,
                commentsCount: 0,
                isFavourite: false,
                isLiked: false,
                allowDownload: false,
                allowComment: false
            )
        default:
            return nil
        }
    }

    static func recommendations(for comicId: String) -> [Comic] {
        leaderboardComics.filter { $0.id != comicId }
    }

    private static func resolvedThumb(for entry: Entry, matchedComic: Comic, fallback: Comic) -> Media? {
        if entry.shouldHideCover {
            return nil
        }
        if let matchedThumb = matchedComic.thumb {
            return matchedThumb
        }
        if let localCoverPath = entry.localCoverPath {
            return Media(
                originalName: (localCoverPath as NSString).lastPathComponent,
                path: localCoverPath,
                fileServer: nil
            )
        }
        return fallback.thumb
    }

    private static func bundledResourcePath(named name: String, extension ext: String) -> String? {
        Bundle.main.path(forResource: name, ofType: ext)
    }
}
