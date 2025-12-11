import SwiftUI
import SwiftData

struct RoutineDetailView: View {
    @Environment(\.modelContext) private var context
    @Bindable var routine: Routine

    @State private var isAddingExercise = false

    private var sortedExercises: [RoutineExercise] {
        routine.exercises.sorted { $0.orderIndex < $1.orderIndex }
    }

    var body: some View {
        List {
            Section("Info") {
                Text(routine.name)
                    .font(.headline)
                if let notes = routine.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.subheadline)
                }
            }

            Section("Exercises") {
                if sortedExercises.isEmpty {
                    Text("No exercises yet. Tap + to add.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sortedExercises) { re in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(re.exercise?.name ?? "Unnamed Exercise")
                                .font(.headline)

                            HStack(spacing: 12) {
                                if let w = re.targetWeight {
                                    Text("Weight: \(Int(w))")
                                        .font(.caption)
                                }
                                if let rMin = re.targetRepsMin,
                                   let rMax = re.targetRepsMax {
                                    Text("Reps: \(rMin)–\(rMax)")
                                        .font(.caption)
                                }
                                Text("Sets: \(re.targetSets)")
                                    .font(.caption)
                            }
                            .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete(perform: deleteRoutineExercise)
                }
            }
        }
        .navigationTitle(routine.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isAddingExercise = true
                } label: {
                    Label("Add Exercise", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isAddingExercise) {
            AddExerciseToRoutineView(routine: routine)
        }
    }

    private func deleteRoutineExercise(at offsets: IndexSet) {
        let sorted = sortedExercises
        for index in offsets {
            let re = sorted[index]
            context.delete(re)
        }
        try? context.save()
    }
}

