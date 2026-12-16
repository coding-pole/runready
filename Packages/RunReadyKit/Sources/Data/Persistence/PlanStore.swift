#if canImport(SwiftData)
    import Foundation
    import SwiftData

    enum PlanStore {
        static var defaultURL: URL {
            URL.applicationSupportDirectory.appendingPathComponent("RunReady.store")
        }
        static func open(url: URL) throws -> ModelContainer {
            if url == defaultURL {
                // Application Support may not exist on a fresh install; only the default store creates it.
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            }
            guard FileManager.default.fileExists(atPath: url.deletingLastPathComponent().path) else {
                throw CocoaError(.fileNoSuchFile)
            }
            let schema = Schema([
                TrainingPlanRecord.self, TrackedWorkoutRecord.self, LedgerStateRecord.self,
            ])
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }
#endif
