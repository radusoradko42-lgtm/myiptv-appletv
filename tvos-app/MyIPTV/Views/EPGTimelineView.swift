import SwiftUI

// MARK: - Interactive Live TV EPG Timeline & Catch-up (TV Archive) Guide

public struct EPGTimelineView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedChannel: MediaItem?
    @State private var selectedProgram: EPGProgram?

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            // Selected Channel & Program Preview Header
            previewBanner

            // Category Filter Pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(["All", "SK & CZ", "Sports", "Movies"], id: \.self) { category in
                        CategoryFilterPill(
                            title: category,
                            isSelected: appState.selectedLiveCategory == category
                        ) {
                            appState.selectedLiveCategory = category
                        }
                    }
                }
                .padding(.horizontal, 60)
            }

            // EPG Channel + Horizontal Timeline Matrix
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(appState.visibleLiveChannels) { channel in
                        channelEPGRow(channel)
                            .task {
                                await appState.loadEPGIfNeeded(for: channel)
                            }
                    }
                }
                .padding(.horizontal, 60)
                .padding(.bottom, 80)
            }
        }
        .onAppear {
            if selectedChannel == nil {
                selectedChannel = appState.visibleLiveChannels.first
                if let ch = selectedChannel {
                    selectedProgram = appState.epgByStreamID[ch.streamID]?.first(where: \.isCurrentlyAiring)
                }
            }
        }
    }

    private var previewBanner: some View {
        let channel = selectedChannel ?? appState.visibleLiveChannels.first
        let program = selectedProgram ?? channel.flatMap { appState.epgByStreamID[$0.streamID]?.first(where: \.isCurrentlyAiring) }

        return HStack(alignment: .bottom, spacing: 32) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Text(channel?.title ?? "Live TV")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color(red: 0.62, green: 0.50, blue: 1.0))

                    if channel?.tvArchiveEnabled == true {
                        Label("7-dňový TV Archív", systemImage: "clock.arrow.circlepath")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Color.white.opacity(0.12), in: Capsule())
                    }
                }

                Text(program?.title ?? "Živé vysielanie")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(.white)

                Text(program?.descriptionText ?? channel?.synopsis ?? "")
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(2)
                    .frame(maxWidth: 820, alignment: .leading)

                HStack(spacing: 16) {
                    if let channel {
                        Button {
                            appState.play(channel)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "play.fill")
                                Text("Sledovať naživo")
                            }
                            .font(.headline)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 14)
                            .background(Color(red: 0.45, green: 0.30, blue: 1.0), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        if let program, program.hasArchive {
                            Button {
                                appState.play(channel, catchupProgram: program)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "clock.arrow.circlepath")
                                    Text(program.isCurrentlyAiring ? "Spustiť od začiatku" : "Prehrať z archívu")
                                }
                                .font(.headline)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                                .background(Color.white.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.top, 6)
            }

            Spacer()
        }
        .padding(.horizontal, 60)
        .padding(.top, 12)
    }

    private func channelEPGRow(_ channel: MediaItem) -> some View {
        let programs = appState.epgByStreamID[channel.streamID] ?? DemoCatalog.sampleEPG(for: channel.streamID)

        return HStack(spacing: 18) {
            // Left Channel Header Cell
            Button {
                selectedChannel = channel
                appState.play(channel)
            } label: {
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(red: 0.49, green: 0.36, blue: 1.0).opacity(0.22))
                        .frame(width: 48, height: 48)
                        .overlay(
                            Image(systemName: "tv.fill")
                                .foregroundStyle(Color(red: 0.68, green: 0.58, blue: 1.0))
                        )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(channel.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(channel.providerName)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                    }
                    Spacer()
                }
                .padding(.horizontal, 18)
                .frame(width: 310, height: 86)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            // Right Horizontal Program Slots
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(programs) { program in
                        programSlotButton(channel: channel, program: program)
                    }
                }
            }
        }
    }

    private func programSlotButton(channel: MediaItem, program: EPGProgram) -> some View {
        let isLive = program.isCurrentlyAiring
        let isSelected = selectedProgram?.id == program.id

        return Button {
            selectedChannel = channel
            selectedProgram = program
            appState.ambientBackdropURL = channel.backdropURL
            if program.isPastCatchupAvailable {
                appState.play(channel, catchupProgram: program)
            } else {
                appState.play(channel)
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("\(timeFormatter.string(from: program.startDate)) – \(timeFormatter.string(from: program.endDate))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(isLive ? Color(red: 0.72, green: 0.62, blue: 1.0) : .white.opacity(0.6))

                    if isLive {
                        Text("NAŽIVO")
                            .font(.system(size: 11, weight: .heavy))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color(red: 0.49, green: 0.36, blue: 1.0), in: Capsule())
                    } else if program.isPastCatchupAvailable {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    Spacer()
                }

                Text(program.title)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                if isLive {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.16)).frame(height: 4)
                            Capsule()
                                .fill(Color(red: 0.49, green: 0.36, blue: 1.0))
                                .frame(width: geo.size.width * program.liveProgress, height: 4)
                        }
                    }
                    .frame(height: 4)
                } else {
                    Spacer(minLength: 4)
                }
            }
            .padding(14)
            .frame(width: 320, height: 86, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isLive ? Color(red: 0.49, green: 0.36, blue: 1.0).opacity(0.20) : Color.white.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        isSelected ? Color(red: 0.56, green: 0.42, blue: 1.0) : (isLive ? Color(red: 0.49, green: 0.36, blue: 1.0).opacity(0.55) : Color.white.opacity(0.08)),
                        lineWidth: isSelected ? 2.5 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
