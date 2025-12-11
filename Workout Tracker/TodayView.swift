import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.name) private var routines: [Routine]

    @State private var selectedRoutineIndex: Int = -1
    @State private var activeSession: WorkoutSession?
    @State private var navigateToSession: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Today")
                    .font(.largeTitle)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if routines.isEmpty {
                    Text("No routines yet. Go to the Routines tab to create one.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                } else {
                    Picker("Routine", selection: $selectedRoutineIndex) {
                        Text("Select a routine").tag(-1)
                        ForEach(routines.indices, id: \.self) { index in
                            Text(routines[index].name)
                                .tag(index)
                        }
                    }
                    .pickerStyle(.menu)

                    Button {
                        startSession()
                    } label: {
                        Text("Start Guided Workout")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedRoutineIndex < 0)
                }

                Spacer()

                // Hidden navigation link that activates when we create a session
                if let session = activeSession {
                    NavigationLink(
                        isActive: $navigateToSession,
                        destination: {
                            GuidedWorkoutView(session: session)
                        },
                        label: {
                            EmptyView()
                        }
                    )
                    .hidden()
                }
            }
            .padding()
        }
    }

    private func startSession() {
        guard selectedRoutineIndex >= 0,
              selectedRoutineIndex < routines.count else { return }

        let routine = routines[selectedRoutineIndex]
        let session = WorkoutSession(date: Date(), routine: routine)

        context.insert(session)
        try? context.save()

        activeSession = session
        navigateToSession = true
    }
}

