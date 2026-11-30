// anticlamshell — makes your MacBook go to sleep when you close the lid while an external
// display is attached (macOS would otherwise keep running in clamshell mode).
//
// It asks the power-management system to notify it of lid changes, so there is no polling,
// and it acts only on the open -> closed transition: a Mac woken with the lid still shut
// (external keyboard or mouse) is left alone until the lid is opened and closed again.

import Foundation
import IOKit
import IOKit.pwr_mgt

let version = "0.1.0"

let clamshellStateChange: UInt32 = 0xE003_4100   // kIOPMMessageClamshellStateChange
let clamshellClosedBit: UInt = 1 << 0            // kClamshellStateBit

let usage = """
    anticlamshell \(version)
    Makes your MacBook go to sleep when you close the lid while an external display is attached.

    usage:
      anticlamshell             watch the lid until killed (normally started at login by launchd)
      anticlamshell --check     verify it can register for lid events and reach power management,
                                then exit; never puts the Mac to sleep
      anticlamshell --version
      anticlamshell --help
    """

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments.contains("--help") || arguments.contains("-h") {
    print(usage)
    exit(0)
}
if arguments.contains("--version") {
    print(version)
    exit(0)
}
if let unknown = arguments.first(where: { $0 != "--check" }) {
    FileHandle.standardError.write("anticlamshell: unknown argument '\(unknown)'\n\n\(usage)\n".data(using: .utf8)!)
    exit(64)
}

setvbuf(stdout, nil, _IOLBF, 0)

let stamp: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    return formatter
}()
func log(_ message: String) { print("\(stamp.string(from: Date())) \(message)") }

let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
guard root != 0 else {
    log("error: IOPMrootDomain not found")
    exit(1)
}

func lidIsClosed() -> Bool {
    (IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?
        .takeRetainedValue() as? Bool) ?? false
}

func sleepNow() {
    let connection = IOPMFindPowerManagement(mach_port_t(MACH_PORT_NULL))
    var result: IOReturn = kIOReturnError
    if connection != 0 {
        result = IOPMSleepSystem(connection)
        IOServiceClose(connection)
    }
    if result == kIOReturnSuccess { return }
    // Same request through the command-line tool, in case the direct call is refused.
    log("direct sleep request failed (0x\(String(UInt32(bitPattern: result), radix: 16))); trying pmset")
    let pmset = Process()
    pmset.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
    pmset.arguments = ["sleepnow"]
    try? pmset.run()
}

var wasClosed = lidIsClosed()

let port = IONotificationPortCreate(kIOMainPortDefault)
IONotificationPortSetDispatchQueue(port, DispatchQueue.main)
var notifier: io_object_t = 0
let registered = IOServiceAddInterestNotification(port, root, kIOGeneralInterest, { _, _, type, argument in
    guard type == clamshellStateChange else { return }
    let closed = UInt(bitPattern: argument) & clamshellClosedBit != 0
    defer { wasClosed = closed }
    guard closed != wasClosed else { return }
    if closed {
        log("lid closed -> sleeping")
        sleepNow()
    } else {
        log("lid opened")
    }
}, nil, &notifier)
guard registered == KERN_SUCCESS else {
    log("error: could not register for lid events (\(registered))")
    exit(1)
}

if arguments.contains("--check") {
    let connection = IOPMFindPowerManagement(mach_port_t(MACH_PORT_NULL))
    print("lid events: registered")
    print("power management: \(connection != 0 ? "reachable" : "NOT reachable")")
    print("lid closed now: \(wasClosed)")
    if connection != 0 { IOServiceClose(connection) }
    exit(connection != 0 ? 0 : 1)
}

log("anticlamshell \(version) watching the lid (closed now: \(wasClosed))")
dispatchMain()
