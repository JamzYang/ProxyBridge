import Foundation

func getAppBundleId(from executablePath: String) -> String? {
    // Find the last occurrence of ".app/" in the path to handle nested apps correctly,
    // but usually the main app bundle is the first one we care about. 
    // Actually, taking the first ".app/" is better if we want to associate it with the main app.
    // e.g., /Applications/App.app/Contents/Frameworks/Helper.app/Contents/MacOS/Helper
    // We probably want it to match the main app's bundle ID.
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

// create dummy bundle
let fm = FileManager.default
let dummyApp = "/tmp/Dummy.app/Contents"
try? fm.createDirectory(atPath: dummyApp, withIntermediateDirectories: true)
let plistContent = """
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>com.test.dummy</string>
</dict>
</plist>
"""
try? plistContent.write(toFile: dummyApp + "/Info.plist", atomically: true, encoding: .utf8)

let path = "/tmp/Dummy.app/Contents/Resources/bin/server"
print("Extracted Bundle ID:", getAppBundleId(from: path) ?? "nil")
