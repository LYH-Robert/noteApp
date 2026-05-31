import Foundation
import SwiftData
#if os(iOS)
import UIKit
#endif

public enum SyncConflictPolicy: String, Codable, CaseIterable, Sendable {
    case lastWriteWins
    case manualDiff
}

public enum SyncRecordState: String, Codable, CaseIterable, Sendable {
    case active
    case pendingUpload
    case pendingDelete
    case conflicted
    case deleted
}

public struct SyncMetadata: Codable, Hashable, Sendable {
    public var cloudRecordID: String?
    public var cloudZoneID: String?
    public var changeTag: String?
    public var state: SyncRecordState
    public var conflictPolicy: SyncConflictPolicy
    public var localVersion: Int
    public var remoteVersion: Int?
    public var lastSyncedAt: Date?
    public var lastModifiedDeviceID: String
    public var hasUnresolvedConflict: Bool

    public init(
        cloudRecordID: String? = nil,
        cloudZoneID: String? = nil,
        changeTag: String? = nil,
        state: SyncRecordState = .pendingUpload,
        conflictPolicy: SyncConflictPolicy = .lastWriteWins,
        localVersion: Int = 1,
        remoteVersion: Int? = nil,
        lastSyncedAt: Date? = nil,
        lastModifiedDeviceID: String = DeviceIdentity.currentIdentifier,
        hasUnresolvedConflict: Bool = false
    ) {
        self.cloudRecordID = cloudRecordID
        self.cloudZoneID = cloudZoneID
        self.changeTag = changeTag
        self.state = state
        self.conflictPolicy = conflictPolicy
        self.localVersion = localVersion
        self.remoteVersion = remoteVersion
        self.lastSyncedAt = lastSyncedAt
        self.lastModifiedDeviceID = lastModifiedDeviceID
        self.hasUnresolvedConflict = hasUnresolvedConflict
    }
}

public enum DeviceIdentity {
    public static var currentIdentifier: String {
        #if os(iOS)
        if let identifier = UIDevice.current.identifierForVendor?.uuidString {
            return identifier
        }
        #endif

        return "unknown-device"
    }
}
