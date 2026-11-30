//
//  CleaningGuideView.swift
//  KeyFreeze
//
//  Short, practical safety tips for cleaning any keyboard.
//

import SwiftUI

struct CleaningGuideView: View {

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                guideCard(
                    icon: "lock.shield.fill",
                    color: .blue,
                    title: "1. Lock Before You Wipe",
                    tips: [
                        "Start Cleaning Mode from the Dashboard or menu bar so accidental key presses are blocked.",
                        "For wireless keyboards, you can also switch the power off for deep cleaning."
                    ]
                )

                guideCard(
                    icon: "wind",
                    color: .teal,
                    title: "2. Remove Loose Dust & Crumbs",
                    tips: [
                        "Tilt the keyboard slightly and use short bursts of compressed air between keys.",
                        "Use a soft, dry brush to sweep out stubborn debris before wiping."
                    ]
                )

                guideCard(
                    icon: "drop.triangle.fill",
                    color: .orange,
                    title: "3. Wipe Safely — Never Spray Directly",
                    tips: [
                        "Lightly dampen a lint-free microfiber cloth with 70% isopropyl alcohol or water.",
                        "Never spray liquid directly onto the keyboard or let moisture pool under keycaps."
                    ]
                )

                guideCard(
                    icon: "laptopcomputer",
                    color: .purple,
                    title: "4. Laptop vs. Mechanical Keyboards",
                    tips: [
                        "MacBook / scissor-switch keyboards: wipe gently and avoid prying off keycaps.",
                        "Mechanical keyboards: use a wire keycap puller if removing caps, and let caps dry completely before reinstalling."
                    ]
                )
            }
            .padding(28)
            .frame(maxWidth: 780)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Cleaning Guide")
    }

    private func guideCard(icon: String, color: Color, title: String, tips: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(color)

            ForEach(tips, id: \.self) { tip in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .foregroundStyle(.secondary)
                    Text(tip)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .card()
    }
}
