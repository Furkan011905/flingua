import SwiftUI

struct SettingsView: View {
    @State private var apiKey: String = SharedSettingsStore.shared.apiKey
    @State private var provider: TranslationProvider = SharedSettingsStore.shared.provider
    @State private var contextualEnabled: Bool = SharedSettingsStore.shared.isContextualRefinementEnabled
    @State private var saveHistory: Bool = SharedSettingsStore.shared.isSaveHistoryEnabled
    @State private var keyboardTheme: KeyboardTheme = SharedSettingsStore.shared.keyboardTheme
    @State private var targetLanguage: TargetLanguage = SharedSettingsStore.shared.targetLanguage
    @State private var savedBanner: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Çevrilecek Dil", selection: $targetLanguage) {
                        ForEach(TargetLanguage.allCases) { lang in
                            Text("\(lang.turkishName) (\(lang.shortBadge))").tag(lang)
                        }
                    }
                    .onChange(of: targetLanguage) { newValue in
                        SharedSettingsStore.shared.targetLanguage = newValue
                    }
                } header: {
                    Text("Hedef Dil")
                } footer: {
                    Text("Türkçe yazdığın mesajlar karşıya Türkçe gider; üst çubukta seçtiğin dildeki karşılığı görünür.")
                }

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
                    Toggle("Canlı İnternet Çevirisi", isOn: $contextualEnabled)
                        .onChange(of: contextualEnabled) { newValue in
                            SharedSettingsStore.shared.isContextualRefinementEnabled = newValue
                        }
                } header: {
                    Text("Çeviri Altyapısı")
                } footer: {
                    Text("Yazdığın metinler internet üzerinden seçtiğin çeviri servisine gönderilir ve üst çubukta anında İngilizce karşılığı gösterilir.")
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

                        if provider.requiresApiKey {
                            SecureField("API Anahtarı", text: $apiKey)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()

                            Button("Anahtarı Kaydet") {
                                SharedSettingsStore.shared.apiKey = apiKey
                                savedBanner = true
                            }
                        }
                    } header: {
                        Text("Çeviri Sağlayıcısı")
                    } footer: {
                        if provider == .googleTranslate {
                            Text("Google Translate ücretsizdir ve API anahtarı gerektirmez. iOS klavye ayarlarından \"Tam Erişime İzin Ver\" açık olmalıdır.")
                        } else if provider == .deepl {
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
