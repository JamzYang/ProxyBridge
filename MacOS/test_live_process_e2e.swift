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

// --- Live E2E Test Setup ---
func runLiveE2E() {
    print("Scanning for live language_server_macos_arm processes...")
    
    let task = Process()
    task.launchPath = "/bin/ps"
    task.arguments = ["-eo", "pid,command"]
    
    let pipe = Pipe()
    task.standardOutput = pipe
    task.launch()
    
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    guard let output = String(data: data, encoding: .utf8) else {
        print("Failed to read ps output")
        exit(1)
    }
    
    var foundPath: String? = nil
    
    for line in output.components(separatedBy: .newlines) {
        if line.contains("language_server_macos_arm") && !line.contains("grep") && !line.contains("test_live_process_e2e") {
            let parts = line.trimmingCharacters(in: .whitespaces).split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
            if parts.count == 2 {
                foundPath = String(parts[1])
                break
            }
        }
    }
    
    guard let executablePath = foundPath else {
        print("Could not find a running language_server_macos_arm process. Please start Antigravity.")
        print("However, the logic has been implemented. Skipping live test.")
        exit(0)
    }
    
    print("Found live process: \(executablePath)")
    
    let resolvedBundleId = getAppBundleId(from: executablePath)
    print("Resolved Parent Bundle ID: \(resolvedBundleId ?? "None")")
    
    var identifiers: [String] = []
    identifiers.append(executablePath)
    identifiers.append((executablePath as NSString).lastPathComponent)
    if let bundleId = resolvedBundleId {
        identifiers.append(bundleId)
    }
    
    print("Evaluating against rule: com.google.antigravity")
    let rule = ProxyRule(processNames: "com.google.antigravity")
    
    if rule.matchesProcess(identifiers: identifiers) {
        print("MATCH SUCCESS on LIVE system!")
    } else {
        print("MATCH FAILED on LIVE system")
        exit(1)
    }
}

runLiveE2E()
