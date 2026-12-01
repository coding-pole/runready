# RunReady — Adaptive Running Coach

> Your body changes. Your training plan should too.

## 1. Cel projektu

RunReady to prototyp aplikacji iOS, która pomaga biegaczom dostosować zaplanowany trening do aktualnej regeneracji, wykorzystując dane Apple Health, przejrzyste algorytmy i opcjonalną warstwę AI.

Projekt stanowi element portfolio Senior iOS / Product Engineer, przygotowany m.in. z myślą o rekrutacji do Bevel. Ma pokazać praktyczne kompetencje hands-on, architekturę, Swift Concurrency, HealthKit, jakość UX, algorytmy, testowanie oraz AI-native delivery. Nie ma być kopią Bevel ani produktem medycznym.

## 2. Problem i propozycja wartości

Statyczne plany treningowe nie uwzględniają codziennych zmian snu, obciążenia treningowego i regeneracji. RunReady odpowiada na pytanie: **czy warto dziś wykonać zaplanowany trening, zmniejszyć jego intensywność czy odpocząć?**

Grupa docelowa: regularnie trenujący biegacze korzystający z Apple Watch i Apple Health.

## 3. Zakres MVP

| Funkcjonalność | Priorytet |
|---|---|
| Odczyt HRV (SDNN), tętna spoczynkowego, snu i treningów z HealthKit | P0 |
| Indywidualna baza odniesienia z poprzednich 28 dni | P0 |
| Eksperymentalny, wyjaśnialny Readiness Score | P0 |
| Dashboard i wykresy trendów | P0 |
| Wprowadzenie planowanego treningu i sugestia jego modyfikacji | P0 |
| AI Daily Insight z opcjonalnym dostawcą AI i lokalnym fallbackiem | P0 |
| Demo Mode z syntetycznymi danymi | P0 |
| Podstawowa aplikacja watchOS | P1 |
| Eksport treningu przez WorkoutKit (na zgodnych urządzeniach) | P1 |
| Rozmowa z AI o treningach | P2 |

Poza zakresem: logowanie, subskrypcje, synchronizacja serwerowa, integracja ze Stravą, pełny generator planów treningowych.

## 4. UX i scenariusz demonstracyjny

Główny ekran Today prezentuje:

- Readiness Score i poziom kompletności danych.
- HRV, tętno spoczynkowe, sen, ostatnie obciążenie treningowe.
- Zmiany względem indywidualnej bazy odniesienia.
- Daily Insight: krótkie uzasadnienie sugestii.
- Zaplanowany trening i proponowaną modyfikację.
- Siedmiodniowy trend regeneracji.

Pozostałe widoki: Trends, Plan oraz w przyszłości Coach. Interfejs w języku angielskim, z naciskiem na czytelną typografię, dostępność, dark mode i szybkie zrozumienie rekomendacji.

Przykład fikcyjnych danych: readiness 82/100, HRV 64 ms, resting HR 48 bpm, sen 7 h 42 min; planowany tempo run 10 km w tempie 4:20 min/km. Wynik jest ilustracją UX, nie zwalidowaną oceną fizjologiczną.

## 5. Architektura

```mermaid
flowchart TD
    HK[HealthKit] --> R[Health Data Repository]
    DEMO[Synthetic Demo Provider] --> R
    R --> A[Health Analytics Engine]
    A --> T[Training Engine]
    A --> I[AI Insight Provider]
    T --> I
    T --> UI[SwiftUI / watchOS]
    I --> UI
    A --> UI
```

- **Health Data Repository:** abstrakcja źródeł danych, async/await, izolacja współdzielonego stanu tam, gdzie uzasadniona.
- **Health Analytics Engine:** czysty Swift, deterministyczne obliczenia, niezależność od UI i HealthKit.
- **Training Engine:** reguły modyfikacji treningu, oddzielone od interpretacji AI.
- **AI Insight Provider:** opcjonalna narracja oparta na obliczonych agregatach, bez samodzielnego wyznaczania wyniku.
- **Presentation:** SwiftUI, Observation, Swift Charts, dependency injection i architektura feature-based.

## 6. Algorytmy i jakość danych

1. Pobierz i ujednolić dane dzienne, uwzględniając źródła pomiarów i lokalną strefę czasową.
2. Wyznacz rolling baseline z poprzednich 28 dni, bez uwzględniania ocenianego dnia.
3. Oblicz odchylenia HRV, tętna spoczynkowego, snu i obciążenia od indywidualnego poziomu; przetestuj odporność na wartości odstające.
4. Wyznacz eksperymentalny wynik 0–100 oraz kompletność danych. Wagi i progi udokumentuj jako hipotezy, nie normy medyczne.
5. W przypadku niewystarczających danych pokaż odpowiedni komunikat zamiast sztucznie precyzyjnego wyniku.
6. Wygeneruj deterministyczną sugestię (utrzymaj / zmniejsz / odpocznij) oraz wyjaśnienie czynników. AI może jedynie zredagować uzasadnienie.

Przypadki brzegowe: brak pomiarów HRV, odmowa dostępu, nakładające się próbki snu, różne źródła, zmiana strefy czasowej, krótkie serie danych, awaria AI. Brak danych nie jest dowodem złej regeneracji. Aplikacja nie służy diagnozowaniu ani zastępowaniu porad specjalisty.

## 7. Stack technologiczny

| Obszar | Technologia / podejście |
|---|---|
| Język | Swift 6, strict concurrency |
| UI | SwiftUI, Observation, Swift Charts |
| Health | HealthKit, opcjonalne aktualizacje w tle |
| Concurrency | Actors, TaskGroup, AsyncSequence tam, gdzie uzasadnione |
| Architektura | Feature-based, dependency injection |
| Persistence | SwiftData tylko jeśli potrzebna |
| AI | Structured output, protokół dostawcy, lokalny fallback |
| Testy | Swift Testing, XCTest UI |
| CI | GitHub Actions, build i testy |
| Performance | Instruments, rzeczywiste pomiary |
| AI workflow | AGENTS.md, małe PR-y, review i weryfikacja kodu |

Prywatność: dane zdrowotne domyślnie pozostają na urządzeniu; ewentualne przekazywanie agregatów do zewnętrznego AI wymaga świadomej zgody i zgodności z zasadami Apple. Publiczne repozytorium zawiera wyłącznie dane syntetyczne; bez kluczy API i prywatnych eksportów HealthKit.

## 8. Plan realizacji — 3 dni

### Dzień 1 — Core Engineering (6–8 h)
- [ ] Struktura projektu i architektura.
- [ ] HealthKit Data Provider.
- [ ] Synthetic Demo Provider.
- [ ] Algorytm Readiness Score i Training Engine.
- [ ] Testy jednostkowe algorytmów i brakujących danych.

### Dzień 2 — Product & Design (6–8 h)
- [ ] Dashboard SwiftUI.
- [ ] Wykresy Swift Charts.
- [ ] Baseline i trendy.
- [ ] AI Daily Insight z fallbackiem.
- [ ] Sugestie modyfikacji treningu.

### Dzień 3 — Portfolio & Quality (4–8 h)
- [ ] Obsługa edge cases i dostępność.
- [ ] GitHub Actions i testy integracyjne/UI.
- [ ] README, diagram architektury i ADR-y.
- [ ] Nagranie demonstracyjne 60–90 sekund.
- [ ] Podstawowy watchOS companion, tylko jeśli ukończono P0.

Łącznie: 16–24 godzin jako szacunek, nie gwarancja. W razie ograniczeń czasowych pierwszeństwo ma działający i przetestowany P0.

## 9. GitHub i kryteria ukończenia

Główne repozytorium: `runready-ios`. Opcjonalnie w przyszłości: `health-analytics-swift` (wydzielony Swift Package) i `ai-native-ios-workflow` (case study procesu).

README w języku angielskim powinno zawierać:

- GIF lub nagranie działającej aplikacji na początku.
- Problem produktowy, screenshoty oraz instrukcję uruchomienia Demo Mode bez osobistych danych zdrowotnych.
- Diagram architektury, uzasadnienie decyzji i trade-offs.
- Wyniki faktycznie wykonanych testów oraz pomiarów wydajności.
- Opis wykorzystania agentów AI i ręcznej weryfikacji kodu.
- Ograniczenia algorytmu, zasady prywatności i roadmapę.

Definition of Done: aplikacja uruchamia się w trybie demo, obsługuje rzeczywisty import na kompatybilnym urządzeniu, pokazuje wyjaśnialne wyniki, działa bez AI, przechodzi testy kluczowych algorytmów i posiada instrukcję odtworzenia demo. Brak danych i błędy nie powodują awarii.

## 10. Pozycjonowanie rekrutacyjne

Projekt powinien pokazać doświadczonego inżyniera produktowego, który łączy deep iOS expertise, technical leadership, product thinking i AI-native development.

Proponowany opis portfolio:

> RunReady is a native iOS prototype that turns Apple Health data into explainable, personalized running recommendations. It demonstrates modern Swift concurrency, deterministic health analytics, thoughtful product design, and a privacy-conscious AI insight layer.

Jeżeli faktyczny czas realizacji to potwierdzi, można wykorzystać hasło: *From product idea to working HealthKit prototype in 24 engineering hours using an AI-native development workflow.*

Oferta referencyjna: [Bevel — Senior iOS Engineer](https://jobs.ashbyhq.com/Bevel/36ddb15e-5787-4b6c-a147-cd3829e6cfe8).

Dokument jest propozycją projektu, nie opisem już zrealizowanej aplikacji. Nie należy odkładać aplikowania do Bevel do czasu ukończenia prototypu.
