import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            SetupGuideView()
                .tabItem {
                    Label("Kurulum", systemImage: "keyboard.fill")
                }

            HistoryView()
                .tabItem {
                    Label("Öğrenilenler", systemImage: "book.closed.fill")
                }

            CustomDictionaryView()
                .tabItem {
                    Label("Sözlük", systemImage: "text.badge.plus")
                }

            SettingsView()
                .tabItem {
                    Label("Ayarlar", systemImage: "gearshape.fill")
                }

            DonateView()
                .tabItem {
                    Label("Destek", systemImage: "heart.fill")
                }
        }
        .tint(.indigo)
    }
}
