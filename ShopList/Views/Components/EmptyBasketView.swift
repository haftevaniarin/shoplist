import SwiftUI

struct EmptyBasketView: View {
    var body: some View {
        VStack(spacing: Theme.Space.regular) {
            ShopListLogo().frame(width: 100, height: 100)
                .padding(Theme.Space.regular)
                .background(Theme.category(.produce).fill, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
            Text("Your basket is empty!").font(Theme.Typography.navigation).foregroundStyle(Theme.primary)
            Text("Add something yummy 🍎").font(Theme.Typography.body).foregroundStyle(Theme.secondaryText)
            Text("Type an item or snap a photo of your list.")
                .font(Theme.Typography.detail).foregroundStyle(Theme.secondaryText)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity).padding(.vertical, Theme.Space.large)
    }
}
