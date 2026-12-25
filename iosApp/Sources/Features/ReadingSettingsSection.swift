import SwiftUI

/// Reading comfort options, shared by the reader and the prayers.
struct ReadingSettingsSection: View {
    @AppStorage(ReaderTextSize.preferenceKey) private var textSize = ReaderTextSize.standard.rawValue
    @AppStorage(ReaderLineSpacing.preferenceKey) private var lineSpacing = ReaderLineSpacing.standard.rawValue
    @AppStorage(ReaderLetterSpacing.preferenceKey) private var letterSpacing = ReaderLetterSpacing.standard.rawValue
    @AppStorage(ReaderMargins.preferenceKey) private var margins = ReaderMargins.standard.rawValue

    var body: some View {
        Section("Leitura") {
            Picker("Tamanho do texto", selection: $textSize) {
                ForEach(ReaderTextSize.allCases) { size in
                    Text(size.title).tag(size.rawValue)
                }
            }
            Picker("Espaçamento entre linhas", selection: $lineSpacing) {
                ForEach(ReaderLineSpacing.allCases) { spacing in
                    Text(spacing.title).tag(spacing.rawValue)
                }
            }
            Picker("Espaçamento entre letras", selection: $letterSpacing) {
                ForEach(ReaderLetterSpacing.allCases) { spacing in
                    Text(spacing.title).tag(spacing.rawValue)
                }
            }
            Picker("Margens", selection: $margins) {
                ForEach(ReaderMargins.allCases) { margin in
                    Text(margin.title).tag(margin.rawValue)
                }
            }
        }
        .listRowBackground(CatecismoTheme.paper)
    }
}
