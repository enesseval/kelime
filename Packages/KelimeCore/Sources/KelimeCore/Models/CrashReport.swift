import Foundation

/// Reads what the crash signal needs out of a MetricKit call stack tree (its JSON), without any
/// personal data: the first frame inside our own binary.
public enum CrashReport {
    /// "KilitKelime+0x1a2b" for the first frame of the crashed thread that lies in `appBinary`,
    /// or "unknown". The tree's frames are nested (`subFrames`); the crashed thread is marked
    /// `threadAttributed`, else the first stack is used.
    public static func firstAppFrame(treeJSON: Data, appBinary: String) -> String {
        guard let root = try? JSONSerialization.jsonObject(with: treeJSON) as? [String: Any],
              let stacks = root["callStacks"] as? [[String: Any]], !stacks.isEmpty else { return "unknown" }
        let stack = stacks.first { ($0["threadAttributed"] as? Bool) == true } ?? stacks[0]
        var frames = stack["callStackRootFrames"] as? [[String: Any]] ?? []
        while let frame = frames.first {
            if frame["binaryName"] as? String == appBinary {
                let offset = (frame["offsetIntoBinaryTextSegment"] as? NSNumber)?.intValue ?? 0
                return appBinary + "+0x" + String(offset, radix: 16)
            }
            frames = frame["subFrames"] as? [[String: Any]] ?? []
        }
        return "unknown"
    }

    /// "EXC_BAD_ACCESS (SIGSEGV)"; MetricKit gives the Mach exception number and the signal.
    public static func exceptionName(type: Int?, signal: Int?) -> String {
        let mach: String
        switch type {
        case 1: mach = "EXC_BAD_ACCESS"
        case 2: mach = "EXC_BAD_INSTRUCTION"
        case 3: mach = "EXC_ARITHMETIC"
        case 5: mach = "EXC_SOFTWARE"
        case 6: mach = "EXC_BREAKPOINT"
        case 10: mach = "EXC_CRASH"
        case 11: mach = "EXC_RESOURCE"
        case 12: mach = "EXC_GUARD"
        case let t?: mach = "EXC_\(t)"
        case nil: mach = "EXC_UNKNOWN"
        }
        let sig: String?
        switch signal {
        case 4: sig = "SIGILL"
        case 5: sig = "SIGTRAP"
        case 6: sig = "SIGABRT"
        case 8: sig = "SIGFPE"
        case 10: sig = "SIGBUS"
        case 11: sig = "SIGSEGV"
        case let s?: sig = "SIG\(s)"
        case nil: sig = nil
        }
        return sig.map { "\(mach) (\($0))" } ?? mach
    }
}
