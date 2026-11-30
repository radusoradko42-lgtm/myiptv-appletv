import SwiftUI

// MARK: - Siri Remote Optimized Live TV + EPG & TV Archive Two-Pane Guide

public struct EPGTimelineView: View {
    @Environment(AppState.self) private var appState
    @State private var focusedChannel: MediaItem?

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    public init() {}

    private var activeChannel: MediaItem? {
        focusedChannel ?? appState.visibleLiveChannels.first
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Top Category Filter Pills (Real Provider Categories!)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(appState.liveCategoryNames, id: \.self) { category in
                        CategoryFilterPill(
                            title: category,
                            isSelected: appState.selectedLiveCategory == category
                        ) {
                            appState.selectedLiveCategory = category
                            focusedChannel = nil
                        }
                    }
                }
                .padding(.horizontal, 56)
                .padding(.vertical, 8)
            }
            .focusSection()

            if appState.visibleLiveChannels.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: "tv.slash")
                        .font(.system(size: 48))
                        .foregroundStyle(.white.opacity(0.45))
                    Text("Žiadne TV stanice v tejto kategórii")
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                // Left = Clean Siri Remote Channel List | Right = Selected Channel EPG & Catch-up Archive
                HStack(alignment: .top, spacing: 30) {
                    channelListColumn
                        .frame(width: 540)
                        .focusSection()

                    epgDetailAndArchiveColumn
                        .frame(maxWidth: .infinity)
                        .focusSection()
                }
                .padding(.horizontal, 56)
                .padding(.bottom, 50)
            }
        }
        .padding(.top, 10)
    }

    // MARK: - Left Pane: Fast Vertical Channel List (1 Click = Play Live, Focus = Load EPG)

    private var channelListColumn: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 12) {
                ForEach(appState.visibleLiveChannels.prefix(250)) { channel in
                    ChannelListRowButton(
                        channel: channel,
                        isSelectedChannel: activeChannel?.id == channel.id,
                        currentProgram: appState.epgByStreamID[channel.streamID]?.first(where: \.isCurrentlyAiring)
                    ) {
                        appState.play(channel)
                    } onFocus: {
                        focusedChannel = channel
                        Task { await appState.loadEPGIfNeeded(for: channel) }
                    }
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
        }
    }

    // MARK: - Right Pane: Channel Spotlight + EPG & TV Archive List

    private var epgDetailAndArchiveColumn: some View {
        VStack(alignment: .leading, spacing: 20) {
            if let channel = activeChannel {
                let programs = appState.epgByStreamID[channel.streamID] ?? []
                let liveProgram = programs.first(where: \.isCurrentlyAiring)

                // Spotlight Liquid Glass Card
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        ArtworkImageView(urlString: channel.posterURL, contentMode: .fit)
                            .frame(width: 64, height: 64)
                            .padding(8)
                            .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 14))

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 10) {
                                Text(channel.title)
                                    .font(.system(size: 30, weight: .bold))
                                    .foregroundStyle(.white)

                                if channel.tvArchiveEnabled {
                                    Text("↺ Archív \(max(1, channel.tvArchiveDurationDays))d")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(BrandTheme.accentCyan)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 5)
                                        .background(BrandTheme.accentCyan.opacity(0.16), in: Capsule())
                                }
                            }

                            Text(liveProgram?.title ?? "Živé vysielanie • \(channel.genres.first ?? "TV")")
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(BrandTheme.accentViolet)
                                .lineLimit(1)
                        }
                        Spacer()
                    }

                    if let desc = liveProgram?.descriptionText, !desc.isEmpty {
                        Text(desc)
                            .font(.system(size: 16))
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(2)
                    }

                    HStack(spacing: 16) {
                        Button {
                            appState.play(channel)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "play.fill")
                                Text("Sledovať naživo")
                            }
                            .font(.system(size: 18, weight: .bold))
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true, horizontalPadding: 28, verticalPadding: 13))

                        if let liveProgram, channel.tvArchiveEnabled {
                            Button {
                                appState.play(channel, catchupProgram: liveProgram)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "backward.end.fill")
                                    Text("Spustiť od začiatku")
                                }
                                .font(.system(size: 18, weight: .semibold))
                            }
                            .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 24, verticalPadding: 13))
                        }
                    }
                }
                .padding(26)
                .background(LiquidGlassBackground(cornerRadius: 24))

                // EPG & Catch-up Program List
                Text("Programový sprievodca (EPG) a TV Archív")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))

                if programs.isEmpty {
                    HStack(spacing: 12) {
                        Image(systemName: "clock")
                            .foregroundStyle(.white.opacity(0.5))
                        Text("EPG program pre túto stanicu sa načítava alebo ho poskytovateľ neposiela.")
                            .font(.callout)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LiquidGlassBackground(cornerRadius: 20))
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 10) {
                            ForEach(programs) { program in
                                EPGProgramRowButton(
                                    channel: channel,
                                    program: program,
                                    timeLabel: "\(timeFormatter.string(from: program.startDate)) – \(timeFormatter.string(from: program.endDate))"
                                ) {
                                    if program.isPastCatchupAvailable || (program.isCurrentlyAiring && channel.tvArchiveEnabled) {
                                        appState.play(channel, catchupProgram: program)
                                    } else {
                                        appState.play(channel)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 4)
                    }
                }
            }
        }
    }
}

private struct ChannelListRowButton: View {
    let channel: MediaItem
    let isSelectedChannel: Bool
    let currentProgram: EPGProgram?
    let onSelect: () -> Void
    let onFocus: () -> Void

    @State private var isFocused: Bool = false

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 14) {
                ArtworkImageView(urlString: channel.posterURL, contentMode: .fit)
                    .frame(width: 52, height: 52)
                    .padding(6)
                    .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text(channel.title)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(currentProgram?.title ?? channel.genres.first ?? "Live TV")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(1)
                }

                Spacer()

                if channel.tvArchiveEnabled {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(BrandTheme.accentCyan)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .background(
                LiquidGlassBackground(
                    cornerRadius: 18,
                    isFocused: isFocused,
                    isSelected: isSelectedChannel
                )
            )
        }
        .buttonStyle(
            LiquidGlassCardButtonStyle(cornerRadius: 18) { focused in
                isFocused = focused
                if focused { onFocus() }
            }
        )
    }
}

private struct EPGProgramRowButton: View {
    let channel: MediaItem
    let program: EPGProgram
    let timeLabel: String
    let action: () -> Void

    @State private var isFocused: Bool = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Text(timeLabel)
                    .font(.system(size: 16, weight: .semibold, design: .monospaced))
                    .foregroundStyle(program.isCurrentlyAiring ? BrandTheme.accentCyan : .white.opacity(0.65))
                    .frame(width: 145, alignment: .leading)

                VStack(alignment: .leading, spacing: 4) {
                    Text(program.title)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    if program.isCurrentlyAiring {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.18)).frame(height: 4)
                                Capsule()
                                    .fill(BrandTheme.accentViolet)
                                    .frame(width: geo.size.width * program.liveProgress, height: 4)
                            }
                        }
                        .frame(height: 4)
                    }
                }

                Spacer()

                if program.isCurrentlyAiring {
                    Text("NAŽIVO")
                        .font(.system(size: 12, weight: .heavy))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(BrandTheme.accentViolet, in: Capsule())
                } else if program.isPastCatchupAvailable {
                    Label("Prehrať", systemImage: "clock.arrow.circlepath")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(BrandTheme.accentCyan)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(
                LiquidGlassBackground(
                    cornerRadius: 16,
                    isFocused: isFocused,
                    isSelected: program.isCurrentlyAiring
                )
            )
        }
        .buttonStyle(
            LiquidGlassCardButtonStyle(cornerRadius: 16) { focused in
                isFocused = focused
            }
        )
    }
}
