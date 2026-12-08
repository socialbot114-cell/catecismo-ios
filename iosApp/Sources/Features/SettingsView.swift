import SwiftUI

struct SettingsButton: View {
    @Binding var isPresented: Bool

    var body: some View {
        Button { isPresented = true } label: {
            Image(systemName: "gearshape")
        }
        .accessibilityLabel(Text("Ajustes"))
        .accessibilityIdentifier("settings-button")
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguageChoice.system.rawValue
    @AppStorage(AppAppearance.preferenceKey) private var appearance = AppAppearance.system.rawValue
    @AppStorage(ReaderTextSize.preferenceKey) private var textSize = ReaderTextSize.standard.rawValue

    private var locale: Locale { AppLanguage.locale(for: language) }
    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Idioma do app", selection: $language) {
                        ForEach(AppLanguageChoice.allCases) { choice in
                            Text(choice.title).tag(choice.rawValue)
                        }
                    }
                    .accessibilityIdentifier("app-language-picker")
                    Picker("Aparência", selection: $appearance) {
                        ForEach(AppAppearance.allCases) { choice in
                            Text(choice.title).tag(choice.rawValue)
                        }
                    }
                    .accessibilityIdentifier("appearance-picker")
                    Picker("Tamanho do texto", selection: $textSize) {
                        ForEach(ReaderTextSize.allCases) { size in
                            Text(size.title).tag(size.rawValue)
                        }
                    }
                }
                .listRowBackground(CatecismoTheme.paper)

                Section("Sobre este aplicativo") {
                    Text("Aplicativo independente e não oficial. Reúne guias autorais, orações tradicionais e o texto do Catecismo da Igreja Católica.")
                    Text("O Catecismo é a edição em português (Libreria Editrice Vaticana), transcrita do PDF publicado pela Diocese de Miracema.")
                }
                .font(.footnote)
                .listRowBackground(CatecismoTheme.paper)

                Section("Privacidade") {
                    Text("Sem conta, anúncios ou rastreamento. Favoritos, citações e progresso ficam somente neste aparelho.")
                        .font(.footnote)
                    LabeledContent("Versão", value: version)
                }
                .listRowBackground(CatecismoTheme.paper)
            }
            .scrollContentBackground(.hidden)
            .background(CatecismoTheme.canvas)
            .navigationTitle(L10n.string("Ajustes", locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                        .accessibilityIdentifier("settings-close")
                }
            }
        }
        .environment(\.locale, locale)
        .accessibilityIdentifier("screen-settings")
    }
}
