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
            if !appState.hasConfiguredProviders {
                // Direct Liquid Glass Xtream Login + QR Pairing (Zero Demo Channels!)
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
                                .opacity(appState.selectedTab == .home ? 0.62 : 0.28)
                                .blur(radius: appState.selectedTab == .home ? 6 : 28)
                                .animation(.easeInOut(duration: 0.45), value: appState.ambientBackdropURL)
                        } else {
                            // Subtle Liquid Aurora Glow when no artwork is set
                            Circle()
                                .fill(BrandTheme.accentViolet.opacity(0.18))
                                .frame(width: 820, height: 820)
                                .blur(radius: 170)
                                .offset(x: -240, y: -220)
                        }

                        LinearGradient(
                            colors: [
                                BrandTheme.deepBackground.opacity(0.96),
                                BrandTheme.deepBackground.opacity(0.62),
                                BrandTheme.deepBackground.opacity(0.28)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )

                        LinearGradient(
                            colors: [
                                BrandTheme.deepBackground.opacity(0.84),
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
                            case .movies:
                                CatalogBrowseView(mode: .movies)
                            case .series:
                                CatalogBrowseView(mode: .series)
                            case .sports:
                                CatalogBrowseView(mode: .sports)
                            case .library:
                                CatalogBrowseView(mode: .library)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .onExitCommand {
                            // Pressing Menu/Back inside content smoothly jumps focus back to Top Bar!
                            isTopBarFocused = true
                        }
                    }

                    // Custom Dark Smoked Liquid Glass Full-Screen Overlays (Zero White tvOS Sheets!)
                    if let detailItem = appState.activeDetailItem {
                        MediaDetailOverlayView(item: detailItem)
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
