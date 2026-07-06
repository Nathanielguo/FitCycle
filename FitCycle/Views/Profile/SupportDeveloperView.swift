import SwiftUI
import StoreKit

struct SupportDeveloperView: View {
    @Environment(StoreService.self) private var store

    @State private var isPurchasing = false
    @State private var purchaseError: String?
    @State private var showThanks = false

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.sectionSpacing) {
                // Header
                VStack(spacing: 12) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(Color("MilestoneColor"))

                    Text(FitCycleLocalization.string("FitCycle 完全免费"))
                        .font(.title2.bold())

                    Text(FitCycleLocalization.string("如果这次减脂之旅对你有所帮助，可以选择支持开发者。你的每一份鼓励都让这个 App 变得更好。"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }
                .padding(.top, 12)

                // Product list
                if store.isLoading {
                    ProgressView(FitCycleLocalization.string("加载中…"))
                        .padding(.vertical, 40)
                } else if store.products.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "wifi.slash")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        Text(FitCycleLocalization.string("暂时无法加载商品，请稍后再试"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 40)
                } else {
                    VStack(spacing: 12) {
                        ForEach(store.products) { product in
                            ProductCard(product: product, isPurchasing: isPurchasing) {
                                await buy(product)
                            }
                        }
                    }
                }

                // Thanks overlay / success message
                if showThanks {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color("IntakeColor"))
                        Text(FitCycleLocalization.string("非常感谢你的支持！"))
                            .font(.subheadline.weight(.medium))
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color("IntakeColor").opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
                }

                if let err = purchaseError {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Text(FitCycleLocalization.string("所有打赏均为消耗型一次性购买，不提供任何额外功能。感谢理解与支持。"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("支持开发者"))
        .navigationBarTitleDisplayMode(.large)
        .task { await store.loadProducts() }
    }

    private func buy(_ product: Product) async {
        isPurchasing = true
        purchaseError = nil
        defer { isPurchasing = false }
        do {
            let success = try await store.purchase(product)
            if success {
                withAnimation { showThanks = true }
            }
        } catch {
            purchaseError = String(format: FitCycleLocalization.string("购买失败：%@"), error.localizedDescription)
        }
    }
}

// MARK: - Product card

private struct ProductCard: View {
    let product: Product
    let isPurchasing: Bool
    let onBuy: () async -> Void

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(product.displayName)
                    .font(.body.weight(.medium))
                if !product.description.isEmpty {
                    Text(product.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button {
                Task { await onBuy() }
            } label: {
                Text(product.displayPrice)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color("MilestoneColor"))
                    .clipShape(Capsule())
            }
            .disabled(isPurchasing)
        }
        .padding(FitCycleLayout.compactCardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
    }
}
