import SwiftUI

struct FavouritesView: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text("暂无收藏")
            .foregroundStyle(Color.secondaryText(for: colorScheme))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.mainBg(for: colorScheme))
            .navigationTitle("我的收藏")
            .navigationBarTitleDisplayMode(.inline)
    }
}
