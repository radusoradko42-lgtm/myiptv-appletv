import SwiftUI
import UIKit
import AVKit

#if canImport(VLCKit)
import VLCKit
#endif

// MARK: - Hybrid TVVLCKit (FFmpeg/LibVLC HW • .ts / MKV / AC3 / DTS) & Native AVPlayerViewController Engine

public enum ActivePlayerBackend: String, CaseIterable, Identifiable {
    case vlcEngine = "TVVLCKit (HW • .ts / MKV / DTS)"
    case nativeAVPlayer = "Apple AVKit (HLS / Dolby Vision)"

    public var id: String { rawValue }
}

public struct UnifiedVideoPlayerView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    public let request: AppState.PlaybackRequest

    @State private var backend: ActivePlayerBackend = .vlcEngine
    @State private var avPlayer: AVPlayer?
    @State private var currentPosition: Double = 0
    @State private var totalDuration: Double = 1
    @State private var showOSDOverlay: Bool = true
    @State private var showTrackSheet: Bool = false
    @State private var showQuickChannelDrawer: Bool = false
    @State private var selectedAudioTrack: String = "Originál (Dolby Audio)"
    @State private var selectedSubtitleTrack: String = "Slovenské (UTF-8)"
    @State private var playbackErrorText: String?

    public init(request: AppState.PlaybackRequest) {
        self.request = request
    }

    public var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            playerSurface
                .ignoresSafeArea()

            if showOSDOverlay {
                osdOverlay
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            if showQuickChannelDrawer && request.item.kind == .live {
                quickChannelZapperDrawer
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .onAppear {
            configureInitialEngine()
        }
        .onDisappear {
            saveProgressAndCleanup()
        }
        .onExitCommand {
            if showQuickChannelDrawer {
                withAnimation(.spring(duration: 0.28)) { showQuickChannelDrawer = false }
            } else if showOSDOverlay {
                withAnimation(.easeOut(duration: 0.22)) { showOSDOverlay = false }
            } else {
                dismiss()
            }
        }
        .onPlayPauseCommand {
            togglePlayPause()
        }
        .sheet(isPresented: $showTrackSheet) {
            audioSubtitleTrackSelector
        }
    }

    // MARK: - Video Surface

    @ViewBuilder
    private var playerSurface: some View {
        #if canImport(VLCKit)
        if backend == .vlcEngine {
            TVVLCPlayerRepresentable(
                url: request.streamURL,
                startPosition: request.startPositionSeconds,
                isLive: request.item.kind == .live && request.catchupProgram == nil,
                onTimeUpdate: { pos, dur in
                    currentPosition = pos
                    totalDuration = max(1, dur)
                },
                onErrorFallback: { errMessage in
                    playbackErrorText = "TVVLCKit fallback → AVKit (\(errMessage))"
                    switchToNativeAVPlayerFallback()
                }
            )
        } else {
            nativeAVPlayerView
        }
        #else
        nativeAVPlayerView
        #endif
    }

    @ViewBuilder
    private var nativeAVPlayerView: some View {
        if let avPlayer {
            TVOSAVPlayerRepresentable(player: avPlayer)
        } else {
            ProgressView("Načítavam stream…")
                .tint(Color(red: 0.49, green: 0.36, blue: 1.0))
        }
    }

    // MARK: - Modern Apple TV OSD Overlay

    private var osdOverlay: some View {
        VStack {
            HStack(alignment: .top, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        if let catchup = request.catchupProgram {
                            Label("TV ARCHÍV", systemImage: "clock.arrow.circlepath")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.orange.opacity(0.9), in: Capsule())
                            Text(catchup.title)
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.9))
                        } else if request.item.kind == .live {
                            Label("LIVE", systemImage: "dot.radiowaves.left.and.right")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.red.opacity(0.9), in: Capsule())
                        }

                        Text(backend == .vlcEngine ? "TVVLCKit HW" : "AVKit Native")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(.ultraThinMaterial, in: Capsule())
                    }

                    Text(request.item.title)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("\(request.item.providerName) • \(request.streamURL.pathExtension.uppercased())")
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.72))
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Label("Zavrieť", systemImage: "xmark")
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(.white.opacity(0.16))
            }
            .padding(44)
            .background(
                LinearGradient(
                    colors: [.black.opacity(0.82), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            Spacer()

            VStack(spacing: 18) {
                if let err = playbackErrorText {
                    Text(err)
                        .font(.footnote)
                        .foregroundStyle(.yellow)
                }

                if request.item.kind != .live || request.catchupProgram != nil {
                    VStack(spacing: 8) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(.white.opacity(0.22))
                                    .frame(height: 8)
                                Capsule()
                                    .fill(Color(red: 0.49, green: 0.36, blue: 1.0))
                                    .frame(width: geo.size.width * min(max(currentPosition / totalDuration, 0.01), 1.0), height: 8)
                            }
                        }
                        .frame(height: 8)

                        HStack {
                            Text(formatSeconds(currentPosition))
                            Spacer()
                            Text("-\(formatSeconds(max(0, totalDuration - currentPosition)))")
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.78))
                    }
                }

                HStack(spacing: 16) {
                    if request.item.kind == .live,
                       let currentProgram = appState.epgByStreamID[request.item.streamID]?.first(where: \.isCurrentlyAiring),
                       request.catchupProgram == nil,
                       request.item.tvArchiveEnabled {
                        Button {
                            appState.play(request.item, catchupProgram: currentProgram)
                        } label: {
                            Label("Od začiatku", systemImage: "backward.end.fill")
                        }
                    }

                    if request.item.kind == .live {
                        Button {
                            withAnimation(.spring(duration: 0.3)) {
                                showQuickChannelDrawer.toggle()
                            }
                        } label: {
                            Label("Kanály & EPG", systemImage: "list.and.film")
                        }
                    }

                    Button {
                        showTrackSheet = true
                    } label: {
                        Label("Audio & Titulky", systemImage: "captions.bubble")
                    }

                    Button {
                        toggleEngineManually()
                    } label: {
                        Label(
                            backend == .vlcEngine ? "Prepnúť na AVPlayer" : "Prepnúť na TVVLCKit",
                            systemImage: "cpu"
                        )
                    }

                    Spacer()

                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            showOSDOverlay = false
                        }
                    } label: {
                        Label("Skryť panel", systemImage: "chevron.down")
                    }
                }
            }
            .padding(44)
            .background(
                LinearGradient(
                    colors: [.clear, .black.opacity(0.88)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }

    // MARK: - Live TV Quick Channel Zapper Drawer

    private var quickChannelZapperDrawer: some View {
        HStack {
            Spacer()
            VStack(alignment: .leading, spacing: 18) {
                Text("Rýchle prepnutie kanála")
                    .font(.title3.bold())
                    .foregroundStyle(.white)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(appState.visibleLiveChannels) { channel in
                            let nowPlaying = appState.epgByStreamID[channel.streamID]?.first(where: \.isCurrentlyAiring)
                            Button {
                                appState.play(channel)
                            } label: {
                                HStack(spacing: 14) {
                                    Circle()
                                        .fill(channel.id == request.item.id ? Color(red: 0.49, green: 0.36, blue: 1.0) : .white.opacity(0.2))
                                        .frame(width: 10, height: 10)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(channel.title)
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                        if let nowPlaying {
                                            Text(nowPlaying.title)
                                                .font(.caption)
                                                .foregroundStyle(.white.opacity(0.7))
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(14)
                                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(32)
            .frame(width: 480)
            .background(.ultraThinMaterial)
        }
    }

    private var audioSubtitleTrackSelector: some View {
        NavigationStack {
            List {
                Section("Zvuková stopa (Audio)") {
                    ForEach(["Originál (Dolby Audio)", "Slovenský dabing (AC3 5.1)", "Český dabing (AAC)"], id: \.self) { track in
                        Button {
                            selectedAudioTrack = track
                        } label: {
                            HStack {
                                Text(track)
                                Spacer()
                                if selectedAudioTrack == track {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
                Section("Titulky (Subtitles)") {
                    ForEach(["Vypnuté", "Slovenské (UTF-8)", "České", "English (SDH)"], id: \.self) { sub in
                        Button {
                            selectedSubtitleTrack = sub
                        } label: {
                            HStack {
                                Text(sub)
                                Spacer()
                                if selectedSubtitleTrack == sub {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Audio & Titulky")
        }
    }

    // MARK: - Engine Lifecycle

    private func configureInitialEngine() {
        let ext = request.streamURL.pathExtension.lowercased()
        let needsFFmpegVLC = (ext == "ts" || ext == "mkv" || ext == "avi")
        if appState.preferKSPlayerEngine || needsFFmpegVLC {
            #if canImport(VLCKit)
            backend = .vlcEngine
            #else
            switchToNativeAVPlayerFallback()
            #endif
        } else {
            switchToNativeAVPlayerFallback()
        }
    }

    private func switchToNativeAVPlayerFallback() {
        backend = .nativeAVPlayer
        let url = request.fallbackHLSURL ?? request.streamURL
        let player = AVPlayer(url: url)
        if request.startPositionSeconds > 5 {
            let target = CMTime(seconds: request.startPositionSeconds, preferredTimescale: 600)
            player.seek(to: target)
        }
        player.play()
        self.avPlayer = player
    }

    private func toggleEngineManually() {
        if backend == .vlcEngine {
            switchToNativeAVPlayerFallback()
        } else {
            avPlayer?.pause()
            avPlayer = nil
            backend = .vlcEngine
        }
    }

    private func togglePlayPause() {
        guard let avPlayer else { return }
        if avPlayer.timeControlStatus == .playing {
            avPlayer.pause()
        } else {
            avPlayer.play()
        }
    }

    private func saveProgressAndCleanup() {
        if let avPlayer {
            let pos = avPlayer.currentTime().seconds
            let dur = avPlayer.currentItem?.duration.seconds ?? Double((request.item.durationMinutes ?? 120) * 60)
            if pos.isFinite && dur.isFinite && dur > 0 {
                appState.updatePlaybackProgress(for: request.item, positionSeconds: pos, durationSeconds: dur)
            }
            avPlayer.pause()
        } else if currentPosition > 0 {
            appState.updatePlaybackProgress(for: request.item, positionSeconds: currentPosition, durationSeconds: totalDuration)
        }
    }

    private func formatSeconds(_ value: Double) -> String {
        guard value.isFinite && value >= 0 else { return "00:00" }
        let total = Int(value)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%02d:%02d", m, s)
    }
}

// MARK: - Native Apple TV AVPlayerViewController Bridge (HDR / Frame-Rate Match)

private struct TVOSAVPlayerRepresentable: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.appliesPreferredDisplayCriteriaAutomatically = true
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        if uiViewController.player !== player {
            uiViewController.player = player
        }
    }
}

// MARK: - TVVLCKit (VLCMediaPlayer) UIViewControllerRepresentable Bridge for tvOS

#if canImport(VLCKit)
private struct TVVLCPlayerRepresentable: UIViewControllerRepresentable {
    let url: URL
    let startPosition: Double
    let isLive: Bool
    let onTimeUpdate: (Double, Double) -> Void
    let onErrorFallback: (String) -> Void

    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        vc.view.backgroundColor = .black

        let player = VLCMediaPlayer()
        player.drawable = vc.view

        let media = VLCMedia(url: url)
        media.addOptions([
            "network-caching": isLive ? 1400 : 2500,
            "deinterlace": isLive ? 1 : 0
        ])
        player.media = media
        player.play()

        context.coordinator.attach(player: player, startPosition: startPosition)
        return vc
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}

    static func dismantleUIViewController(_ uiViewController: UIViewController, coordinator: Coordinator) {
        coordinator.stop()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onTimeUpdate: onTimeUpdate, onErrorFallback: onErrorFallback)
    }

    final class Coordinator: NSObject {
        private var player: VLCMediaPlayer?
        private var timer: Timer?
        private var didApplyInitialSeek = false
        private var targetStartSeconds: Double = 0
        let onTimeUpdate: (Double, Double) -> Void
        let onErrorFallback: (String) -> Void

        init(onTimeUpdate: @escaping (Double, Double) -> Void, onErrorFallback: @escaping (String) -> Void) {
            self.onTimeUpdate = onTimeUpdate
            self.onErrorFallback = onErrorFallback
        }

        func attach(player: VLCMediaPlayer, startPosition: Double) {
            self.player = player
            self.targetStartSeconds = startPosition

            self.timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                guard let self, let player = self.player else { return }

                if player.state == .error {
                    self.stop()
                    self.onErrorFallback("Stream vyžaduje AVKit fallback")
                    return
                }

                let curMs = Double(player.time.intValue)
                let totalMs = Double(player.media?.length.intValue ?? 0)

                if !self.didApplyInitialSeek && self.targetStartSeconds > 5 && totalMs > 1000 {
                    let fraction = Float(min(max((self.targetStartSeconds * 1000.0) / totalMs, 0), 0.95))
                    player.position = fraction
                    self.didApplyInitialSeek = true
                }

                if curMs > 0 {
                    let curSec = curMs / 1000.0
                    let totSec = max(curSec, totalMs / 1000.0)
                    self.onTimeUpdate(curSec, totSec)
                }
            }
        }

        func stop() {
            timer?.invalidate()
            timer = nil
            player?.stop()
            player = nil
        }
    }
}
#endif
