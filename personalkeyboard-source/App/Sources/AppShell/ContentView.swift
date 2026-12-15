import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - Main navigation

struct ContentView: View {
    var body: some View {
        TabView {
            ThemesTab()
                .tabItem { Label("الثيمات", systemImage: "paintpalette.fill") }
            SettingsTab()
                .tabItem { Label("الإعدادات", systemImage: "slider.horizontal.3") }
        }
        .tint(NaqraColors.accent)
        .preferredColorScheme(.dark)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
