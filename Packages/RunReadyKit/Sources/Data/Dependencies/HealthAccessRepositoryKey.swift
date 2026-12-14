import Dependencies
import Domain

private enum HealthAccessRepositoryKey: DependencyKey {
    #if canImport(HealthKit)
        static let liveValue: any HealthAccessRepository = LiveHealthAccessRepository()
    #else
        static let liveValue: any HealthAccessRepository = UnavailableHealthAccessRepository()
    #endif
    static let testValue: any HealthAccessRepository = UnimplementedHealthAccessRepository()
}

extension DependencyValues {
    /// Requests read access to the Health types the app needs.
    public var healthAccessRepository: any HealthAccessRepository {
        get { self[HealthAccessRepositoryKey.self] }
        set { self[HealthAccessRepositoryKey.self] = newValue }
    }
}

private struct UnavailableHealthAccessRepository: HealthAccessRepository {
    func requestReadAccess() async throws(HealthDataError) { throw .unavailable }
}

private struct UnimplementedHealthAccessRepository: HealthAccessRepository {
    func requestReadAccess() async throws(HealthDataError) {
        reportIssue("Unimplemented: @Dependency(\\.healthAccessRepository)")
        throw .unavailable
    }
}
