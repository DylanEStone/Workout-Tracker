import SwiftUI
import SwiftData

struct AddExerciseToRoutineView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Bindable var routine: Routine

    @Query(sort: \Exercise.name) private var allExercises: [Exercise]

    @State private var selectedExistingExerciseIndex: Int = -1
    @State private var newExerciseName: String = ""

    @State private var targetSets: Int = 3
    @State private var targetWeight: String = ""   // <- single optional target weight
    @State private var repsMin: String = ""
    @State private var repsMax: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    Picker("Existing", selection: $selectedExistingExerciseIndex) {
                        Text("None").tag(-1)
                        ForEach(allExercises.indices, id: \.self) { index in
                            Text(allExercises[index].name)
                                .tag(index)
                        }
                    }

                    Text("Or create new:")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    TextField("New exercise name", text: $newExerciseName)
                }

                Section("Targets") {
                    Stepper("Sets: \(targetSets)", value: $targetSets, in: 1...10)

                    HStack {
                        TextField("Target weight (optional)", text: $targetWeight)
                            .keyboardType(.decimalPad)
                        Text("lb")
                    }

                    HStack {
                        TextField("Reps min", text: $repsMin)
                            .keyboardType(.numberPad)
                        Text("to")
                        TextField("Reps max", text: $repsMax)
                            .keyboardType(.numberPad)
                    }
                }
            }
            .navigationTitle("Add Exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        addExercise()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private var canSave: Bool {
        if selectedExistingExerciseIndex >= 0 &&
            selectedExistingExerciseIndex < allExercises.count {
            return true
        }
        return !newExerciseName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func addExercise() {
        // Resolve or create Exercise
        let exercise: Exercise
        if selectedExistingExerciseIndex >= 0 &&
            selectedExistingExerciseIndex < allExercises.count {
            exercise = allExercises[selectedExistingExerciseIndex]
        } else {
            let trimmedName = newExerciseName.trimmingCharacters(in: .whitespaces)
            exercise = Exercise(name: trimmedName)
            context.insert(exercise)
        }

        // Parse numeric fields
        let w = targetWeight.isEmpty ? nil : Double(targetWeight)
        let rMin = Int(repsMin)
        let rMax = Int(repsMax)

        let nextOrderIndex = (routine.exercises.map { $0.orderIndex }.max() ?? -1) + 1

        let re = RoutineExercise(
            orderIndex: nextOrderIndex,
            targetSets: targetSets,
            targetWeight: w,
            targetRepsMin: rMin,
            targetRepsMax: rMax,
            exercise: exercise,
            routine: routine
        )

        routine.exercises.append(re)
        context.insert(re)

        try? context.save()
        dismiss()
    }
}

