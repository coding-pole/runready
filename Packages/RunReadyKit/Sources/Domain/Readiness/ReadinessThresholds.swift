import Foundation

public enum ReadinessThresholds {
    /// Number of prior local days in the personal baseline window (days).
    public static let baselineWindowDays = 28
    /// Minimum distinct days with a value required for a baseline (days).
    public static let minimumBaselineDays = 14
    /// Standard deviation multiplier used to set the normal band (unitless).
    public static let standardDeviationMultiplier = 1.0
    /// Fraction of the baseline mean used as the minimum normal half-width (unitless).
    public static let minimumBandMeanFraction = 0.05
    /// Normalized deviation at which a negative factor is strong (unitless).
    public static let strongDeviationThreshold = 2.0
    /// Acute training load window, including today (days).
    public static let acuteLoadWindowDays = 7
    /// Chronic training load window, including today (days).
    public static let chronicLoadWindowDays = 28
    /// Acute:chronic ratio above which training load is unfavourable (unitless).
    public static let highTrainingLoadRatio = 1.3
    /// Acute:chronic ratio above which training load is strongly unfavourable (unitless).
    public static let strongTrainingLoadRatio = 1.5
    /// Acute:chronic ratio below which training load is favourable (unitless).
    public static let lowTrainingLoadRatio = 0.8
    /// Wellbeing lookback before today, inclusive with today (days).
    public static let wellbeingLookbackDays = 1
    /// Highest wellbeing score that moves the suggestion toward rest (score 1–5).
    public static let lowWellbeingMaximumScore = 2
    /// Wellbeing score treated as neutral (score 1–5).
    public static let neutralWellbeingScore = 3
    /// Lowest wellbeing score treated as positive (score 1–5).
    public static let highWellbeingMinimumScore = 4
}
