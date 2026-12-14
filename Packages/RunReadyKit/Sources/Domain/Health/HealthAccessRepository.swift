import Foundation

/// Asks the user for read access to the Health types the app needs.
public protocol HealthAccessRepository: Sendable {
    func requestReadAccess() async throws(HealthDataError)
}
