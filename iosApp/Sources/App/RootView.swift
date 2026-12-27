import CoreSpotlight
import SwiftUI
import UIKit

enum AppSection: String, CaseIterable, Identifiable {
    case home, library, prayers, saved

    var id: Self { self }
    var accessibilityID: String { "section-\(rawValue)" }

    var titleKey: String {
        switch self {
        case .home: return "Início"
        case .library: return "Biblioteca"
        case .prayers: return "Orações"
        case .saved: return "Minha biblioteca"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .library: return "books.vertical"
        case .prayers: return "hands.and.sparkles"
        case .saved: return "bookmark"
        }
    }
}

/// Destinations that can be pushed from any section.
enum Route: Hashable {
    case guide(String, ReadingPosition?)
    case paragraph(Int)
    case prayer(String)
    case rosary
}

struct RootView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @EnvironmentObject private var reminders: ReminderCenter
    @EnvironmentObject private var routes: RouteInbox
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppLanguage.preferenceKey) private var languageSelection = AppLanguageChoice.system.rawValue
    @AppStorage(AppAppearance.preferenceKey) private var appearance = AppAppearance.system.rawValue
    @State private var selectedSection = AppSection.home
    @State private var homePath: [Route] = []
    /// The language and content version that were last sent to Spotlight, so each pair is indexed once per launch.
    @State private var spotlightKey: String?

    private var locale: Locale { AppLanguage.locale(for: languageSelection) }

    var body: some View {
        Group {
            switch library.loadState {
            case .loading:
                loading
            case .failed(let message):
                ContentUnavailableView {
                    Label("Não foi possível abrir a biblioteca", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(verbatim: message)
                } actions: {
                    Button("Tentar novamente") { reload() }
                        .buttonStyle(PrimaryButtonStyle())
                }
                .background(CatecismoTheme.canvas.ignoresSafeArea())
            case .loaded:
                if horizontalSizeClass == .regular {
                    splitView
                } else {
                    tabView
                }
            }
        }
        .environment(\.locale, locale)
        .tint(CatecismoTheme.accent)
        .task {
            if library.loadState == .loading { reload() }
        }
        .onChange(of: languageSelection) { reload() }
        .onChange(of: appearance, initial: true) { _, value in
            (AppAppearance(rawValue: value) ?? .system).apply()
        }
        // contentVersion also changes after a language change, so the reminder and Spotlight follow the new text.
        .onChange(of: library.contentVersion) { _, _ in
            scheduleReminders()
            openPendingRoute()
            indexSpotlight()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { scheduleReminders() }
        }
        .onChange(of: routes.pendingRoute) { _, _ in openPendingRoute() }
        .onOpenURL { url in
            if let route = DeepLink.route(from: url) { routes.post(route) }
        }
        .onContinueUserActivity(CSSearchableItemActionType) { activity in
            if let route = SpotlightIndexer.route(from: activity) { routes.post(route) }
        }
        .onChange(of: selectedSection) { _, section in
            // The iPad split view rebuilds the detail when the section changes, so a pushed screen must not outlive it.
            if horizontalSizeClass == .regular, section != .home { homePath = [] }
        }
    }

    private func reload() {
        library.load(languageCode: AppLanguage.contentTag(for: locale))
    }

    private func scheduleReminders() {
        guard library.loadState == .loaded else { return }
        Task { await reminders.reschedule(from: library, locale: locale) }
    }

    /// Opens the route of a link, intent, Spotlight result or tapped reminder, once the library can resolve it.
    private func openPendingRoute() {
        guard library.loadState == .loaded, let route = routes.consume() else { return }
        guard route.isAvailable(in: library) else { return }
        selectedSection = .home
        homePath = [route]
    }

    private func indexSpotlight() {
        guard library.loadState == .loaded else { return }
        let key = "\(AppLanguage.contentTag(for: locale))-\(library.contentVersion)"
        guard spotlightKey != key else { return }
        spotlightKey = key
        SpotlightIndexer.reindex(guides: library.guides, prayerBook: library.prayerBook, locale: locale)
    }

    private var loading: some View {
        VStack(spacing: 14) {
            ProgressView().controlSize(.large)
            Text("Preparando sua biblioteca…")
                .font(.headline)
                .foregroundStyle(CatecismoTheme.ink)
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CatecismoTheme.canvas.ignoresSafeArea())
    }

    private var tabView: some View {
        TabView(selection: $selectedSection) {
            ForEach(AppSection.allCases) { section in
                destination(for: section)
                    .tabItem {
                        Label(L10n.string(section.titleKey, locale), systemImage: section.icon)
                    }
                    .tag(section)
            }
        }
    }

    private var splitView: some View {
        NavigationSplitView {
            List {
                ForEach(AppSection.allCases) { section in
                    let isSelected = selectedSection == section
                    Button { selectedSection = section } label: {
                        Label(L10n.string(section.titleKey, locale), systemImage: section.icon)
                            .fontWeight(isSelected ? .semibold : .regular)
                            .foregroundStyle(isSelected ? CatecismoTheme.accent : CatecismoTheme.ink)
                    }
                    .listRowBackground(isSelected ? CatecismoTheme.paper : Color.clear)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier(section.accessibilityID)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CatecismoTheme.canvas)
            .navigationTitle(L10n.string("Catecismo", locale))
        } detail: {
            destination(for: selectedSection)
                .id(selectedSection)
        }
        .navigationSplitViewStyle(.balanced)
    }

    private func destination(for section: AppSection) -> some View {
        Group {
            if section == .home {
                NavigationStack(path: $homePath) { sectionContent(for: section) }
            } else {
                NavigationStack { sectionContent(for: section) }
            }
        }
    }

    private func sectionContent(for section: AppSection) -> some View {
        Group {
            switch section {
            case .home:
                HomeView(
                    onOpenLibrary: { selectedSection = .library },
                    onOpenPrayers: { selectedSection = .prayers }
                )
            case .library: LibraryView()
            case .prayers: PrayersView()
            case .saved: MyLibraryView()
            }
        }
        .navigationTitle(L10n.string(section.titleKey, locale))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Route.self) { route in
            RouteView(route: route)
        }
    }
}

private struct RouteView: View {
    @EnvironmentObject private var library: LibraryViewModel
    let route: Route

    var body: some View {
        switch route {
        case .guide(let id, let position):
            if let guide = library.guide(withID: id) {
                ReaderView(guide: guide, target: position)
            }
        case .paragraph(let number):
            if let location = library.location(ofParagraph: number) {
                ReaderView(guide: location.guide, target: location.position)
            }
        case .prayer(let id):
            if let prayer = library.prayerBook.prayer(id) {
                PrayerView(prayer: prayer)
            }
        case .rosary:
            RosaryView()
        }
    }
}

extension AppAppearance {
    /// Applied to the windows so that sheets and system menus follow the choice immediately.
    @MainActor
    func apply() {
        let style: UIUserInterfaceStyle
        switch self {
        case .system: style = .unspecified
        case .light: style = .light
        case .dark: style = .dark
        }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.windows.forEach { $0.overrideUserInterfaceStyle = style }
        }
    }
}
