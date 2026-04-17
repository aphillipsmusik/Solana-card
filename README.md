# SolanaCard

A crypto-backed credit card iOS app that uses Solana and SPL tokens as collateral to determine a dynamic credit limit.

---

## Overview

SolanaCard lets users connect their Solana wallet and instantly unlock a virtual Visa credit card. The credit limit is calculated in real-time based on the USD value of tokens held in the wallet, with each asset class assigned a risk-adjusted loan-to-value (LTV) rate. As the portfolio grows, so does the credit line.

---

## Features

- **Wallet Connect** — Connect via Phantom, Solflare, or Backpack deep links, or enter an address manually
- **Live Portfolio Valuation** — Queries Solana JSON-RPC for SOL and SPL token balances; prices sourced from CoinGecko
- **Dynamic Credit Limits** — Credit line updates automatically as token prices change (30-second refresh)
- **Risk-Tiered LTV Engine** — Each asset class has a loan-to-value rate reflecting its price volatility
- **Virtual Visa Card** — Flip animation, Face ID gate before revealing full PAN/CVV, one-tap copy
- **Collateral Manager** — Lock and unlock individual token positions with a slider UI; per-position health status and liquidation warnings
- **Transaction History** — Grouped by date, searchable, filterable by category
- **Keychain Security** — PAN and CVV stored with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`
- **Dark-mode native UI** — Solana-gradient design system built entirely in SwiftUI

---

## Collateral & Credit Limit

The credit limit is the sum of each token's USD value multiplied by its LTV rate, capped at **$50,000**.

| Asset | LTV Rate | Notes |
|---|---|---|
| USDC / USDT / DAI | 90% | Stablecoins |
| ETH / BTC / WBTC | 65% | Blue-chip crypto |
| SOL | 55% | Native Solana token |
| mSOL / stSOL | 50% | Liquid staking tokens |
| RAY / JUP / ORCA | 35% | DeFi tokens |
| BONK / WIF / POPCAT | 20% | Meme tokens |
| Other altcoins | 30% | Default |

### APR

APR is determined by how well the credit line is overcollateralized:

| Collateral Ratio | APR |
|---|---|
| ≥ 200% | 8.99% |
| 175–200% | 10.99% |
| 150–175% | 12.99% |
| 125–150% | 14.99% |
| < 125% | 17.99% |

Liquidation is triggered when the current LTV ratio reaches the asset's liquidation threshold (65–95% depending on asset class).

---

## Tech Stack

| Component | Technology |
|---|---|
| UI Framework | SwiftUI |
| Architecture | MVVM + `@MainActor` ViewModels |
| Async | Swift Concurrency (`async/await`) |
| Blockchain | Solana JSON-RPC (mainnet-beta) |
| Prices | CoinGecko public API |
| Wallet Connect | Phantom / Solflare / Backpack deep links |
| Secure Storage | iOS Keychain Services |
| Biometrics | LocalAuthentication (Face ID / Touch ID) |
| Minimum iOS | 17.0 |

---

## Project Structure

```
SolanaCard/
├── SolanaCard.xcodeproj/
├── SolanaCard/
│   ├── SolanaCardApp.swift          # @main entry point
│   ├── ContentView.swift            # Root navigation + onboarding flow
│   ├── Info.plist
│   ├── Assets.xcassets/
│   ├── Models/
│   │   ├── Wallet.swift             # Wallet, WalletBalance, TokenBalance
│   │   ├── CreditCard.swift         # CreditCard model + generation
│   │   ├── CollateralPosition.swift # Collateral position + health logic
│   │   ├── Transaction.swift        # Transaction model + mock data
│   │   └── Extensions.swift        # Color, LinearGradient, Double formatting
│   ├── Services/
│   │   ├── CreditEngine.swift       # LTV rates, credit limit, APR, health score
│   │   ├── SolanaRPCService.swift   # Solana JSON-RPC (balance + token accounts)
│   │   ├── PriceService.swift       # CoinGecko price feed with 60s cache
│   │   ├── WalletConnectService.swift # Deep link + manual wallet connection
│   │   └── KeychainService.swift    # Secure PAN/CVV storage
│   ├── ViewModels/
│   │   ├── DashboardViewModel.swift # Balance fetch, card lifecycle, collateral
│   │   └── OnboardingViewModel.swift # Onboarding flow state
│   └── Views/
│       ├── Onboarding/
│       │   ├── WelcomeView.swift
│       │   └── WalletConnectView.swift
│       ├── Dashboard/
│       │   ├── DashboardView.swift
│       │   ├── CardDetailView.swift
│       │   └── SettingsView.swift
│       ├── Collateral/
│       │   └── CollateralManagerView.swift
│       ├── Transactions/
│       │   └── TransactionHistoryView.swift
│       └── Components/
│           ├── GradientCardView.swift  # Animated flip credit card
│           └── StatBadge.swift         # Health meter, utilization bar, warnings
└── SolanaCardTests/
    └── SolanaCardTests.swift        # Unit tests for CreditEngine + core models
```

---

## Getting Started

### Requirements

- Xcode 15 or later
- iOS 17.0+ simulator or device
- macOS Ventura or later

### Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/aphillipsmusik/Solana-card.git
   cd Solana-card/SolanaCard
   ```

2. Open the project in Xcode:
   ```bash
   open SolanaCard.xcodeproj
   ```

3. Select a simulator (iPhone 15 or later recommended) and press **Run** (`⌘R`).

No third-party dependencies — the project uses only Apple frameworks and public REST APIs.

### Demo Mode

If the device has no network access or the entered wallet address has no balance, the app automatically loads demo data so all screens remain interactive.

---

## Deep Link Scheme

The app registers the `solanacard://` URL scheme for wallet callback handling:

```
solanacard://wallet/connect?public_key=<ADDRESS>
```

Wallet apps (Phantom, Solflare, Backpack) redirect back to this URL after the user approves the connection.

---

## Security Notes

- Card PAN and CVV are stored exclusively in the iOS Keychain with the `WhenUnlockedThisDeviceOnly` accessibility class — they are never written to disk in plaintext or logged.
- Full card details (PAN, CVV) require biometric authentication (Face ID / Touch ID) to reveal in the UI.
- The app does not store or transmit private keys at any point; wallet connections are read-only (balance queries only).
- ATS (App Transport Security) is enabled; only `api.mainnet-beta.solana.com` and `api.coingecko.com` are listed as exceptions for explicit HTTPS enforcement.

---

## Running Tests

```bash
xcodebuild test \
  -project SolanaCard.xcodeproj \
  -scheme SolanaCard \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

Tests cover: LTV rates, credit limit calculation (including $50K cap), APR tier logic, health scoring, virtual card PAN generation, Solana address validation, and collateral position math.

---

## License

See [LICENSE](../LICENSE).
