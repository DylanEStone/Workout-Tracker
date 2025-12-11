import SwiftUI
import SwiftData
import Charts

struct ExerciseHistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutSession.date) private var sessions: [WorkoutSession]

    let exercise: Exercise

    enum RangeOption: String, CaseIterable, Identifiable {
        case month = "1M"
        case sixMonths = "6M"
        case year = "1Y"
        case all = "All"

        var id: Self { self }

        var label: String {
            switch self {
            case .month:     return "1 month"
            case .sixMonths: return "6 months"
            case .year:      return "1 year"
            case .all:       return "All time"
            }
        }
    }

    @State private var selectedRange: RangeOption = .sixMonths

    struct HistoryPoint: Identifiable {
        let id = UUID()
        let date: Date
        let weight: Double
    }

    private var allPoints: [HistoryPoint] {
        var points: [HistoryPoint] = []

        for session in sessions {
            // All sets in this session for this exercise
            let setsForExercise = session.sets
                .filter { $0.exercise === exercise && !$0.isWarmup }

            guard !setsForExercise.isEmpty else { continue }

            // Use max weight in this session as the "progress" point
            if let maxWeight = setsForExercise.map({ $0.weight }).max() {
                points.append(HistoryPoint(date: session.date, weight: maxWeight))
            }
        }

        // Oldest → newest
        return points.sorted { $0.date < $1.date }
    }

    private var rangeStartDate: Date? {
        let now = Date()
        let calendar = Calendar.current

        switch selectedRange {
        case .month:
            return calendar.date(byAdding: .month, value: -1, to: now)
        case .sixMonths:
            return calendar.date(byAdding: .month, value: -6, to: now)
        case .year:
            return calendar.date(byAdding: .year, value: -1, to: now)
        case .all:
            return nil
        }
    }

    private var visiblePoints: [HistoryPoint] {
        guard let start = rangeStartDate else { return allPoints }
        return allPoints.filter { $0.date >= start }
    }

    var body: some View {
        VStack(spacing: 16) {
            Text(exercise.name)
                .font(.title2)
                .bold()
                .frame(maxWidth: .infinity, alignment: .leading)

            Picker("Range", selection: $selectedRange) {
                ForEach(RangeOption.allCases) { range in
                    Text(range.label).tag(range)
                }
            }
            .pickerStyle(.segmented)

            if visiblePoints.isEmpty {
                Spacer()
                Text("No data for this range yet.")
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                Chart(visiblePoints) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Weight", point.weight)
                    )
                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Weight", point.weight)
                    )
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4))
                }
                .chartYAxis {
                    AxisMarks()
                }
                .frame(height: 260)

                // Simple summary
                if let first = visiblePoints.first,
                   let last = visiblePoints.last {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("First: \(Int(first.weight)) lb")
                        Text("Last:  \(Int(last.weight)) lb")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            Spacer()
        }
        .padding()
        .navigationTitle("Exercise History")
        .navigationBarTitleDisplayMode(.inline)
    }
}

