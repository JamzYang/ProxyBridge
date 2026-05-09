import Foundation

struct ProxyRule {
    let processNames: String

    func matchesProcess(bundleId: String, processName: String?) -> Bool {
        if Self.matchProcessList(processNames, processPath: bundleId) {
            return true
        }
        
        if let procName = processName {
            if Self.matchProcessList(processNames, processPath: procName) {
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
        if pattern.isEmpty || pattern == "*" {
            return true
        }
        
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

// Tests
func runTests() {
    print("Testing Issue #1: *antigravity* wildcard matching")
    let rule1 = ProxyRule(processNames: "*antigravity*")
    let result1 = rule1.matchesProcess(bundleId: "com.google.antigravity", processName: "Antigravity")
    print("Test *antigravity* matches com.google.antigravity: \(result1)")

    print("\nTesting Issue #2: language_server_macos_arm matching with Antigravity rules")
    let rule2 = ProxyRule(processNames: "com.google.antigravity,Antigravity")
    // Let's say bundleId is somehow empty or the binary path for the child process
    let result2 = rule2.matchesProcess(bundleId: "/Applications/Antigravity.app/Contents/Resources/language_server_macos_arm", processName: "language_server_macos_arm")
    print("Test com.google.antigravity,Antigravity matches language_server_macos_arm: \(result2)")
    
    print("\nTesting Issue #3: Trying to match language_server by full path using wildcards")
    let rule3 = ProxyRule(processNames: "*/Antigravity.app/*")
    let result3 = rule3.matchesProcess(bundleId: "/Applications/Antigravity.app/Contents/Resources/language_server_macos_arm", processName: "language_server_macos_arm")
    print("Test */Antigravity.app/* matches language_server full path: \(result3)")
    print("\nTesting Issue #4: bundle matching with com.google.antigravity")
    let rule4 = ProxyRule(processNames: "com.google.antigravity")
    let result4 = rule4.matchesProcess(bundleId: "com.google.antigravity", processName: "Antigravity")
    print("Test com.google.antigravity matches bundle com.google.antigravity: \(result4)")
    
    print("\nTesting Issue #5: Multiple bundle/process names separated by semicolon")
    let rule5 = ProxyRule(processNames: "com.google.antigravity;Antigravity")
    let result5_1 = rule5.matchesProcess(bundleId: "com.google.antigravity", processName: "SomethingElse")
    let result5_2 = rule5.matchesProcess(bundleId: "com.other.app", processName: "Antigravity")
    print("Test split by semicolon - matches first: \(result5_1)")
    print("Test split by semicolon - matches second: \(result5_2)")
}

runTests()
