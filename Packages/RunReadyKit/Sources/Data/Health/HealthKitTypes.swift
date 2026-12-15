#if canImport(HealthKit)
    import Domain
    import Foundation
    import HealthKit

    /// Maps the Domain read types and HealthKit samples to Domain readings. Values are never logged.
    enum HealthKitTypes {
        static func objectType(for type: HealthReadType) -> HKObjectType? {
            switch type {
            case .heartRateVariability: HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)
            case .restingHeartRate: HKObjectType.quantityType(forIdentifier: .restingHeartRate)
            case .sleepAnalysis: HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
            case .runningWorkouts: HKObjectType.workoutType()
            }
        }

        static func objectTypes(for types: some Sequence<HealthReadType>) -> Set<HKObjectType> {
            Set(types.compactMap(objectType(for:)))
        }

        static let hrvUnit = HKUnit.secondUnit(with: .milli)
        static let heartRateUnit = HKUnit.count().unitDivided(by: .minute())

        static func readings(_ samples: [HKQuantitySample], unit: HKUnit) -> [HealthSample] {
            samples.map { HealthSample(date: $0.endDate, value: $0.quantity.doubleValue(for: unit)) }
        }

        static func sleepIntervals(_ samples: [HKCategorySample]) -> [SleepInterval] {
            samples.map { sample in
                let value = HKCategoryValueSleepAnalysis(rawValue: sample.value)
                let asleep: Bool
                switch value {
                case .asleepUnspecified, .asleepCore, .asleepDeep, .asleepREM: asleep = true
                default: asleep = false
                }
                return SleepInterval(start: sample.startDate, end: sample.endDate, isAsleep: asleep)
            }
        }

        static func workouts(_ workouts: [HKWorkout]) -> [HealthWorkout] {
            workouts.map {
                HealthWorkout(id: $0.uuid.uuidString, start: $0.startDate, duration: $0.duration)
            }
        }
    }
#endif
