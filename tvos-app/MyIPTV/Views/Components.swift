import SwiftUI

// MARK: - Brand Palette & Shared UI Components

public enum BrandTheme {
    public static let accentViolet = Color(red: 0.486, green: 0.361, blue: 1.0) // #7C5CFF
    public static let deepBackground = Color(red: 0.035, green: 0.035, blue: 0.055)
    public static let cardSurface = Color.white.opacity(0.07)
}

public struct ArtworkImageView: View {
    public let urlString: String?
    public var contentMode: ContentMode = .fill

    public init(urlString: String?, contentMode: ContentMode = .fill) {
        self.urlString = urlString
        self.contentMode = contentMode
    }

    public var body: some View {
        if let urlString, urlString.hasPrefix("asset://") {
            let assetName = String(urlString.dropFirst("asset://".count))
            Image(assetName)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else if let urlString, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: contentMode)
                default:
                    placeholderGradient
                }
            }
        } else {
            placeholderGradient
        }
    }

    private var placeholderGradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.14, green: 0.11, blue: 0.24),
                Color(red: 0.05, green: 0.05, blue: 0.09)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Top Navigation Bar ("myiptv." + Floating Pill Bar + Search / Settings / Profile "S")

public struct TopNavigationBarView: View {
    @Environment(AppState.self) private var appState

    public init() {}

    public var body: some View {
        HStack(spacing: 24) {
            // Left Brand Logo
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(BrandTheme.accentViolet, lineWidth: 2)
                    .background(BrandTheme.accentViolet.opacity(0.18), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .frame(width: 38, height: 38)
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

            // Center Floating Pill Navigation
            HStack(spacing: 6) {
                ForEach(MainTab.allCases) { tab in
                    let isSelected = appState.selectedTab == tab
                    Button {
                        withAnimation(.spring(duration: 0.28)) {
                            appState.selectedTab = tab
                        }
                    } label: {
                        Text(tab.localizedTitle)
                            .font(.system(size: 19, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? .white : .white.opacity(0.72))
                            .padding(.horizontal, 24)
                            .padding(.vertical, 11)
                            .background(
                                Capsule()
                                    .fill(isSelected ? Color.white.opacity(0.18) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(6)
            .background(Color.black.opacity(0.42), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))

            Spacer()

            // Right Utility Icons (Search, Settings, Profile Avatar)
            HStack(spacing: 14) {
                CircleIconButton(systemName: "magnifyingglass") {
                    appState.showSearchSheet = true
                }

                CircleIconButton(systemName: "gearshape") {
                    appState.showSettingsSheet = true
                }

                Button {
                    appState.showProfileSwitcher = true
                } label: {
                    Text(appState.activeProfile.avatarInitial)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(BrandTheme.accentViolet.opacity(0.32), in: Circle())
                        .overlay(Circle().strokeBorder(BrandTheme.accentViolet.opacity(0.65), lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 60)
        .padding(.top, 32)
    }
}

private struct CircleIconButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white.opacity(0.88))
                .frame(width: 46, height: 46)
                .background(Color.white.opacity(0.09), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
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
                if let trailingIcon {
                    Image(systemName: trailingIcon)
                        .font(.system(size: 13, weight: .semibold))
                }
            }
            .foregroundStyle(.white.opacity(isSelected ? 1.0 : 0.80))
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(isSelected ? BrandTheme.accentViolet.opacity(0.20) : Color.white.opacity(0.07))
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? BrandTheme.accentViolet : Color.white.opacity(0.08), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Vertical Movie/Series Poster Card (with Apple TV Focus Violet Glow)

public struct MoviePosterCardView: View {
    @Environment(AppState.self) private var appState
    public let item: MediaItem
    @FocusState private var isFocused: Bool

    public init(item: MediaItem) {
        self.item = item
    }

    public var body: some View {
        Button {
            appState.activeDetailItem = item
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .bottom) {
                    ArtworkImageView(urlString: item.posterURL)
                        .frame(width: 245, height: 365)
                        .clipped()

                    LinearGradient(
                        colors: [.clear, .black.opacity(0.84)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                    .frame(height: 150)

                    Text(item.title.uppercased())
                        .font(.system(size: 22, weight: .heavy, design: .serif))
                        .tracking(1.6)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.95))
                        .padding(.horizontal, 16)
                        .padding(.bottom, 22)
                }
                .frame(width: 245, height: 365)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            isFocused ? BrandTheme.accentViolet : Color.white.opacity(0.10),
                            lineWidth: isFocused ? 3.5 : 1
                        )
                )
                .shadow(
                    color: isFocused ? BrandTheme.accentViolet.opacity(0.55) : .black.opacity(0.4),
                    radius: isFocused ? 24 : 10,
                    y: isFocused ? 10 : 6
                )
                .scaleEffect(isFocused ? 1.045 : 1.0)
                .animation(.spring(duration: 0.24), value: isFocused)

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text([item.year, item.genres.first].compactMap { $0 }.joined(separator: "  "))
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.60))
                        .lineLimit(1)
                }
                .frame(width: 245, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .focused($isFocused)
        .onChange(of: isFocused) { _, focused in
            if focused {
                withAnimation(.easeInOut(duration: 0.35)) {
                    appState.ambientBackdropURL = item.backdropURL ?? item.posterURL
                }
            }
        }
    }
}

// MARK: - 16:9 "Continue Watching" Landscape Card with Bottom Violet Progress Bar

public struct ContinueWatchingCardView: View {
    @Environment(AppState.self) private var appState
    public let entry: WatchProgress
    @FocusState private var isFocused: Bool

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
                        .frame(width: 360, height: 202)
                        .clipped()

                    LinearGradient(
                        colors: [.clear, .black.opacity(0.75)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                    .frame(height: 80)

                    // Violet Progress Track at Bottom
                    VStack {
                        Spacer()
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.24))
                                .frame(width: 328, height: 5)
                            Capsule()
                                .fill(BrandTheme.accentViolet)
                                .frame(width: 328 * entry.progressFraction, height: 5)
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                    }
                }
                .frame(width: 360, height: 202)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            isFocused ? BrandTheme.accentViolet : Color.white.opacity(0.10),
                            lineWidth: isFocused ? 3 : 1
                        )
                )
                .scaleEffect(isFocused ? 1.04 : 1.0)
                .animation(.spring(duration: 0.24), value: isFocused)

                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.mediaItem.title)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(entry.remainingLabel)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.58))
                }
            }
        }
        .buttonStyle(.plain)
        .focused($isFocused)
    }
}

// MARK: - Right-Edge Vertical A-Z Quick Jump Rail

public struct AlphabetScrubberRail: View {
    public let activeLetter: String
    public let onSelectLetter: (String) -> Void

    private let symbols = ["#"] + "ABCDEFGHIJKLMNOPQRSTUVWXYZ".map { String($0) }

    public init(activeLetter: String, onSelectLetter: @escaping (String) -> Void) {
        self.activeLetter = activeLetter
        self.onSelectLetter = onSelectLetter
    }

    public var body: some View {
        VStack(spacing: 3) {
            ForEach(symbols, id: \.self) { letter in
                let isCurrent = activeLetter == letter
                Button {
                    onSelectLetter(letter)
                } label: {
                    Text(letter)
                        .font(.system(size: 12, weight: isCurrent ? .bold : .medium))
                        .foregroundStyle(isCurrent ? .white : .white.opacity(0.45))
                        .frame(width: 24, height: 19)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(isCurrent ? BrandTheme.accentViolet.opacity(0.35) : .clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(isCurrent ? BrandTheme.accentViolet : .clear, lineWidth: 1.2)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
    }
}
