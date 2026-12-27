import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            SetupGuideView()
                .tabItem {
                    Label("Kurulum", systemImage: "keyboard")
                }

            HistoryView()
                .tabItem {
                    Label("Öğrenilenler", systemImage: "book.closed")
                }

            CustomDictionaryView()
                .tabItem {
                    Label("Sözlük", systemImage: "text.badge.plus")
                }

            SettingsView()
                .tabItem {
                    Label("Ayarlar", systemImage: "gearshape")
                }
        }
    }
}
