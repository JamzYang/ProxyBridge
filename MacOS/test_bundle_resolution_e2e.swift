import Foundation

// --- Extracted Logic ---
struct ProxyRule {
    let processNames: String

    func matchesProcess(identifiers: [String]) -> Bool {
        for id in identifiers {
            if Self.matchProcessList(processNames, processPath: id) {
                return true
            }
        }
        return false
    }
    
    private static func matchProcessList(_ processList: String, processPath: String) -> Bool {
        if processList.isEmpty || processList == "*" {
            return true
        }
        
        let filename = (processPath as NSString).lastPathComponent
        let patterns = processList.components(separatedBy: CharacterSet(charactersIn: ",;"))
        
        for pattern in patterns {
            let trimmed = pattern.trimmingCharacters(in: .whitespacesAndNewlines)
            if matchProcessPattern(trimmed, processPath: processPath, filename: filename) {
                return true
            }
        }
        return false
    }
    
    private static func matchProcessPattern(_ pattern: String, processPath: String, filename: String) -> Bool {
        if pattern.isEmpty || pattern == "*" { return true }
        
        let isFullPathPattern = pattern.contains("/") || pattern.contains("\\")
        let matchTarget = isFullPathPattern ? processPath : filename
        let lowerTarget = matchTarget.lowercased()
        let lowerPattern = pattern.lowercased()
        
        if lowerPattern.hasPrefix("*") && lowerPattern.hasSuffix("*") && lowerPattern.count >= 2 {
            let inner = String(lowerPattern.dropFirst().dropLast())
            return lowerTarget.contains(inner)
        }
        if lowerPattern.hasSuffix("*") {
            let prefix = String(lowerPattern.dropLast())
            return lowerTarget.hasPrefix(prefix)
        }
        if lowerPattern.hasPrefix("*") {
            let suffix = String(lowerPattern.dropFirst())
            return lowerTarget.hasSuffix(suffix)
        }
        if let starIndex = lowerPattern.firstIndex(of: "*") {
            let prefix = String(lowerPattern[..<starIndex])
            let suffix = String(lowerPattern[lowerPattern.index(after: starIndex)...])
            return lowerTarget.hasPrefix(prefix) && lowerTarget.hasSuffix(suffix)
        }
        return lowerTarget == lowerPattern
    }
}

func getAppBundleId(from executablePath: String) -> String? {
    guard let range = executablePath.range(of: ".app/") else { return nil }
    let appPath = String(executablePath[..<range.upperBound])
    let bundlePath = String(appPath.dropLast())
    let infoPlistPath = bundlePath + "/Contents/Info.plist"
    if let dict = NSDictionary(contentsOfFile: infoPlistPath) as? [String: Any],
       let bundleId = dict["CFBundleIdentifier"] as? String {
        return bundleId
    }
    return nil
}

// --- E2E Test Setup ---
func runAutomatedE2E() {
    print("Setting up simulated application bundle...")
    let fm = FileManager.default
    let appRoot = "/tmp/AntigravityMock.app"
    let contentsPath = appRoot + "/Contents"
    let binPath = contentsPath + "/Resources/bin"
    let infoPlistPath = contentsPath + "/Info.plist"
    
    try? fm.createDirectory(atPath: binPath, withIntermediateDirectories: true)
    
    let plistContent = """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
        <key>CFBundleIdentifier</key>
        <string>com.google.antigravity</string>
    </dict>
    </plist>
    """
    try? plistContent.write(toFile: infoPlistPath, atomically: true, encoding: .utf8)
    
    let simulatedChildProcessPath = binPath + "/language_server_macos_arm"
    let simulatedChildProcessName = "language_server_macos_arm"
    
    // Simulate AppProxyProvider logic
    let resolvedBundleId = getAppBundleId(from: simulatedChildProcessPath)
    
    var identifiers: [String] = []
    identifiers.append(simulatedChildProcessPath) // signing identifier fallback
    identifiers.append(simulatedChildProcessName) // process name
    identifiers.append(simulatedChildProcessPath) // full path
    if let bundleId = resolvedBundleId {
        identifiers.append(bundleId)              // parent bundle ID
    }
    
    print("Resolved Identifiers for child process:")
    print(identifiers)
    
    let rule = ProxyRule(processNames: "com.google.antigravity")
    let isMatched = rule.matchesProcess(identifiers: identifiers)
    
    if isMatched {
        print("MATCH SUCCESS")
    } else {
        print("MATCH FAILED")
        exit(1)
    }
}

runAutomatedE2E()
