import Foundation
import Darwin
import Network
import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

// MARK: - Local Wi-Fi Web Pairing Server (Supports BOTH Xtream Live TV AND Prehraj.to Premium Login via QR!)

public struct PairedCredentialsPayload: Sendable {
    public let mode: String // "xtream" or "prehrajto"
    public let displayName: String
    public let serverURL: String
    public let username: String
    public let password: String
    public let m3uURL: String
    public let prehrajEmail: String
    public let prehrajPassword: String
}

@MainActor
public final class RemotePairingServer {
    private var listener: NWListener?
    public private(set) var pairingURLString: String?
    public var onCredentialsReceived: ((PairedCredentialsPayload) async -> Result<String, Error>)?

    public init() {}

    public func start(port: UInt16 = 8089) {
        stop()
        guard let nwPort = NWEndpoint.Port(rawValue: port),
              let newListener = try? NWListener(using: .tcp, on: nwPort) else {
            return
        }

        if let ip = Self.localWiFiIPv4() {
            self.pairingURLString = "http://\(ip):\(port)"
        } else {
            self.pairingURLString = nil
        }

        newListener.newConnectionHandler = { [weak self] connection in
            Task { @MainActor in
                self?.handleConnection(connection)
            }
        }
        newListener.start(queue: .main)
        self.listener = newListener
    }

    public func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: .main)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self, let data, let rawRequest = String(data: data, encoding: .utf8) else {
                connection.cancel()
                return
            }
            Task { @MainActor in
                await self.processHTTPRequest(rawRequest, on: connection)
            }
        }
    }

    private func processHTTPRequest(_ request: String, on connection: NWConnection) async {
        let lines = request.components(separatedBy: "\r\n")
        let firstLine = lines.first ?? ""

        if firstLine.hasPrefix("POST /login") {
            let bodyPart = request.components(separatedBy: "\r\n\r\n").dropFirst().joined(separator: "\r\n\r\n")
            let params = Self.parseFormURLEncoded(bodyPart)
            let payload = PairedCredentialsPayload(
                mode: params["mode"] ?? "xtream",
                displayName: params["name"] ?? "",
                serverURL: params["server"] ?? "",
                username: params["username"] ?? "",
                password: params["password"] ?? "",
                m3uURL: params["m3u"] ?? "",
                prehrajEmail: params["pt_email"] ?? "",
                prehrajPassword: params["pt_password"] ?? ""
            )

            if let handler = onCredentialsReceived {
                let result = await handler(payload)
                switch result {
                case .success(let msg):
                    sendHTTPResponse(status: "200 OK", contentType: "application/json; charset=utf-8", body: "{\"ok\":true,\"message\":\"\(Self.jsonEscape(msg))\"}", on: connection)
                case .failure(let err):
                    sendHTTPResponse(status: "400 Bad Request", contentType: "application/json; charset=utf-8", body: "{\"ok\":false,\"message\":\"\(Self.jsonEscape(err.localizedDescription))\"}", on: connection)
                }
            } else {
                sendHTTPResponse(status: "500 Internal Server Error", contentType: "application/json", body: "{\"ok\":false}", on: connection)
            }
            return
        }

        sendHTTPResponse(status: "200 OK", contentType: "text/html; charset=utf-8", body: Self.pairingHTMLPage, on: connection)
    }

    private func sendHTTPResponse(status: String, contentType: String, body: String, on connection: NWConnection) {
        let utf8 = Data(body.utf8)
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(contentType)\r\nContent-Length: \(utf8.count)\r\nAccess-Control-Allow-Origin: *\r\nConnection: close\r\n\r\n"
        var fullData = Data(header.utf8)
        fullData.append(utf8)
        connection.send(content: fullData, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }

    public static func makeQRCodeImage(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let outputImage = filter.outputImage else { return nil }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    public static func localWiFiIPv4() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let interface = current.pointee
            let addrFamily = interface.ifa_addr.pointee.sa_family
            if addrFamily == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                if name == "en0" || name == "en1" {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(
                        interface.ifa_addr,
                        socklen_t(interface.ifa_addr.pointee.sa_len),
                        &hostname,
                        socklen_t(hostname.count),
                        nil,
                        socklen_t(0),
                        NI_NUMERICHOST
                    )
                    let ip = String(cString: hostname)
                    if !ip.hasPrefix("169.254.") {
                        address = ip
                        if name == "en0" { break }
                    }
                }
            }
            ptr = interface.ifa_next
        }
        return address
    }

    private static func parseFormURLEncoded(_ raw: String) -> [String: String] {
        var result: [String: String] = [:]
        for pair in raw.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
            if parts.count == 2 {
                let key = parts[0].replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? parts[0]
                let val = parts[1].replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? parts[1]
                result[key] = val.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return result
    }

    private static func jsonEscape(_ str: String) -> String {
        str.replacingOccurrences(of: "\\", with: "\\\\")
           .replacingOccurrences(of: "\"", with: "\\\"")
           .replacingOccurrences(of: "\n", with: " ")
    }

    private static let pairingHTMLPage = """
    <!DOCTYPE html>
    <html lang="sk">
    <head>
      <meta charset="UTF-8" />
      <meta name="viewport" content="width=device-width, initial-scale=1.0" />
      <title>myiptv. — Apple TV Prihlásenie</title>
      <style>
        * { box-sizing: border-box; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; }
        body {
          margin: 0; min-height: 100vh; display: grid; place-items: center; padding: 18px;
          background: radial-gradient(circle at 20% 15%, #1e1646 0%, #07080f 65%); color: #fff;
        }
        .glass {
          width: min(470px, 100%); padding: 26px; border-radius: 26px;
          background: rgba(255,255,255,0.06); backdrop-filter: blur(24px);
          border: 1px solid rgba(255,255,255,0.16); box-shadow: 0 24px 60px rgba(0,0,0,0.65);
        }
        h1 { margin: 0 0 6px; font-size: 23px; }
        p { margin: 0 0 18px; color: rgba(255,255,255,0.66); font-size: 13.5px; line-height: 1.45; }
        .tabs { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-bottom: 16px; }
        .tab {
          padding: 11px; border-radius: 99px; border: 1px solid rgba(255,255,255,0.16);
          background: rgba(255,255,255,0.06); color: #fff; font-weight: 700; cursor: pointer; font-size: 13.5px;
        }
        .tab.active { background: #7c5cff; border-color: #a78bfa; }
        label { display: block; font-size: 12.5px; color: rgba(255,255,255,0.75); margin: 11px 0 5px; font-weight: 600; }
        input {
          width: 100%; padding: 13px 14px; border-radius: 14px; border: 1px solid rgba(255,255,255,0.16);
          background: rgba(0,0,0,0.38); color: #fff; font-size: 15px; outline: none;
        }
        input:focus { border-color: #8b5cf6; }
        button.submit {
          width: 100%; margin-top: 18px; padding: 15px; border: none; border-radius: 99px;
          background: linear-gradient(135deg, #8b5cf6, #6d28d9); color: #fff; font-size: 16px; font-weight: 700;
          cursor: pointer; box-shadow: 0 8px 28px rgba(124,92,255,0.45);
        }
        #msg { margin-top: 14px; font-size: 14px; text-align: center; min-height: 20px; }
      </style>
    </head>
    <body>
      <div class="glass">
        <h1>myiptv. Apple TV</h1>
        <p>Prihlásenie bez písania na ovládači — vyber službu a odošli údaje priamo do TV.</p>
        <div class="tabs">
          <button type="button" class="tab active" id="tXtream" onclick="setMode('xtream')">Live TV (Xtream)</button>
          <button type="button" class="tab" id="tPT" onclick="setMode('prehrajto')">Prehraj.to Premium</button>
        </div>
        <form id="f">
          <input type="hidden" name="mode" id="mode" value="xtream" />
          <div id="secXtream">
            <label>Rýchle vloženie celej M3U linky (voliteľné)</label>
            <input name="m3u" id="m3u" placeholder="http://server:8080/get.php?username=...&password=..." />
            <label>Server URL (HTTP aj HTTPS)</label>
            <input name="server" id="server" placeholder="http://server.tv:8080" />
            <label>Username</label>
            <input name="username" id="username" placeholder="Používateľské meno" autocapitalize="none" />
            <label>Password</label>
            <input name="password" id="password" type="password" placeholder="Heslo" />
            <label>Názov playlistu (voliteľné)</label>
            <input name="name" placeholder="Napr. Moja Live TV" />
          </div>
          <div id="secPT" style="display:none;">
            <label>Prehraj.to E-mail</label>
            <input name="pt_email" placeholder="vas@email.sk" autocapitalize="none" />
            <label>Prehraj.to Heslo</label>
            <input name="pt_password" type="password" placeholder="Heslo k Prehraj.to" />
          </div>
          <button type="submit" class="submit" id="btn">Odoslať do Apple TV</button>
          <div id="msg"></div>
        </form>
      </div>
      <script>
        function setMode(m) {
          document.getElementById('mode').value = m;
          document.getElementById('secXtream').style.display = m === 'xtream' ? 'block' : 'none';
          document.getElementById('secPT').style.display = m === 'prehrajto' ? 'block' : 'none';
          document.getElementById('tXtream').classList.toggle('active', m === 'xtream');
          document.getElementById('tPT').classList.toggle('active', m === 'prehrajto');
        }
        document.getElementById('m3u').addEventListener('input', (e) => {
          try {
            const u = new URL(e.target.value.trim());
            if (u.searchParams.get('username')) document.getElementById('username').value = u.searchParams.get('username');
            if (u.searchParams.get('password')) document.getElementById('password').value = u.searchParams.get('password');
            document.getElementById('server').value = u.origin;
          } catch (_) {}
        });
        document.getElementById('f').addEventListener('submit', async (e) => {
          e.preventDefault();
          const btn = document.getElementById('btn');
          const msg = document.getElementById('msg');
          btn.disabled = true;
          msg.style.color = '#c4b5fd';
          msg.textContent = 'Odosielam a overujem v Apple TV…';
          try {
            const body = new URLSearchParams(new FormData(e.target)).toString();
            const res = await fetch('/login', { method: 'POST', headers: {'Content-Type':'application/x-www-form-urlencoded'}, body });
            const data = await res.json();
            msg.style.color = data.ok ? '#4ade80' : '#f87171';
            msg.textContent = data.message || (data.ok ? 'Úspešne prihlásené!' : 'Chyba prihlásenia.');
          } catch (err) {
            msg.style.color = '#f87171';
            msg.textContent = 'Chyba spojenia: ' + err.message;
          } finally {
            btn.disabled = false;
          }
        });
      </script>
    </body>
    </html>
    """
}
