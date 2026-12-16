import Domain
import Testing

@testable import RunReady

@Suite struct DesignThemeTests {}

extension DesignThemeTests {
    // AC-3: the Today theme is chosen from the suggestion.
    @Test(arguments: [(Suggestion.keep, DesignTheme.go), (.reduce, .easy), (.rest, .rest)])
    func eachSuggestionHasItsTheme(suggestion: Suggestion, theme: DesignTheme) {
        #expect(DesignTheme(suggestion: suggestion) == theme)
    }

    @Test func everySuggestionMapsToOneOfTheThreeRecommendationThemes() {
        for suggestion in Suggestion.allCases {
            #expect([DesignTheme.go, .easy, .rest].contains(DesignTheme(suggestion: suggestion)))
        }
    }
}
