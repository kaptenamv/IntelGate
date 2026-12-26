import SwiftUI
import AppKit

func sysctl(_ key: String) -> String {
    var size = 0
    sysctlbyname(key, nil, &size, nil, 0)
    var buf = [CChar](repeating: 0, count: size)
    sysctlbyname(key, &buf, &size, nil, 0)
    return String(cString: buf)
}

struct MacInfo: Identifiable {
    let id: String; let name: String; let nativeMax: String; let recommended: String
}

let simulated: [MacInfo] = [
    .init(id:"MacBookPro9,2", name:"MacBook Pro 13\" 2012", nativeMax:"10.15 Catalina", recommended:"15 Sequoia"),
    .init(id:"MacBookPro11,4", name:"MacBook Pro 15\" 2015", nativeMax:"12 Monterey", recommended:"15 Sequoia"),
    .init(id:"MacBookPro14,3", name:"MacBook Pro 15\" 2017", nativeMax:"13 Ventura", recommended:"15 Sequoia"),
    .init(id:"MacBookPro15,1", name:"MacBook Pro 15\" 2018", nativeMax:"15 Sequoia", recommended:"15 Sequoia"),
    .init(id:"MacBookPro16,1", name:"MacBook Pro 16\" 2019", nativeMax:"26 Tahoe", recommended:"26 Tahoe"),
    .init(id:"MacBookPro16,2", name:"MacBook Pro 13\" 2020 (4 ports)", nativeMax:"26 Tahoe", recommended:"26 Tahoe"),
    .init(id:"MacBookAir7,2", name:"MacBook Air 2015", nativeMax:"12 Monterey", recommended:"15 Sequoia"),
    .init(id:"MacBookAir8,1", name:"MacBook Air 2018", nativeMax:"14 Sonoma", recommended:"15 Sequoia"),
    .init(id:"MacBookAir9,1", name:"MacBook Air 2020 Intel", nativeMax:"15 Sequoia", recommended:"15 Sequoia"),
    .init(id:"iMac17,1", name:"iMac 27\" 2015", nativeMax:"12 Monterey", recommended:"15 Sequoia"),
    .init(id:"iMac18,3", name:"iMac 27\" 2017", nativeMax:"13 Ventura", recommended:"15 Sequoia"),
    .init(id:"iMac19,1", name:"iMac 27\" 2019", nativeMax:"15 Sequoia", recommended:"15 Sequoia"),
    .init(id:"iMac20,1", name:"iMac 27\" 2020", nativeMax:"26 Tahoe", recommended:"26 Tahoe"),
    .init(id:"Macmini7,1", name:"Mac mini 2014", nativeMax:"12 Monterey", recommended:"15 Sequoia"),
    .init(id:"Macmini8,1", name:"Mac mini 2018", nativeMax:"15 Sequoia", recommended:"15 Sequoia"),
    .init(id:"MacPro6,1", name:"Mac Pro 2013", nativeMax:"12 Monterey", recommended:"15 Sequoia"),
    .init(id:"MacPro7,1", name:"Mac Pro 2019", nativeMax:"26 Tahoe", recommended:"26 Tahoe"),
]

struct ContentView: View {
    @State var choice = "This Mac"
    @State var picked = "15 Sequoia"
    @State var downloading = false
    @State var status = ""
    @State var proc: Process? = nil
    @State var usb = ""
    @State var confirmErase = ""
    var volumes: [String] {
        (FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil) ?? [])
            .map { $0.lastPathComponent }
            .filter { !["Macintosh HD", "Macintosh HD - Data"].contains($0) }
    }
    func createUSB() {
        let cmd = "'\(installerPath)/Contents/Resources/createinstallmedia' --volume '/Volumes/\(usb)' --nointeraction"
        let script = "do shell script \"\(cmd)\" with administrator privileges"
        status = "Creating bootable USB... do not unplug it."
        DispatchQueue.global().async {
            var err: NSDictionary?
            NSAppleScript(source: script)?.executeAndReturnError(&err)
            DispatchQueue.main.async { status = err == nil ? "Bootable USB ready." : "USB creation stopped." }
        }
    }
    var isRealIntel: Bool { choice == "This Mac" && sysctl("machdep.cpu.brand_string").contains("Intel") }
    var canDownload: Bool { isRealIntel && !downloading && command.hasPrefix("softwareupdate") && canUseAppStore }
    func startDownload() {
        let v = ["14 Sonoma":"14.8.10","15 Sequoia":"15.8.5","26 Tahoe":"26.7.5"][picked] ?? ""
        let pr = Process()
        pr.executableURL = URL(fileURLWithPath: "/usr/sbin/softwareupdate")
        pr.arguments = ["--fetch-full-installer", "--full-installer-version", v]
        let pipe = Pipe(); pr.standardOutput = pipe; pr.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { h in
            let t = String(data: h.availableData, encoding: .utf8) ?? ""
            if !t.isEmpty { DispatchQueue.main.async { status = t.trimmingCharacters(in: .whitespacesAndNewlines) } }
        }
        pr.terminationHandler = { _ in DispatchQueue.main.async { downloading = false; if status.isEmpty { status = "Done. Check Applications." } } }
        proc = pr; downloading = true; status = "Downloading \(picked)..."
        try? pr.run()
    }
    func cancelDownload() { proc?.terminate(); downloading = false; status = "Cancelled." }
    let versions = ["11 Big Sur","12 Monterey","13 Ventura","14 Sonoma","15 Sequoia","26 Tahoe"]
    var currentOS: String { let v = ProcessInfo.processInfo.operatingSystemVersion; return "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)" }
    var mac: MacInfo? { simulated.first { $0.id == choice } }

    var verdict: (String, Color) {
        guard let m = mac else {
            return sysctl("machdep.cpu.brand_string").contains("Intel")
                ? ("Intel Mac detected", .green)
                : ("This is not an Intel Mac", .red)
        }
        if picked == "26 Tahoe" && m.nativeMax != "26 Tahoe" {
            return ("Tahoe is experimental on this Mac.", .yellow)
        }
        if ["11 Big Sur","12 Monterey","13 Ventura"].contains(picked) { return ("Needs a direct Apple link, not softwareupdate.", .yellow) }
        if picked == m.recommended { return ("Recommended for this Mac", .green) }
        return ("\(picked) selected", .green)
    }

    var command: String {
        let v = ["14 Sonoma":"14.8.10","15 Sequoia":"15.8.5",
                 "26 Tahoe":"26.7.5"][picked]
        if let v { return "softwareupdate --fetch-full-installer --full-installer-version \(v)" }
        return "Direct link needed for this version."
    }

    var appleLink: String? {
        ["11 Big Sur":"https://apps.apple.com/us/app/macos-big-sur/id1526878132?mt=12",
         "12 Monterey":"https://apps.apple.com/us/app/macos-monterey/id1576738294?mt=12",
         "13 Ventura":"https://apps.apple.com/us/app/macos-ventura/id1638787999?mt=12",
         "14 Sonoma":"https://apps.apple.com/us/app/macos-sonoma/id6450717509?mt=12",
         "15 Sequoia":"https://apps.apple.com/us/app/macos-sequoia/id6596773750?mt=12"][picked]
    }
    var canUseAppStore: Bool {
        guard let m = mac ?? simulated.first(where: { $0.id == sysctl("hw.model") }) else { return isRealIntel }
        let order = ["10.15 Catalina"] + versions
        return (order.firstIndex(of: picked) ?? 99) <= (order.firstIndex(of: m.nativeMax) ?? -1)
    }
    var installerPath: String {
        let name = picked.split(separator: " ", maxSplits: 1).last.map(String.init) ?? ""
        return "/Applications/Install macOS \(name).app"
    }
    var installerExists: Bool { FileManager.default.fileExists(atPath: installerPath) }
    var downloadSize: String {
        ["11 Big Sur":"12","12 Monterey":"12","13 Ventura":"12","14 Sonoma":"14","15 Sequoia":"15","26 Tahoe":"17"][picked] ?? "?"
    }
    var notes: [String] {
        switch picked {
        case "26 Tahoe": return ["May be slower", "Back up first", "40 GB free"]
        case "15 Sequoia": return ["Stable", "Back up first", "Stay plugged in", "35 GB free"]
        case "11 Big Sur", "12 Monterey", "13 Ventura": return ["Older system", "Direct link", "Back up first"]
        default: return ["Back up first", "Stay plugged in"]
        }
    }

    var downloadTitle: String {
        if downloading { return "Downloading..." }
        if mac != nil { return "Preview only: download on a real Intel Mac" }
        if !isRealIntel { return "Download locked: not an Intel Mac" }
        if appleLink != nil && canUseAppStore { return "Use the App Store button below" }
        if !canUseAppStore { return "Download locked: not officially supported" }
        return "Download & Install"
    }
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red:0.04,green:0.05,blue:0.09),
                                    Color(red:0.10,green:0.08,blue:0.20)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("IntelGate").font(.system(size: 38, weight: .bold)).foregroundColor(.white)
                    Spacer()
                    Button("My other apps") { if let u = URL(string: "https://my-app-phi-liard.vercel.app") { NSWorkspace.shared.open(u) } }
                }
                Text("Choose a macOS for your Intel Mac. Honest answers, before you download.")
                    .foregroundColor(.white.opacity(0.7))
                Picker("Mac", selection: $choice) {
                    Text("This Mac").tag("This Mac")
                    ForEach(simulated) { Text($0.name).tag($0.id) }
                }.pickerStyle(.menu)
                if let m = mac {
                    HStack(spacing: 12) {
                        card("Apple maximum", m.nativeMax)
                        card("Recommended", m.recommended)
                    }
                    Picker("Version", selection: $picked) {
                        ForEach(versions, id: \.self) { Text($0) }
                    }.pickerStyle(.menu)
                } else {
                    card("This Mac", "\(sysctl("hw.model")) · \(sysctl("machdep.cpu.brand_string"))")
                    HStack(spacing: 12) { card("Current macOS", currentOS); card("Check", isRealIntel ? "Intel Mac found" : "Not an Intel Mac") }
                    if isRealIntel {
                        Picker("Version", selection: $picked) {
                            ForEach(versions, id: \.self) { Text($0) }
                        }.pickerStyle(.menu)
                    }
                }
                Text(verdict.0).font(.headline).foregroundColor(verdict.1)
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.08)).cornerRadius(12)
                if mac != nil || isRealIntel { Text(command.hasPrefix("softwareupdate") ? "Download size: about \(downloadSize) GB" : command).font(.system(.caption, design: .monospaced)).foregroundColor(.white.opacity(0.85)).textSelection(.enabled) }
                Button(downloadTitle) { startDownload() }
                    .disabled(!canDownload).frame(maxWidth: .infinity)
                if downloading { Button("Cancel") { cancelDownload() }.frame(maxWidth: .infinity) }
                if isRealIntel && installerExists && !downloading {
                    Picker("USB", selection: $usb) {
                        Text("Choose USB").tag("")
                        ForEach(volumes, id: \.self) { Text($0).tag($0) }
                    }.pickerStyle(.menu)
                    TextField("Type ERASE to confirm", text: $confirmErase)
                    Button("Create Bootable USB (erases USB)") { createUSB() }
                        .disabled(usb.isEmpty || confirmErase != "ERASE")
                        .frame(maxWidth: .infinity)
                }
                if let link = appleLink, (mac != nil || isRealIntel), canUseAppStore {
                    Button("Open in App Store") { if let u = URL(string: link) { NSWorkspace.shared.open(u) } }
                        .frame(maxWidth: .infinity)
                }
                if appleLink != nil, mac != nil, !canUseAppStore {
                    Text("App Store will refuse this version on this Mac. It is not officially supported.")
                        .font(.caption).foregroundColor(.yellow).multilineTextAlignment(.center).frame(maxWidth: .infinity, alignment: .center)
                }
                if (mac != nil || isRealIntel) && !canUseAppStore {
                    Button("Get OpenCore Legacy Patcher") {
                        if let u = URL(string: "https://github.com/dortania/OpenCore-Legacy-Patcher/releases/latest/download/OpenCore-Patcher.pkg") { NSWorkspace.shared.open(u) }
                    }.frame(maxWidth: .infinity)
                    Text("1 Download the installer inside it  |  2 Build the USB  |  3 Install, then patch")
                        .font(.caption).foregroundColor(.white.opacity(0.8)).multilineTextAlignment(.center).frame(maxWidth: .infinity, alignment: .center)
                }
                if isRealIntel && installerExists && !downloading {
                    Button("Open Installer") { NSWorkspace.shared.open(URL(fileURLWithPath: installerPath)) }
                        .frame(maxWidth: .infinity)
                }
                if !status.isEmpty { Text(status).font(.caption).foregroundColor(.white.opacity(0.8)).frame(maxWidth: .infinity, alignment: .center) }
                Text(mac != nil ? "Compatibility preview for this model. Select This Mac on a real Intel Mac to download." : (isRealIntel ? "Real Intel Mac: the button will really download." : "Download locked: this is not an Intel Mac.")).frame(maxWidth: .infinity, alignment: .center)
                    .font(.caption).foregroundColor(.white.opacity(0.5))
                if mac != nil { Text(notes.joined(separator: "  |  ")).font(.callout).foregroundColor(.white.opacity(0.8)).multilineTextAlignment(.center).padding(12).frame(maxWidth: .infinity, alignment: .center).background(Color.white.opacity(0.06)).cornerRadius(12) }
            }
            .padding(28).frame(width: 540, height: 640)
        }
    }

    func card(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundColor(.white.opacity(0.6))
            Text(value).font(.headline).foregroundColor(.white)
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08)).cornerRadius(12)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
@main struct IntelGateApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene { WindowGroup { ContentView() } }
}
