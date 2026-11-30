import AppKit
import Darwin
import Foundation

/// Ensures only one instance of the scroll inverter runs at a time, preventing
/// duplicate CGEvent taps from inverting scroll deltas twice.
final class SingleInstanceGuard {
    private static let fallbackBundleIdentifier = "dev.skasu.MacScrollInverter"
    private var lockFileDescriptor: Int32

    private init(lockFileDescriptor: Int32) {
        self.lockFileDescriptor = lockFileDescriptor
    }

    deinit {
        release()
    }

    static func acquire(
        bundleIdentifier: String? = Bundle.main.bundleIdentifier,
        lockFileURL: URL? = nil
    ) -> SingleInstanceGuard? {
        let resolvedBundleIdentifier = (bundleIdentifier?.isEmpty == false)
            ? bundleIdentifier!
            : fallbackBundleIdentifier

        let currentPID = ProcessInfo.processInfo.processIdentifier
        let runningPeers = NSRunningApplication.runningApplications(
            withBundleIdentifier: resolvedBundleIdentifier
        ).filter { app in
            app.processIdentifier != currentPID && !app.isTerminated
        }
        if !runningPeers.isEmpty {
            return nil
        }

        let resolvedLockURL: URL
        if let lockFileURL {
            resolvedLockURL = lockFileURL
        } else {
            let cachesDirectory = FileManager.default.urls(
                for: .cachesDirectory,
                in: .userDomainMask
            ).first ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
                "Library/Caches",
                isDirectory: true
            )
            resolvedLockURL = cachesDirectory
                .appendingPathComponent(resolvedBundleIdentifier, isDirectory: true)
                .appendingPathComponent("instance.lock", isDirectory: false)
        }

        let lockDirectory = resolvedLockURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(
            at: lockDirectory,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )

        let fd = resolvedLockURL.path.withCString { pathPointer in
            Darwin.open(pathPointer, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, S_IRUSR | S_IWUSR)
        }

        if fd < 0 {
            if errno == ELOOP {
                return nil
            }
            return SingleInstanceGuard(lockFileDescriptor: -1)
        }

        if Darwin.flock(fd, LOCK_EX | LOCK_NB) != 0 {
            _ = Darwin.close(fd)
            return nil
        }

        return SingleInstanceGuard(lockFileDescriptor: fd)
    }

    func release() {
        guard lockFileDescriptor >= 0 else { return }
        let fd = lockFileDescriptor
        lockFileDescriptor = -1
        _ = Darwin.flock(fd, LOCK_UN)
        _ = Darwin.close(fd)
    }
}
