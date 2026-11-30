import SwiftUI

@main
struct MyIPTVApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootAppleTVShellView()
                .environment(appState)
                .preferredColorScheme(.dark)
        }
    }
}

public struct RootAppleTVShellView: View {
    @Environment(AppState.self) private var appState

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState

        ZStack {
            // Dynamic Ambient Cinema Backdrop
            BrandTheme.deepBackground.ignoresSafeArea()

            GeometryReader { geo in
                ArtworkImageView(urlString: appState.ambientBackdropURL)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(appState.selectedTab == .home ? 0.88 : 0.42)
                    .blur(radius: appState.selectedTab == .home ? 0 : 22)
                    .animation(.easeInOut(duration: 0.45), value: appState.ambientBackdropURL)
                    .animation(.easeInOut(duration: 0.35), value: appState.selectedTab)

                // Cinematic Vignette Gradients (Left + Bottom + Top)
                LinearGradient(
                    colors: [
                        BrandTheme.deepBackground.opacity(0.95),
                        BrandTheme.deepBackground.opacity(0.55),
                        Color.clear
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )

                LinearGradient(
                    colors: [
                        BrandTheme.deepBackground.opacity(0.75),
                        Color.clear,
                        BrandTheme.deepBackground.opacity(0.92),
                        BrandTheme.deepBackground
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea()

            // Foreground Content Stack
            VStack(spacing: 0) {
                TopNavigationBarView()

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
            }
        }
        .sheet(item: $bindableState.activeDetailItem) { detailItem in
            MediaDetailModalView(item: detailItem)
                .environment(appState)
        }
        .fullScreenCover(item: $bindableState.activePlaybackRequest) { req in
            UnifiedVideoPlayerView(request: req)
                .environment(appState)
        }
        .sheet(isPresented: $bindableState.showSettingsSheet) {
            SettingsAndProvidersSheet()
                .environment(appState)
        }
        .sheet(isPresented: $bindableState.showProfileSwitcher) {
            ProfileSwitcherSheet()
                .environment(appState)
        }
        .sheet(isPresented: $bindableState.showSearchSheet) {
            GlobalSearchSheet()
                .environment(appState)
        }
    }
}
