import SwiftUI
import SwiftData

struct WorkoutSessionView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Bindable var session: WorkoutSession

    @State private var editingSet: SetRecord?
    @State private var editWeight: String = ""
    @State private var editReps: String = ""

    @State private var showDeleteConfirm: Bool = false

    var body: some View {
        List {
            Section("Session Info") {
                Text(session.routine?.name ?? "Custom Workout")
                Text(session.date, style: .date)
                Text(session.date, style: .time)
            }

            Section("Sets") {
                if let routine = session.routine,
                   !routine.exercises.isEmpty {
                    // Template-based workout: group sets by exercise
                    let sortedRoutineExercises = routine.exercises
                        .sorted { $0.orderIndex < $1.orderIndex }

                    ForEach(sortedRoutineExercises) { re in
                        let exerciseName = re.exercise?.name ?? "Exercise"
                        let setsForExercise = session.sets
                            .filter { $0.exercise === re.exercise }
                            .sorted { $0.setIndex < $1.setIndex }

                        if !setsForExercise.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(exerciseName)
                                        .font(.headline)
                                    Spacer()
                                    if let exercise = re.exercise {
                                        NavigationLink {
                                            ExerciseHistoryView(exercise: exercise)
                                        } label: {
                                            Image(systemName: "chart.line.uptrend.xyaxis")
                                                .imageScale(.medium)
                                        }
                                    }
                                }

                                ForEach(setsForExercise) { set in
                                    Button {
                                        beginEditing(set: set)
                                    } label: {
                                        HStack {
                                            Text("Set \(set.setIndex):")
                                            Spacer()
                                            Text("\(Int(set.weight)) × \(set.reps)")
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .font(.caption)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                } else {
                    // No routine: group by exercise name
                    let grouped = groupSetsByExercise(session.sets)

                    if grouped.isEmpty {
                        Text("No sets logged for this session.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(grouped, id: \.exerciseName) { group in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(group.exerciseName)
                                        .font(.headline)
                                    Spacer()
                                    if let exercise = group.sets.first?.exercise {
                                        NavigationLink {
                                            ExerciseHistoryView(exercise: exercise)
                                        } label: {
                                            Image(systemName: "chart.line.uptrend.xyaxis")
                                                .imageScale(.medium)
                                        }
                                    }
                                }

                                ForEach(group.sets) { set in
                                    Button {
                                        beginEditing(set: set)
                                    } label: {
                                        HStack {
                                            Text("Set \(set.setIndex):")
                                            Spacer()
                                            Text("\(Int(set.weight)) × \(set.reps)")
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .font(.caption)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }

            if let notes = session.notes, !notes.isEmpty {
                Section("Notes") {
                    Text(notes)
                }
            }
        }
        .navigationTitle("Session")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Image(systemName: "trash")
                }
            }
        }
        .alert("Delete Workout?",
               isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                deleteSession()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will permanently remove this workout and all its sets from your history.")
        }
        .sheet(item: $editingSet) { set in
            EditSetSheet(
                set: set,
                weight: $editWeight,
                reps: $editReps,
                onSave: { applyEditToSet(set: set) },
                onCancel: { editingSet = nil }
            )
        }
    }

    // MARK: - Grouping helper for non-template sessions

    private struct ExerciseGroup {
        let exerciseName: String
        let sets: [SetRecord]
    }

    private func groupSetsByExercise(_ sets: [SetRecord]) -> [ExerciseGroup] {
        var dict: [String: [SetRecord]] = [:]

        for set in sets {
            let name = set.exercise?.name ?? "Exercise"
            dict[name, default: []].append(set)
        }

        let groups = dict.map { key, value in
            ExerciseGroup(
                exerciseName: key,
                sets: value.sorted { $0.setIndex < $1.setIndex }
            )
        }

        return groups.sorted { $0.exerciseName < $1.exerciseName }
    }

    // MARK: - Editing helpers

    private func beginEditing(set: SetRecord) {
        editingSet = set
        editWeight = String(Int(set.weight))
        editReps = String(set.reps)
    }

    private func applyEditToSet(set: SetRecord) {
        guard let newWeight = Double(editWeight),
              let newReps = Int(editReps) else {
            editingSet = nil
            return
        }

        set.weight = newWeight
        set.reps = newReps

        try? context.save()
        editingSet = nil
    }

    // MARK: - Delete session

    private func deleteSession() {
        context.delete(session)
        try? context.save()
        dismiss()
    }
}

