import Foundation

struct ReleaseTag: Codable, Hashable, Comparable, CustomStringConvertible {
    let major: Int
    let minor: Int
    let patch: Int
    static let presets = [
        ReleaseTag(major: 27, minor: 0, patch: 0),
        ReleaseTag(major: 27, minor: 2, patch: 0)
    ]
    static var destination: ReleaseTag { fromSystemVersion(ProcessInfo.processInfo.operatingSystemVersion) }
    static func fromSystemVersion(_ version: OperatingSystemVersion) -> ReleaseTag {
        ReleaseTag(major: version.majorVersion, minor: version.minorVersion, patch: version.patchVersion)
    }
    static func < (lhs: Self, rhs: Self) -> Bool {
        [lhs.major, lhs.minor, lhs.patch].lexicographicallyPrecedes([rhs.major, rhs.minor, rhs.patch])
    }
    var description: String { "\(major).\(minor).\(patch)" }
    var isValid: Bool { (1...99).contains(major) && (0...99).contains(minor) && (0...99).contains(patch) }
    static func parse(_ input: String) -> Self? {
        let parts = input.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ".", omittingEmptySubsequences: false)
        guard (2...3).contains(parts.count), parts.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) } }) else { return nil }
        let values = parts.compactMap { Int($0) }
        guard values.count == parts.count else { return nil }
        let tag = Self(major: values[0], minor: values[1], patch: values.count == 3 ? values[2] : 0)
        return tag.isValid ? tag : nil
    }
}
