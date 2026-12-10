//
//  ViceCityGradientModifier.swift
//  GTA 6 Outfit Creator
//
//  A neon-sunset gradient (deep purple → magenta → hot pink → orange)
//  that can be applied as a background or as a fill for text and icons.
//
//  Usage:
//      SomeView().viceCityGradient()                         // full-screen background
//      Text("Outfits").viceCityGradient(.foreground)         // gradient-filled text
//      Card().viceCityGradient(ignoresSafeArea: false)       // background inside bounds only
//

import SwiftUI

/// The colors and gradients, usable on their own (e.g. `.tint(ViceCityGradient.horizontal)`).
enum ViceCityGradient {
    static let colors: [Color] = [
        Color(red: 0.17, green: 0.06, blue: 0.33),  // deep purple  #2B1055
        Color(red: 0.84, green: 0.23, blue: 0.62),  // magenta      #D53A9D
        Color(red: 1.00, green: 0.43, blue: 0.78),  // hot pink     #FF6EC7
        Color(red: 1.00, green: 0.60, blue: 0.24),  // sunset orange #FF9A3C
    ]

    /// Fill for prominent (filled) buttons. The app tint is white for text and icons,
    /// so filled buttons need a color of their own to keep their white label readable.
    static let accent = colors[1]  // magenta #D53A9D

    /// Top to bottom: a muted, after-dusk version of the sunset for screen backgrounds.
    /// Stays dark for most of the screen and only warms up near the bottom,
    /// so it sets the mood without competing with the content.
    static let vertical = LinearGradient(
        stops: [
            .init(color: Color(red: 0.07, green: 0.04, blue: 0.14), location: 0.00),  // night     #120A24
            .init(color: Color(red: 0.18, green: 0.07, blue: 0.25), location: 0.45),  // dusk plum #2E1240
            .init(color: Color(red: 0.36, green: 0.12, blue: 0.29), location: 0.80),  // berry     #5C1F4A
            .init(color: Color(red: 0.48, green: 0.24, blue: 0.21), location: 1.00),  // ember     #7A3E36
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Top to bottom: the sunset with the saturation pulled back, for outfit cards.
    /// Brighter than the background so cards stand out, but soft enough that
    /// white text reads without fighting the colors.
    static let card = LinearGradient(
        stops: [
            .init(color: Color(red: 0.25, green: 0.12, blue: 0.36), location: 0.00),  // plum         #401F5C
            .init(color: Color(red: 0.47, green: 0.20, blue: 0.43), location: 0.45),  // muted magenta #78336E
            .init(color: Color(red: 0.58, green: 0.30, blue: 0.45), location: 0.80),  // dusty rose   #944D73
            .init(color: Color(red: 0.64, green: 0.40, blue: 0.32), location: 1.00),  // apricot      #A36652
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    /// The full-strength neon sunset, top to bottom, for small accents (banners, highlights).
    static let verticalNeon = LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)

    /// Left to right, skipping the dark purple so text stays readable. Best for text and icons.
    static let horizontal = LinearGradient(
        colors: Array(colors.dropFirst()),
        startPoint: .leading,
        endPoint: .trailing
    )
}

struct ViceCityGradientModifier: ViewModifier {
    enum Style {
        /// Fills the area behind the view.
        case background
        /// Fills the view's text, symbols and shapes with the gradient.
        case foreground
    }

    var style: Style = .background
    /// Background only: stretch under the status bar and home indicator.
    var ignoresSafeArea = true

    func body(content: Content) -> some View {
        switch style {
        case .background:
            content.background {
                ViceCityGradient.vertical
                    .ignoresSafeArea(edges: ignoresSafeArea ? .all : [])
            }
        case .foreground:
            content.foregroundStyle(ViceCityGradient.horizontal)
        }
    }
}

extension View {
    /// Applies the Vice City sunset gradient as a background (default) or as a foreground fill.
    func viceCityGradient(
        _ style: ViceCityGradientModifier.Style = .background,
        ignoresSafeArea: Bool = true
    ) -> some View {
        modifier(ViceCityGradientModifier(style: style, ignoresSafeArea: ignoresSafeArea))
    }

    /// For List and Form screens: hides the default grey background so the
    /// gradient shows through, then draws the gradient.
    func viceCityListBackground() -> some View {
        scrollContentBackground(.hidden)
            .viceCityGradient()
    }

    /// Softened sunset gradient behind a list row, for outfit cards in a List.
    /// Pair with `.listRowSpacing(_:)` on the List so each row reads as its own card.
    func viceCityCardBackground() -> some View {
        listRowBackground(ViceCityGradient.card)
            .listRowSeparator(.hidden)
    }

    /// Softened sunset gradient as a rounded card, for views outside a List (e.g. the detail screen).
    func viceCityCardBackground(cornerRadius: CGFloat) -> some View {
        background(ViceCityGradient.card, in: RoundedRectangle(cornerRadius: cornerRadius))
    }

    /// Liquid Glass row background for Forms and Lists (iOS 26). A light dark tint
    /// keeps white text readable where the gradient behind turns pink and orange.
    /// Apply to list rows or to a whole Section; the List rounds each section's corners.
    func viceCityRowBackground() -> some View {
        listRowBackground(
            Color.clear
                .glassEffect(.regular.tint(.black.opacity(0.25)), in: Rectangle())
        )
    }
}

#Preview("Background") {
    VStack(spacing: 12) {
        Text("Vice City")
            .font(.system(size: 48, weight: .black, design: .rounded))
        Text("Background style")
            .font(.headline)
    }
    .foregroundStyle(.white)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .viceCityGradient()
}

#Preview("Foreground") {
    VStack(spacing: 16) {
        Text("Outfits")
            .font(.system(size: 56, weight: .black, design: .rounded))
            .viceCityGradient(.foreground)
        Image(systemName: "tshirt.fill")
            .font(.system(size: 80))
            .viceCityGradient(.foreground)
        Text("Card background")
            .font(.headline)
            .foregroundStyle(.white)
            .padding()
            .viceCityGradient(ignoresSafeArea: false)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.black)
}
