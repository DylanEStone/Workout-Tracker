import Foundation
import SwiftData

@Model
class Exercise {
    var name: String
    var muscleGroup: String?
    var isBodyweight: Bool

    init(name: String,
         muscleGroup: String? = nil,
         isBodyweight: Bool = false) {
        self.name = name
        self.muscleGroup = muscleGroup
        self.isBodyweight = isBodyweight
    }
}

@Model
class Routine {
    var name: String
    var notes: String?

    // Ordered list of exercises in this routine
    var exercises: [RoutineExercise] = []

    init(name: String, notes: String? = nil) {
        self.name = name      // fixed typo: was `this.name`
        self.notes = notes
    }
}

@Model
class RoutineExercise {
    var orderIndex: Int
    var targetSets: Int
    var targetWeight: Double?          // <- single optional target weight
    var targetRepsMin: Int?
    var targetRepsMax: Int?

    // Relationships
    var exercise: Exercise?
    var routine: Routine?

    init(orderIndex: Int,
         targetSets: Int,
         targetWeight: Double? = nil,
         targetRepsMin: Int? = nil,
         targetRepsMax: Int? = nil,
         exercise: Exercise? = nil,
         routine: Routine? = nil) {

        self.orderIndex = orderIndex
        self.targetSets = targetSets
        self.targetWeight = targetWeight
        self.targetRepsMin = targetRepsMin
        self.targetRepsMax = targetRepsMax
        self.exercise = exercise
        self.routine = routine
    }
}

@Model
class WorkoutSession {
    var date: Date
    var notes: String?

    var routine: Routine?
    var sets: [SetRecord] = []

    init(date: Date = Date(),
         notes: String? = nil,
         routine: Routine? = nil) {
        self.date = date
        self.notes = notes
        self.routine = routine
    }
}

@Model
class SetRecord {
    var setIndex: Int
    var weight: Double
    var reps: Int
    var isWarmup: Bool

    var exercise: Exercise?
    var session: WorkoutSession?

    init(setIndex: Int,
         weight: Double,
         reps: Int,
         isWarmup: Bool = false,
         exercise: Exercise? = nil,
         session: WorkoutSession? = nil) {
        self.setIndex = setIndex
        self.weight = weight
        self.reps = reps
        self.isWarmup = isWarmup
        self.exercise = exercise
        self.session = session
    }
}

