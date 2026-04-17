import SwiftUI

@main
struct SolanaCardApp: App {
    @StateObject private var walletService = WalletConnectService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(walletService)
                .preferredColorScheme(.dark)
        }
    }
}
