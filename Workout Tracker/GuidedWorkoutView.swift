import SwiftUI
import SwiftData
import Combine

struct GuidedWorkoutView: View {
    @Environment(\.modelContext) private var context

    @Bindable var session: WorkoutSession

    // All sessions for "last time" lookup (newest first)
    @Query(sort: \WorkoutSession.date, order: .reverse)
    private var allSessions: [WorkoutSession]

    // Flow state
    @State private var exerciseIndex: Int = 0
    @State private var currentSet: Int = 1

    @State private var inputWeight: String = ""
    @State private var inputReps: String = ""

    // Rest timer state
    @State private var isResting: Bool = false
    @State private var restSecondsRemaining: Int = 0
    @State private var restEndDate: Date? = nil
    private let restDuration: Int = 120   // 2 minutes

    @State private var isComplete: Bool = false

    // Editing state for an already-logged set (current workout)
    @State private var editingSet: SetRecord?
    @State private var editWeight: String = ""
    @State private var editReps: String = ""

    // Global 1-second timer; we only use it when isResting == true
    private let timer = Timer
        .publish(every: 1, on: .main, in: .common)
        .autoconnect()

    var body: some View {
        let sortedExercises = (session.routine?.exercises ?? [])
            .sorted { $0.orderIndex < $1.orderIndex }

        return Group {
            if sortedExercises.isEmpty {
                Text("This routine has no exercises.")
                    .foregroundStyle(.secondary)
                    .navigationTitle("Workout")
            } else if isComplete {
                completionView(sortedExercises: sortedExercises)
            } else {
                mainWorkoutView(sortedExercises: sortedExercises)
            }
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
        .onReceive(timer) { _ in
            guard isResting else { return }
            updateRestRemaining()
        }
        .onAppear {
            if isResting {
                updateRestRemaining()
            }
        }
    }

    // MARK: - Main workout view

    @ViewBuilder
    private func mainWorkoutView(sortedExercises: [RoutineExercise]) -> some View {
        let currentRoutineExercise = sortedExercises[exerciseIndex]
        let exercise = currentRoutineExercise.exercise

        VStack(alignment: .leading, spacing: 16) {
            Text(session.routine?.name ?? "Workout")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text(exercise?.name ?? "Exercise")
                .font(.largeTitle)
                .bold()

            Text("Set \(currentSet) of \(currentRoutineExercise.targetSets)")
                .font(.subheadline)

            // Target info (single targetWeight)
            if let info = targetDescription(for: currentRoutineExercise) {
                Text("Target: \(info)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Last time info (previous sessions only)
            if let exercise = exercise,
               let last = lastPerformance(for: exercise) {
                Text("Last time: \(Int(last.weight)) × \(last.reps)")
                    .font(.subheadline)
            } else {
                Text("No previous history for this exercise.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Divider()

            // Sets already logged this session for this exercise
            let loggedSets = session.sets
                .filter { $0.exercise === exercise }
                .sorted { $0.setIndex < $1.setIndex }

            if !loggedSets.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Today so far (tap a set to edit):")
                        .font(.subheadline)
                    ForEach(loggedSets) { set in
                        Button {
                            beginEditing(set: set)
                        } label: {
                            HStack {
                                Text("Set \(set.setIndex):")
                                Spacer()
                                Text("\(Int(set.weight)) × \(set.reps)")
                            }
                            .font(.caption)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Divider()

            // Input + button / rest timer
            if isResting {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Rest")
                        .font(.headline)
                    Text(formattedRestTime())
                        .font(.title2)
                        .monospacedDigit()

                    Button("Skip Rest") {
                        skipRest()
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                VStack(spacing: 12) {
                    HStack {
                        TextField("Weight", text: $inputWeight)
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                        Text("lb")
                    }

                    HStack {
                        TextField("Reps", text: $inputReps)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                    }

                    Button {
                        logSet(for: currentRoutineExercise)
                    } label: {
                        Text("Log Set & Start Rest")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canLog)
                }
            }

            Spacer()

            if sortedExercises.count > 1 {
                Text("Exercise \(exerciseIndex + 1) of \(sortedExercises.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Completion view

    @ViewBuilder
    private func completionView(sortedExercises: [RoutineExercise]) -> some View {
        VStack(spacing: 16) {
            Text("Workout Complete")
                .font(.title)
                .bold()
            Text("Nice work! All exercises in this routine are done.")
                .multilineTextAlignment(.center)

            List {
                Section("Summary") {
                    ForEach(sortedExercises) { re in
                        let exerciseName = re.exercise?.name ?? "Exercise"
                        let sets = session.sets
                            .filter { $0.exercise === re.exercise }
                            .sorted { $0.setIndex < $1.setIndex }

                        if !sets.isEmpty {
                            VStack(alignment: .leading) {
                                Text(exerciseName)
                                    .font(.headline)
                                ForEach(sets) { set in
                                    Text("Set \(set.setIndex): \(Int(set.weight)) × \(set.reps)")
                                        .font(.caption)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .navigationTitle("Workout")
    }

    // MARK: - Helpers

    private var canLog: Bool {
        guard !isResting else { return false }
        guard Double(inputWeight) != nil else { return false }
        guard Int(inputReps) != nil else { return false }
        return true
    }

    private func targetDescription(for re: RoutineExercise) -> String? {
        var parts: [String] = []

        if let w = re.targetWeight {
            parts.append("Weight \(Int(w))")
        }
        if let rMin = re.targetRepsMin, let rMax = re.targetRepsMax {
            parts.append("Reps \(rMin)–\(rMax)")
        }

        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }

    private func lastPerformance(for exercise: Exercise) -> (weight: Double, reps: Int)? {
        // Look through past sessions (newest first), skip current session
        for s in allSessions {
            if s === session { continue }

            let sets = s.sets
                .filter { $0.exercise === exercise && !$0.isWarmup }
                .sorted { $0.setIndex < $1.setIndex }

            if let lastSet = sets.last {
                return (lastSet.weight, lastSet.reps)
            }
        }
        return nil
    }

    private func logSet(for routineExercise: RoutineExercise) {
        guard let exercise = routineExercise.exercise else { return }
        guard let weight = Double(inputWeight),
              let reps = Int(inputReps) else { return }

        let newSet = SetRecord(
            setIndex: currentSet,
            weight: weight,
            reps: reps,
            isWarmup: false,
            exercise: exercise,
            session: session
        )

        session.sets.append(newSet)
        context.insert(newSet)
        try? context.save()

        inputWeight = ""
        inputReps = ""
        startRest()
    }

    // MARK: - Rest logic (background-aware)

    private func startRest() {
        restEndDate = Date().addingTimeInterval(TimeInterval(restDuration))
        isResting = true
        NotificationManager.shared.cancelRestNotification()
        NotificationManager.shared.scheduleRestNotification(after: restDuration)
        updateRestRemaining()
    }

    private func updateRestRemaining() {
        guard let end = restEndDate else { return }

        let remaining = Int(ceil(end.timeIntervalSinceNow))
        restSecondsRemaining = max(0, remaining)

        if restSecondsRemaining <= 0 {
            finishRest()
        }
    }

    private func finishRest() {
        isResting = false
        restSecondsRemaining = 0
        restEndDate = nil

        NotificationManager.shared.cancelRestNotification()
        NotificationManager.shared.playRestFinishedSound()
        advanceSetOrExercise()
    }

    private func skipRest() {
        NotificationManager.shared.cancelRestNotification()
        isResting = false
        restSecondsRemaining = 0
        restEndDate = nil
        advanceSetOrExercise()
    }

    private func advanceSetOrExercise() {
        guard let routine = session.routine else { return }
        let sortedExercises = routine.exercises.sorted { $0.orderIndex < $1.orderIndex }
        guard !sortedExercises.isEmpty else { return }

        let currentRoutineExercise = sortedExercises[exerciseIndex]

        if currentSet < currentRoutineExercise.targetSets {
            // More sets of this exercise
            currentSet += 1
        } else {
            // Move to next exercise or finish workout
            if exerciseIndex + 1 < sortedExercises.count {
                exerciseIndex += 1
                currentSet = 1
            } else {
                finalizeWorkout()
            }
        }
    }

    private func formattedRestTime() -> String {
        let minutes = restSecondsRemaining / 60
        let seconds = restSecondsRemaining % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Editing logic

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

    // MARK: - Finalize workout & update targets

    private func finalizeWorkout() {
        guard !isComplete else { return }
        isComplete = true
        updateTargetsFromSession()
    }

    /// For each routine exercise, set its targetWeight to the
    /// lowest weight used for that exercise in this session.
    private func updateTargetsFromSession() {
        guard let routine = session.routine else { return }

        for re in routine.exercises {
            guard let ex = re.exercise else { continue }

            let weights = session.sets
                .filter { $0.exercise === ex && !$0.isWarmup }
                .map { $0.weight }

            if let minWeight = weights.min() {
                re.targetWeight = minWeight
            }
        }

        try? context.save()
    }
}

