import SwiftUI

// MARK: - Effortless Liquid Glass Xtream Codes Login (QR Mobile Pairing + Smart TV Input)

public struct XtreamLoginView: View {
    @Environment(AppState.self) private var appState
    public var showCancelButton: Bool = false
    public var onCancel: (() -> Void)? = nil

    @State private var displayName: String = ""
    @State private var m3uQuickLink: String = ""
    @State private var serverURL: String = "http://"
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var preferMPEGTS: Bool = true
    @State private var localError: String?

    public init(showCancelButton: Bool = false, onCancel: (() -> Void)? = nil) {
        self.showCancelButton = showCancelButton
        self.onCancel = onCancel
    }

    public var body: some View {
        ZStack {
            // Deep Obsidian + Ambient Liquid Aurora Glow
            BrandTheme.deepBackground.ignoresSafeArea()

            Circle()
                .fill(BrandTheme.accentViolet.opacity(0.22))
                .frame(width: 780, height: 780)
                .blur(radius: 160)
                .offset(x: -380, y: -220)

            Circle()
                .fill(BrandTheme.accentCyan.opacity(0.14))
                .frame(width: 640, height: 640)
                .blur(radius: 150)
                .offset(x: 440, y: 240)

            VStack(spacing: 32) {
                // Header
                HStack {
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(BrandTheme.accentViolet.opacity(0.26))
                            .frame(width: 46, height: 46)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(BrandTheme.accentViolet, lineWidth: 2)
                            )
                            .overlay(
                                Image(systemName: "play.fill")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            Text("myiptv.")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Prihlásenie Live TV (iba TV stanice bez VOD balastu) + Prehraj.to")
                                .font(.system(size: 16))
                                .foregroundStyle(.white.opacity(0.62))
                        }
                    }

                    Spacer()

                    if !showCancelButton {
                        Button {
                            appState.skippedInitialXtreamLogin = true
                            appState.selectedTab = .prehrajTo
                        } label: {
                            Label("Preskočiť rovno na Prehraj.to", systemImage: "play.rectangle.fill")
                                .font(.system(size: 17, weight: .semibold))
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle())
                    }

                    if showCancelButton, let onCancel {
                        Button {
                            onCancel()
                        } label: {
                            Label("Späť", systemImage: "xmark")
                                .font(.system(size: 18, weight: .semibold))
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle())
                    }
                }
                .padding(.horizontal, 70)

                // Two-Column Liquid Glass Layout: Left = QR Mobile Pairing, Right = Direct Remote Input
                HStack(alignment: .top, spacing: 36) {
                    qrPairingCard
                        .frame(width: 520)
                        .focusSection()

                    directLoginCard
                        .frame(maxWidth: .infinity)
                        .focusSection()
                }
                .padding(.horizontal, 70)
            }
            .padding(.vertical, 44)
        }
        .onAppear {
            appState.pairingServer.start()
        }
    }

    // MARK: - Left Card: Scan QR with iPhone / Android / Windows Browser

    private var qrPairingCard: some View {
        VStack(alignment: .center, spacing: 20) {
            HStack(spacing: 8) {
                Image(systemName: "qrcode.viewfinder")
                    .foregroundStyle(BrandTheme.accentCyan)
                Text("NAJRÝCHLEJŠIE CEZ MOBIL / PC")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(BrandTheme.accentCyan)
            }

            Text("Prihlásenie bez písania na ovládači")
                .font(.system(size: 25, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)

            if let urlStr = appState.pairingServer.pairingURLString,
               let qrImg = RemotePairingServer.makeQRCodeImage(from: urlStr) {
                Image(uiImage: qrImg)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 230, height: 230)
                    .padding(16)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: BrandTheme.accentViolet.opacity(0.4), radius: 20)

                VStack(spacing: 6) {
                    Text("Naskenuj QR kód mobilom alebo otvor v prehliadači:")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.68))
                        .multilineTextAlignment(.center)

                    Text(urlStr)
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(LiquidGlassBackground(cornerRadius: 12, isSelected: true))
                }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "wifi")
                        .font(.system(size: 42))
                        .foregroundStyle(BrandTheme.accentViolet)
                    Text("Uisti sa, že Apple TV je pripojená k domácej Wi-Fi alebo Ethernet sieti.")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 40)
            }

            Text("V mobile môžeš skopírovať a vložiť meno, heslo aj nezabezpečenú http:// adresu alebo celú M3U linku jedným klikom.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.54))
                .multilineTextAlignment(.center)
        }
        .padding(34)
        .background(LiquidGlassBackground(cornerRadius: 28))
    }

    // MARK: - Right Card: Smart Direct Input on TV (or via iPhone Apple TV Remote Keyboard)

    private var directLoginCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Priame zadanie údajov na TV")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(.white)

            // Quick Prefix / Port Helper Chips for Siri Remote
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    Text("Rýchle vloženie:")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.58))

                    ForEach(["http://", "https://", ":8080", ":80", ":25461", ":8000"], id: \.self) { token in
                        Button {
                            applyServerQuickToken(token)
                        } label: {
                            Text(token)
                                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 16, verticalPadding: 8))
                    }
                }
            }

            // Server URL Field
            VStack(alignment: .leading, spacing: 6) {
                Text("Server URL (podporuje http:// aj https://)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))

                TextField("http://server.poskytovatel.tv:8080", text: $serverURL)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .onChange(of: serverURL) { _, newValue in
                        if let parsed = XtreamCredentialsParser.parseM3ULink(newValue) {
                            serverURL = parsed.serverURL
                            username = parsed.username
                            password = parsed.password
                        }
                    }
            }

            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Používateľské meno (Username)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))

                    TextField("username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Heslo (Password)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))

                    SecureField("password", text: $password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                }
            }

            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Vlastný názov účtu (voliteľné)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))

                    TextField("Môj IPTV", text: $displayName)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Alebo vlož celú M3U URL linku")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))

                    TextField("http://host:8080/get.php?username=...", text: $m3uQuickLink)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .onChange(of: m3uQuickLink) { _, val in
                            if let parsed = XtreamCredentialsParser.parseM3ULink(val) {
                                serverURL = parsed.serverURL
                                username = parsed.username
                                password = parsed.password
                            }
                        }
                }
            }

            if let errorMsg = localError ?? appState.lastSyncError {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(errorMsg)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.58))
                        .lineLimit(2)
                }
                .padding(.top, 4)
            }

            if appState.isSyncing {
                HStack(spacing: 14) {
                    ProgressView()
                        .tint(BrandTheme.accentViolet)
                    Text(appState.syncStatusMessage.isEmpty ? "Pripájam a sťahujem playlist…" : appState.syncStatusMessage)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.top, 6)
            } else {
                HStack(spacing: 16) {
                    Button {
                        submitLogin()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "bolt.horizontal.circle.fill")
                                .font(.system(size: 20))
                            Text("Prihlásiť sa a načítať TV")
                                .font(.system(size: 20, weight: .bold))
                        }
                    }
                    .buttonStyle(
                        LiquidGlassPillButtonStyle(
                            prominentViolet: true,
                            horizontalPadding: 34,
                            verticalPadding: 16
                        )
                    )

                    Button {
                        preferMPEGTS.toggle()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: preferMPEGTS ? "checkmark.circle.fill" : "circle")
                            Text(preferMPEGTS ? "Live formát: MPEG-TS (.ts)" : "Live formát: HLS (.m3u8)")
                                .font(.system(size: 16, weight: .medium))
                        }
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(isSelected: preferMPEGTS, horizontalPadding: 22, verticalPadding: 15))
                }
                .padding(.top, 6)
            }
        }
        .padding(34)
        .background(LiquidGlassBackground(cornerRadius: 28))
        .environment(\.colorScheme, .dark)
    }

    private func applyServerQuickToken(_ token: String) {
        if token == "http://" || token == "https://" {
            let stripped = serverURL
                .replacingOccurrences(of: "https://", with: "")
                .replacingOccurrences(of: "http://", with: "")
            serverURL = token + stripped
        } else if !serverURL.hasSuffix(token) {
            serverURL += token
        }
    }

    private func submitLogin() {
        localError = nil
        Task {
            do {
                try await appState.loginAndSyncNewProvider(
                    displayName: displayName,
                    serverURL: serverURL,
                    username: username,
                    password: password,
                    m3uLink: m3uQuickLink,
                    preferMPEGTS: preferMPEGTS
                )
            } catch {
                localError = error.localizedDescription
            }
        }
    }
}
