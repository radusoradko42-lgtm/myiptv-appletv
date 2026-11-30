import SwiftUI

@main
struct MyIPTVApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootAppleTVShellView()
                .environment(appState)
                .preferredColorScheme(.dark)
                .environment(\.colorScheme, .dark)
        }
    }
}

public struct RootAppleTVShellView: View {
    @Environment(AppState.self) private var appState
    @FocusState private var isTopBarFocused: Bool

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState

        Group {
            if appState.shouldShowInitialLogin {
                XtreamLoginView()
            } else {
                ZStack {
                    // Deep Obsidian Space + Ambient Cinema Backdrop
                    BrandTheme.deepBackground.ignoresSafeArea()

                    GeometryReader { geo in
                        if let backdrop = appState.ambientBackdropURL {
                            ArtworkImageView(urlString: backdrop)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()
                                .opacity(appState.selectedTab == .home ? 0.56 : 0.24)
                                .blur(radius: appState.selectedTab == .home ? 6 : 28)
                                .animation(.easeInOut(duration: 0.45), value: appState.ambientBackdropURL)
                        } else {
                            Circle()
                                .fill(BrandTheme.accentViolet.opacity(0.18))
                                .frame(width: 820, height: 820)
                                .blur(radius: 170)
                                .offset(x: -240, y: -220)
                        }

                        LinearGradient(
                            colors: [
                                BrandTheme.deepBackground.opacity(0.96),
                                BrandTheme.deepBackground.opacity(0.66),
                                BrandTheme.deepBackground.opacity(0.32)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )

                        LinearGradient(
                            colors: [
                                BrandTheme.deepBackground.opacity(0.85),
                                Color.clear,
                                BrandTheme.deepBackground.opacity(0.90),
                                BrandTheme.deepBackground
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .ignoresSafeArea()

                    // Foreground Navigation + Content
                    VStack(spacing: 0) {
                        TopNavigationBarView()
                            .focused($isTopBarFocused)

                        Group {
                            switch appState.selectedTab {
                            case .home:
                                HomeScreenView()
                            case .liveTV:
                                EPGTimelineView()
                            case .sports:
                                CatalogBrowseView(mode: .sports)
                            case .prehrajTo:
                                PrehrajToKodiView()
                            case .library:
                                CatalogBrowseView(mode: .library)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .onExitCommand {
                            isTopBarFocused = true
                        }
                    }

                    // Kodi Series Seasons & Episodes Picker Overlay
                    if let seriesTitle = appState.activeSeriesEpisodesTitle {
                        SeriesEpisodesOverlayView(seriesTitle: seriesTitle)
                            .transition(.opacity)
                    }

                    // Kodi 2-Line "Vyber stream" Prehraj.to Stream Picker Overlay
                    if let pickerContext = appState.activeStreamPicker {
                        PrehrajToStreamPickerOverlay(context: pickerContext)
                            .transition(.opacity)
                    }

                    if appState.showSettingsOverlay {
                        SettingsAndProvidersOverlayView()
                            .transition(.opacity)
                    }

                    if appState.showProfileOverlay {
                        ProfileSwitcherOverlayView()
                            .transition(.opacity)
                    }

                    if appState.showSearchOverlay {
                        GlobalSearchOverlayView()
                            .transition(.opacity)
                    }
                }
            }
        }
        .fullScreenCover(item: $bindableState.activePlaybackRequest) { req in
            UnifiedVideoPlayerView(request: req)
                .environment(appState)
                .preferredColorScheme(.dark)
        }
    }
}
