import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutSession.date, order: .reverse)
    private var sessions: [WorkoutSession]

    var body: some View {
        NavigationStack {
            List {
                ForEach(sessions) { session in
                    NavigationLink {
                        WorkoutSessionView(session: session)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(session.routine?.name ?? "Custom Workout")
                                .font(.headline)
                            Text(session.date, style: .date)
                            Text(session.date, style: .time)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete(perform: deleteSessions)
            }
            .navigationTitle("History")
        }
    }

    private func deleteSessions(at offsets: IndexSet) {
        for index in offsets {
            let session = sessions[index]
            context.delete(session)
        }
        try? context.save()
    }
}

