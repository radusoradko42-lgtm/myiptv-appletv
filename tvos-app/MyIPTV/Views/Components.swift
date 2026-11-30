import SwiftUI
import UIKit

// MARK: - Dark Smoked Liquid Glass Design System (Zero White tvOS System Surfaces)

public enum BrandTheme {
    public static let accentViolet = Color(red: 0.52, green: 0.36, blue: 1.0)      // #855CFF
    public static let accentCyan = Color(red: 0.34, green: 0.76, blue: 1.0)        // Liquid refractive rim accent
    public static let deepBackground = Color(red: 0.024, green: 0.027, blue: 0.051) // #06070D
    public static let obsidianGlass = Color(red: 0.075, green: 0.082, blue: 0.145)
}

// Refractive Dark Smoked Liquid Glass Background Modifier
public struct LiquidGlassBackground: View {
    public var cornerRadius: CGFloat
    public var isFocused: Bool = false
    public var isSelected: Bool = false
    public var prominentViolet: Bool = false

    public init(
        cornerRadius: CGFloat = 22,
        isFocused: Bool = false,
        isSelected: Bool = false,
        prominentViolet: Bool = false
    ) {
        self.cornerRadius = cornerRadius
        self.isFocused = isFocused
        self.isSelected = isSelected
        self.prominentViolet = prominentViolet
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        shape
            .fill(baseFillGradient)
            .overlay(
                // Top-left liquid specular sheen
                shape.fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isFocused ? 0.22 : 0.10),
                            Color.white.opacity(0.02),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )
            )
            .overlay(
                // Refractive dual-tone glass rim
                shape.strokeBorder(
                    LinearGradient(
                        colors: rimColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: isFocused ? 2.6 : (isSelected ? 1.8 : 1.1)
                )
            )
            .shadow(
                color: isFocused ? BrandTheme.accentViolet.opacity(0.55) : Color.black.opacity(0.50),
                radius: isFocused ? 24 : 14,
                y: isFocused ? 10 : 6
            )
    }

    private var baseFillGradient: LinearGradient {
        if prominentViolet {
            return LinearGradient(
                colors: [
                    Color(red: 0.56, green: 0.38, blue: 1.0).opacity(isFocused ? 0.96 : 0.82),
                    Color(red: 0.37, green: 0.22, blue: 0.88).opacity(isFocused ? 0.96 : 0.82)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        if isFocused {
            return LinearGradient(
                colors: [
                    Color(red: 0.22, green: 0.18, blue: 0.40).opacity(0.92),
                    Color(red: 0.11, green: 0.11, blue: 0.22).opacity(0.92)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        if isSelected {
            return LinearGradient(
                colors: [
                    BrandTheme.accentViolet.opacity(0.34),
                    BrandTheme.obsidianGlass.opacity(0.88)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [
                Color(red: 0.11, green: 0.12, blue: 0.20).opacity(0.78),
                Color(red: 0.05, green: 0.06, blue: 0.11).opacity(0.86)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var rimColors: [Color] {
        if isFocused {
            return [Color.white.opacity(0.85), BrandTheme.accentViolet, BrandTheme.accentCyan.opacity(0.75)]
        }
        if isSelected || prominentViolet {
            return [Color.white.opacity(0.55), BrandTheme.accentViolet.opacity(0.85), BrandTheme.accentViolet.opacity(0.35)]
        }
        return [Color.white.opacity(0.26), Color.white.opacity(0.08), Color.white.opacity(0.04)]
    }
}

// MARK: - Native Siri Remote ButtonStyles (Replaces .buttonStyle(.plain) & White System Plates!)

public struct LiquidGlassPillButtonStyle: ButtonStyle {
    public var isSelected: Bool = false
    public var prominentViolet: Bool = false
    public var horizontalPadding: CGFloat = 24
    public var verticalPadding: CGFloat = 13

    public init(
        isSelected: Bool = false,
        prominentViolet: Bool = false,
        horizontalPadding: CGFloat = 24,
        verticalPadding: CGFloat = 13
    ) {
        self.isSelected = isSelected
        self.prominentViolet = prominentViolet
        self.horizontalPadding = horizontalPadding
        self.verticalPadding = verticalPadding
    }

    public func makeBody(configuration: Configuration) -> some View {
        FocusablePillBody(
            configuration: configuration,
            isSelected: isSelected,
            prominentViolet: prominentViolet,
            horizontalPadding: horizontalPadding,
            verticalPadding: verticalPadding
        )
    }

    private struct FocusablePillBody: View {
        @Environment(\.isFocused) private var isFocused
        let configuration: Configuration
        let isSelected: Bool
        let prominentViolet: Bool
        let horizontalPadding: CGFloat
        let verticalPadding: CGFloat

        var body: some View {
            configuration.label
                .foregroundStyle(Color.white.opacity((isFocused || isSelected || prominentViolet) ? 1.0 : 0.80))
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, verticalPadding)
                .background(
                    LiquidGlassBackground(
                        cornerRadius: 999,
                        isFocused: isFocused,
                        isSelected: isSelected,
                        prominentViolet: prominentViolet
                    )
                )
                .scaleEffect(configuration.isPressed ? 0.97 : (isFocused ? 1.05 : 1.0))
                .animation(.spring(duration: 0.20), value: isFocused)
        }
    }
}

public struct LiquidGlassCardButtonStyle: ButtonStyle {
    public var cornerRadius: CGFloat = 18
    public var onFocusChanged: ((Bool) -> Void)? = nil

    public init(cornerRadius: CGFloat = 18, onFocusChanged: ((Bool) -> Void)? = nil) {
        self.cornerRadius = cornerRadius
        self.onFocusChanged = onFocusChanged
    }

    public func makeBody(configuration: Configuration) -> some View {
        FocusableCardBody(
            configuration: configuration,
            cornerRadius: cornerRadius,
            onFocusChanged: onFocusChanged
        )
    }

    private struct FocusableCardBody: View {
        @Environment(\.isFocused) private var isFocused
        let configuration: Configuration
        let cornerRadius: CGFloat
        let onFocusChanged: ((Bool) -> Void)?

        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? 0.98 : (isFocused ? 1.045 : 1.0))
                .animation(.spring(duration: 0.22), value: isFocused)
                .onChange(of: isFocused) { _, focused in
                    onFocusChanged?(focused)
                }
        }
    }
}

// MARK: - HTTP-Friendly Image Loader (Supports Unsecured HTTP IPTV Logos & Posters)

@MainActor
private final class RemoteImageCache {
    static let shared = RemoteImageCache()
    let cache = NSCache<NSString, UIImage>()
}

public struct ArtworkImageView: View {
    public let urlString: String?
    public var contentMode: ContentMode = .fill

    @State private var loadedImage: UIImage?

    public init(urlString: String?, contentMode: ContentMode = .fill) {
        self.urlString = urlString
        self.contentMode = contentMode
    }

    public var body: some View {
        Group {
            if let urlString, urlString.hasPrefix("asset://") {
                let assetName = String(urlString.dropFirst("asset://".count))
                Image(assetName)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else if let loadedImage {
                Image(uiImage: loadedImage)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                placeholderGradient
            }
        }
        .task(id: urlString) {
            await loadHTTPOrHTTPSImage()
        }
    }

    private func loadHTTPOrHTTPSImage() async {
        guard let raw = urlString?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty,
              !raw.hasPrefix("asset://") else {
            loadedImage = nil
            return
        }
        if let cached = RemoteImageCache.shared.cache.object(forKey: raw as NSString) {
            loadedImage = cached
            return
        }
        guard let url = URL(string: raw) ?? raw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed).flatMap(URL.init(string:)) else {
            return
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 12
        req.setValue("IPTVSmartersPro/1.1.1", forHTTPHeaderField: "User-Agent")
        if let (data, _) = try? await URLSession.shared.data(for: req),
           let img = UIImage(data: data) {
            RemoteImageCache.shared.cache.setObject(img, forKey: raw as NSString)
            loadedImage = img
        }
    }

    private var placeholderGradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.13, green: 0.11, blue: 0.25),
                Color(red: 0.04, green: 0.05, blue: 0.10)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Top Navigation Bar (Liquid Glass Floating Capsule + Easy Siri Remote Focus Section)

public struct TopNavigationBarView: View {
    @Environment(AppState.self) private var appState

    public init() {}

    public var body: some View {
        HStack(spacing: 22) {
            // Left Brand Logo
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(BrandTheme.accentViolet.opacity(0.24))
                    .frame(width: 40, height: 40)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(BrandTheme.accentViolet, lineWidth: 2)
                    )
                    .overlay(
                        Image(systemName: "play.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                    )

                Text("myiptv.")
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            Spacer()

            // Center Liquid Glass Floating Pill Bar
            HStack(spacing: 8) {
                ForEach(MainTab.allCases) { tab in
                    let isSelected = appState.selectedTab == tab
                    Button {
                        withAnimation(.spring(duration: 0.25)) {
                            appState.selectedTab = tab
                        }
                    } label: {
                        Text(tab.localizedTitle)
                            .font(.system(size: 19, weight: isSelected ? .bold : .medium))
                    }
                    .buttonStyle(
                        LiquidGlassPillButtonStyle(
                            isSelected: isSelected,
                            horizontalPadding: 22,
                            verticalPadding: 11
                        )
                    )
                }
            }
            .padding(8)
            .background(LiquidGlassBackground(cornerRadius: 999))

            Spacer()

            // Right Utility Icons (Search, Settings/Accounts, Profile)
            HStack(spacing: 12) {
                Button {
                    appState.showSearchOverlay = true
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .semibold))
                }
                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 16, verticalPadding: 14))

                Button {
                    appState.showSettingsOverlay = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 18, weight: .semibold))
                }
                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 16, verticalPadding: 14))

                Button {
                    appState.showProfileOverlay = true
                } label: {
                    Text(appState.activeProfile.avatarInitial)
                        .font(.system(size: 18, weight: .bold))
                }
                .buttonStyle(LiquidGlassPillButtonStyle(isSelected: true, horizontalPadding: 18, verticalPadding: 12))
            }
        }
        .padding(.horizontal, 56)
        .padding(.top, 28)
        .padding(.bottom, 10)
        .focusSection()
    }
}

// MARK: - Category Filter Pill

public struct CategoryFilterPill: View {
    public let title: String
    public let isSelected: Bool
    public var trailingIcon: String? = nil
    public let action: () -> Void

    public init(title: String, isSelected: Bool, trailingIcon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.trailingIcon = trailingIcon
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 18, weight: isSelected ? .semibold : .medium))
                    .lineLimit(1)
                if let trailingIcon {
                    Image(systemName: trailingIcon)
                        .font(.system(size: 13, weight: .semibold))
                }
            }
        }
        .buttonStyle(
            LiquidGlassPillButtonStyle(
                isSelected: isSelected,
                horizontalPadding: 22,
                verticalPadding: 11
            )
        )
    }
}

// MARK: - Vertical Movie/Series Poster Card (Liquid Glass Rim + Siri Remote Focus)

public struct MoviePosterCardView: View {
    @Environment(AppState.self) private var appState
    public let item: MediaItem
    @State private var isCardFocused: Bool = false

    public init(item: MediaItem) {
        self.item = item
    }

    public var body: some View {
        Button {
            if item.kind == .live {
                appState.play(item)
            } else {
                appState.activeDetailItem = item
            }
        } label: {
            VStack(alignment: .leading, spacing: 11) {
                ZStack(alignment: .bottom) {
                    ArtworkImageView(
                        urlString: item.posterURL,
                        contentMode: item.kind == .live ? .fit : .fill
                    )
                    .frame(width: 240, height: 356)
                    .background(BrandTheme.obsidianGlass)
                    .clipped()

                    LinearGradient(
                        colors: [.clear, Color.black.opacity(0.86)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                    .frame(height: 135)

                    if item.posterURL == nil {
                        Text(item.title.uppercased())
                            .font(.system(size: 19, weight: .heavy, design: .rounded))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.92))
                            .padding(.horizontal, 14)
                            .padding(.bottom, 22)
                    }
                }
                .frame(width: 240, height: 356)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: isCardFocused
                                    ? [.white.opacity(0.9), BrandTheme.accentViolet, BrandTheme.accentCyan]
                                    : [.white.opacity(0.22), .white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: isCardFocused ? 3.2 : 1.0
                        )
                )
                .shadow(
                    color: isCardFocused ? BrandTheme.accentViolet.opacity(0.55) : .black.opacity(0.45),
                    radius: isCardFocused ? 24 : 10,
                    y: isCardFocused ? 10 : 5
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isCardFocused ? .white : .white.opacity(0.9))
                        .lineLimit(1)

                    Text([item.year, item.genres.first].compactMap { $0 }.joined(separator: "  "))
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.56))
                        .lineLimit(1)
                }
                .frame(width: 240, alignment: .leading)
            }
        }
        .buttonStyle(
            LiquidGlassCardButtonStyle(cornerRadius: 20) { focused in
                isCardFocused = focused
                if focused, let backdrop = item.backdropURL ?? item.posterURL {
                    appState.ambientBackdropURL = backdrop
                }
            }
        )
    }
}

// MARK: - 16:9 "Continue Watching" Liquid Glass Card

public struct ContinueWatchingCardView: View {
    @Environment(AppState.self) private var appState
    public let entry: WatchProgress
    @State private var isCardFocused: Bool = false

    public init(entry: WatchProgress) {
        self.entry = entry
    }

    public var body: some View {
        Button {
            appState.play(entry.mediaItem, resumePosition: entry.positionSeconds)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .bottomLeading) {
                    ArtworkImageView(urlString: entry.mediaItem.backdropURL ?? entry.mediaItem.posterURL)
                        .frame(width: 350, height: 196)
                        .clipped()

                    LinearGradient(
                        colors: [.clear, .black.opacity(0.80)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                    .frame(height: 80)

                    VStack {
                        Spacer()
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.24))
                                .frame(width: 318, height: 5)
                            Capsule()
                                .fill(BrandTheme.accentViolet)
                                .frame(width: 318 * entry.progressFraction, height: 5)
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                    }
                }
                .frame(width: 350, height: 196)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            isCardFocused ? BrandTheme.accentViolet : Color.white.opacity(0.16),
                            lineWidth: isCardFocused ? 3 : 1
                        )
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.mediaItem.title)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(entry.remainingLabel)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.58))
                }
                .frame(width: 350, alignment: .leading)
            }
        }
        .buttonStyle(
            LiquidGlassCardButtonStyle(cornerRadius: 18) { focused in
                isCardFocused = focused
            }
        )
    }
}
