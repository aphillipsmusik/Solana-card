import Foundation
import SwiftUI

// MARK: - Double Formatting

extension Double {
    func formattedAsCurrency(currencyCode: String = "USD") -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSNumber(value: self)) ?? "$\(String(format: "%.2f", self))"
    }

    func formattedAsPercent(decimals: Int = 1) -> String {
        String(format: "%.\(decimals)f%%", self)
    }

    func formattedAsCompact() -> String {
        if abs(self) >= 1_000_000 {
            return String(format: "$%.1fM", self / 1_000_000)
        } else if abs(self) >= 1_000 {
            return String(format: "$%.1fK", self / 1_000)
        } else {
            return formattedAsCurrency()
        }
    }
}

// MARK: - Color Extensions

extension Color {
    static let solanaGradientStart = Color(red: 0.58, green: 0.27, blue: 0.94)   // #9345F0
    static let solanaGradientEnd   = Color(red: 0.18, green: 0.82, blue: 0.69)   // #2ED1B0
    static let cardBackground      = Color(red: 0.08, green: 0.08, blue: 0.12)
    static let surfaceBackground   = Color(red: 0.11, green: 0.11, blue: 0.16)
    static let primaryText         = Color.white
    static let secondaryText       = Color(white: 0.65)
    static let accentPurple        = Color(red: 0.58, green: 0.27, blue: 0.94)
    static let accentGreen         = Color(red: 0.18, green: 0.82, blue: 0.55)
    static let accentRed           = Color(red: 0.96, green: 0.35, blue: 0.35)
    static let warningOrange       = Color(red: 1.0, green: 0.65, blue: 0.0)

    static let healthyGreen        = Color(red: 0.18, green: 0.82, blue: 0.55)
    static let warningYellow       = Color(red: 1.0, green: 0.80, blue: 0.0)
    static let criticalRed         = Color(red: 0.96, green: 0.35, blue: 0.35)
}

// MARK: - Gradient

extension LinearGradient {
    static var solanaGradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(colors: [.solanaGradientStart, .solanaGradientEnd]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var cardGradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(colors: [
                Color(red: 0.35, green: 0.15, blue: 0.65),
                Color(red: 0.10, green: 0.55, blue: 0.45)
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var darkGradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(colors: [
                Color(red: 0.08, green: 0.08, blue: 0.14),
                Color(red: 0.05, green: 0.05, blue: 0.10)
            ]),
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - View Modifiers

struct GlassModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.surfaceBackground.opacity(0.8))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

extension View {
    func glassCard() -> some View {
        modifier(GlassModifier())
    }
}
