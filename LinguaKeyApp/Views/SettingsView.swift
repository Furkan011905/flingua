import SwiftUI

struct SettingsView: View {
    @State private var apiKey: String = SharedSettingsStore.shared.apiKey
    @State private var provider: TranslationProvider = SharedSettingsStore.shared.provider
    @State private var contextualEnabled: Bool = SharedSettingsStore.shared.isContextualRefinementEnabled
    @State private var saveHistory: Bool = SharedSettingsStore.shared.isSaveHistoryEnabled
    @State private var keyboardTheme: KeyboardTheme = SharedSettingsStore.shared.keyboardTheme
    @State private var savedBanner: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Klavye Görünümü") {
                    Picker("Tema", selection: $keyboardTheme) {
                        ForEach(KeyboardTheme.allCases) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    .onChange(of: keyboardTheme) { newValue in
                        SharedSettingsStore.shared.keyboardTheme = newValue
                    }
                }

                Section {
                    Toggle("Cümle Sonu Bağlamsal Düzeltme", isOn: $contextualEnabled)
                        .onChange(of: contextualEnabled) { newValue in
                            SharedSettingsStore.shared.isContextualRefinementEnabled = newValue
                        }
                } header: {
                    Text("Çeviri Altyapısı")
                } footer: {
                    Text("Yazarken 0 ms gecikmeyle anlık yerel sözlük çalışır. Cümleyi bitirdiğinde veya yazmayı durdurduğunda seçtiğin sağlayıcı cümle yapısını ve bağlamını düzeltir.")
                }

                if contextualEnabled {
                    Section {
                        Picker("Sağlayıcı", selection: $provider) {
                            ForEach(TranslationProvider.allCases) { item in
                                Text(item.displayName).tag(item)
                            }
                        }
                        .onChange(of: provider) { newValue in
                            SharedSettingsStore.shared.provider = newValue
                        }

                        SecureField("API Anahtarı", text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        Button("Anahtarı Kaydet") {
                            SharedSettingsStore.shared.apiKey = apiKey
                            savedBanner = true
                        }
                    } header: {
                        Text("Sağlayıcı ve API Anahtarı")
                    } footer: {
                        if provider == .deepl {
                            Text("DeepL Free API (:fx ile biten anahtarlar) aylık 500.000 karaktere kadar ücretsizdir ve otomatik tanınır.")
                        }
                    }
                }

                Section("Öğrenme Geçmişi") {
                    Toggle("Cümleleri Öğrenilenlere Kaydet", isOn: $saveHistory)
                        .onChange(of: saveHistory) { newValue in
                            SharedSettingsStore.shared.isSaveHistoryEnabled = newValue
                        }
                }
            }
            .navigationTitle("Ayarlar")
            .alert("Kaydedildi", isPresented: $savedBanner) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("API anahtarı klavye uzantısıyla paylaşıldı.")
            }
        }
    }
}
