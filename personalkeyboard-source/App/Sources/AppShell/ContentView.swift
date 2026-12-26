import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - Main navigation

struct ContentView: View {
    var body: some View {
        TabView {
            // Owner order 2026-12-27: Settings on the right, Themes on the
            // left. Forced RTL makes the first tab the rightmost on screen
            // regardless of device language, so it cannot flip against him.
            SettingsTab()
                .tabItem { Label("الإعدادات", systemImage: "slider.horizontal.3") }
            ThemesTab()
                .tabItem { Label("الثيمات", systemImage: "paintpalette.fill") }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .tint(NaqraColors.accent)
        .preferredColorScheme(.dark)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
