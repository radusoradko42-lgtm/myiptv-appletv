import SwiftUI
import UIKit
import AVKit

#if canImport(VLCKit)
import VLCKit
#endif

// MARK: - Liquid Glass Hybrid TVVLCKit & AVPlayer Engine with Easy Siri Remote Channel Zapping

public enum ActivePlayerBackend: String, CaseIterable, Identifiable {
    case vlcEngine = "TVVLCKit HW (.ts / MKV)"
    case nativeAVPlayer = "Apple AVKit (HLS)"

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
    @State private var showQuickChannelDrawer: Bool = false
    @State private var playbackErrorText: String?

    public init(request: AppState.PlaybackRequest) {
        self.request = request
    }

    public var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            playerSurface
                .ignoresSafeArea()

            // Invisible Siri Remote Surface when OSD is hidden: Click = Open OSD, Up/Down = Zap Live Channel!
            if !showOSDOverlay && !showQuickChannelDrawer {
                Button {
                    withAnimation(.easeOut(duration: 0.22)) {
                        showOSDOverlay = true
                    }
                } label: {
                    Color.clear
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(SilentFullscreenButtonStyle())
                .onMoveCommand { direction in
                    guard request.item.kind == .live else {
                        withAnimation(.easeOut(duration: 0.22)) { showOSDOverlay = true }
                        return
                    }
                    switch direction {
                    case .up:
                        zapLiveChannel(offset: -1)
                    case .down:
                        zapLiveChannel(offset: 1)
                    case .left, .right:
                        withAnimation(.spring(duration: 0.28)) { showQuickChannelDrawer = true }
                    @unknown default:
                        break
                    }
                }
            }

            if showOSDOverlay {
                osdOverlay
                    .transition(.opacity)
            }

            if showQuickChannelDrawer && request.item.kind == .live {
                quickChannelZapperDrawer
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .onAppear {
            configureInitialEngine()
            scheduleAutoHideOSD()
        }
        .onDisappear {
            saveProgressAndCleanup()
        }
        .onExitCommand {
            if showQuickChannelDrawer {
                withAnimation(.spring(duration: 0.25)) { showQuickChannelDrawer = false }
            } else if showOSDOverlay {
                withAnimation(.easeOut(duration: 0.20)) { showOSDOverlay = false }
            } else {
                dismiss()
            }
        }
        .onPlayPauseCommand {
            togglePlayPause()
            withAnimation(.easeOut(duration: 0.20)) { showOSDOverlay = true }
        }
    }

    // MARK: - Video Surface

    @ViewBuilder
    private var playerSurface: some View {
        #if canImport(VLCKit)
        if backend == .vlcEngine {
            TVVLCPlayerRepresentable(
                url: request.streamURL,
                subtitleURLs: request.externalSubtitles.map(\.url),
                startPosition: request.startPositionSeconds,
                isLive: request.item.kind == .live && request.catchupProgram == nil,
                onTimeUpdate: { pos, dur in
                    currentPosition = pos
                    totalDuration = max(1, dur)
                },
                onErrorFallback: { errMessage in
                    playbackErrorText = "Prepínam na AVKit (\(errMessage))"
                    switchToNativeAVPlayerFallback()
                }
            )
            .id(request.id)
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
                .tint(BrandTheme.accentViolet)
        }
    }

    // MARK: - Dark Smoked Liquid Glass OSD Overlay

    private var osdOverlay: some View {
        VStack {
            // Top Info Bar
            HStack(alignment: .center, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        if let catchup = request.catchupProgram {
                            Text("↺ TV ARCHÍV • \(catchup.title)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(BrandTheme.accentCyan)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(BrandTheme.accentCyan.opacity(0.18), in: Capsule())
                        } else if request.item.kind == .live {
                            Text("● NAŽIVO")
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.red.opacity(0.85), in: Capsule())
                        }

                        Text("\(request.sourceBadge) • \(backend.rawValue)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Color.white.opacity(0.10), in: Capsule())
                    }

                    Text(request.item.title)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    if request.item.kind == .live {
                        Text("Tip: Keď je panel skrytý, šípky Hore/Dole okamžite prepínajú kanály")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.58))
                    }
                }

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Label("Ukončiť", systemImage: "xmark")
                        .font(.callout.weight(.bold))
                }
                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 22, verticalPadding: 12))
            }
            .padding(28)
            .background(LiquidGlassBackground(cornerRadius: 26))
            .padding(.horizontal, 44)
            .padding(.top, 34)
            .focusSection()

            Spacer()

            // Bottom Liquid Glass Controls
            VStack(spacing: 16) {
                if let err = playbackErrorText {
                    Text(err)
                        .font(.footnote)
                        .foregroundStyle(.yellow)
                }

                if request.item.kind != .live || request.catchupProgram != nil {
                    VStack(spacing: 8) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.20)).frame(height: 7)
                                Capsule()
                                    .fill(BrandTheme.accentViolet)
                                    .frame(width: geo.size.width * min(max(currentPosition / totalDuration, 0.01), 1.0), height: 7)
                            }
                        }
                        .frame(height: 7)

                        HStack {
                            Text(formatSeconds(currentPosition))
                            Spacer()
                            Text("-\(formatSeconds(max(0, totalDuration - currentPosition)))")
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.72))
                    }
                }

                HStack(spacing: 14) {
                    if request.item.kind == .live {
                        Button {
                            withAnimation(.spring(duration: 0.28)) {
                                showQuickChannelDrawer.toggle()
                            }
                        } label: {
                            Label("Zoznam staníc", systemImage: "list.tv")
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))

                        Button {
                            zapLiveChannel(offset: -1)
                        } label: {
                            Label("Predch. kanál", systemImage: "chevron.up")
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle())

                        Button {
                            zapLiveChannel(offset: 1)
                        } label: {
                            Label("Ďalší kanál", systemImage: "chevron.down")
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle())
                    }

                    if request.item.kind == .live,
                       let currentProgram = appState.epgByStreamID[request.item.streamID]?.first(where: \.isCurrentlyAiring),
                       request.catchupProgram == nil,
                       request.item.tvArchiveEnabled {
                        Button {
                            appState.play(request.item, catchupProgram: currentProgram)
                        } label: {
                            Label("Od začiatku", systemImage: "backward.end.fill")
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle())
                    }

                    Button {
                        toggleEngineManually()
                    } label: {
                        Label(
                            backend == .vlcEngine ? "Engine: TVVLCKit → AVKit" : "Engine: AVKit → TVVLCKit",
                            systemImage: "cpu"
                        )
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle())

                    Spacer()

                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            showOSDOverlay = false
                        }
                    } label: {
                        Label("Skryť", systemImage: "chevron.down")
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle())
                }
            }
            .padding(28)
            .background(LiquidGlassBackground(cornerRadius: 26))
            .padding(.horizontal, 44)
            .padding(.bottom, 34)
            .focusSection()
        }
    }

    // MARK: - Dark Smoked Liquid Glass Quick Channel Drawer

    private var quickChannelZapperDrawer: some View {
        HStack {
            Spacer()
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Rýchly výber stanice")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        withAnimation(.spring(duration: 0.25)) { showQuickChannelDrawer = false }
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 14, verticalPadding: 10))
                }

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(appState.visibleLiveChannels.prefix(150)) { channel in
                            Button {
                                showQuickChannelDrawer = false
                                appState.play(channel)
                            } label: {
                                HStack(spacing: 12) {
                                    Circle()
                                        .fill(channel.id == request.item.id ? BrandTheme.accentCyan : Color.white.opacity(0.25))
                                        .frame(width: 9, height: 9)
                                    Text(channel.title)
                                        .font(.callout.weight(.semibold))
                                        .lineLimit(1)
                                    Spacer()
                                }
                            }
                            .buttonStyle(LiquidGlassPillButtonStyle(isSelected: channel.id == request.item.id, horizontalPadding: 18, verticalPadding: 12))
                        }
                    }
                }
            }
            .padding(30)
            .frame(width: 500)
            .background(LiquidGlassBackground(cornerRadius: 28))
            .padding(28)
            .focusSection()
        }
    }

    // MARK: - Helpers & Channel Zapping

    private func zapLiveChannel(offset: Int) {
        let channels = appState.visibleLiveChannels
        guard !channels.isEmpty else { return }
        let currentIdx = channels.firstIndex(where: { $0.id == request.item.id }) ?? 0
        let nextIdx = (currentIdx + offset + channels.count) % channels.count
        appState.play(channels[nextIdx])
    }

    private func scheduleAutoHideOSD() {
        Task {
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            if !showQuickChannelDrawer {
                withAnimation(.easeOut(duration: 0.3)) {
                    showOSDOverlay = false
                }
            }
        }
    }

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
        let asset = AVURLAsset(url: url, options: [
            "AVURLAssetHTTPHeaderFieldsKey": ["User-Agent": "IPTVSmartersPro/1.1.1"]
        ])
        let playerItem = AVPlayerItem(asset: asset)
        let player = AVPlayer(playerItem: playerItem)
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

private struct SilentFullscreenButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

// MARK: - Native Apple TV AVPlayerViewController Bridge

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

// MARK: - TVVLCKit (VLCMediaPlayer) Bridge with Unsecured HTTP & User-Agent Support

#if canImport(VLCKit)
private struct TVVLCPlayerRepresentable: UIViewControllerRepresentable {
    let url: URL
    let subtitleURLs: [URL]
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
            "network-caching": isLive ? 1500 : 2500,
            "http-user-agent": "Mozilla/5.0 (AppleTV; tvOS 17.0)",
            "http-reconnect": 1,
            "deinterlace": isLive ? 1 : 0
        ])
        player.media = media
        for (idx, subURL) in subtitleURLs.enumerated() {
            _ = player.addPlaybackSlave(subURL, type: .subtitle, enforce: idx == 0)
        }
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
