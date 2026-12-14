#if canImport(HealthKit)
    import Domain

    /// Requests read-only Health access: an empty share set and exactly the four read types.
    public actor LiveHealthAccessRepository: HealthAccessRepository {
        static let shareTypes: Set<HealthReadType> = []
        static let readTypes: Set<HealthReadType> = Set(HealthReadType.allCases)

        private let store: any HealthStoring

        public init() {
            self.init(store: HealthKitStore())
        }

        init(store: any HealthStoring) {
            self.store = store
        }

        public func requestReadAccess() async throws(HealthDataError) {
            guard store.isDataAvailable else { throw .unavailable }
            do {
                try await store.requestAuthorization(
                    share: [],
                    read: HealthKitTypes.objectTypes(for: Self.readTypes))
            } catch {
                throw .readFailed
            }
        }
    }
#endif
