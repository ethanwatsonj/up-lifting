import Foundation

struct ExerciseLibrary {
    static let exercises: [Exercise] = [
        // Chest
        Exercise(id: "bench-press", name: "Bench Press", muscleGroup: .chest, equipment: .barbell),
        Exercise(id: "incline-bench", name: "Incline Bench Press", muscleGroup: .chest, equipment: .barbell),
        Exercise(id: "db-bench", name: "Dumbbell Bench Press", muscleGroup: .chest, equipment: .dumbbell),
        Exercise(id: "db-fly", name: "Dumbbell Fly", muscleGroup: .chest, equipment: .dumbbell),
        Exercise(id: "push-ups", name: "Push-ups", muscleGroup: .chest, equipment: .bodyweight),
        Exercise(id: "cable-fly", name: "Cable Fly", muscleGroup: .chest, equipment: .cable),
        Exercise(id: "chest-press", name: "Chest Press Machine", muscleGroup: .chest, equipment: .machine),

        // Back
        Exercise(id: "pull-ups", name: "Pull-ups", muscleGroup: .back, equipment: .bodyweight),
        Exercise(id: "barbell-row", name: "Barbell Row", muscleGroup: .back, equipment: .barbell),
        Exercise(id: "deadlift", name: "Deadlift", muscleGroup: .back, equipment: .barbell),
        Exercise(id: "lat-pulldown", name: "Lat Pulldown", muscleGroup: .back, equipment: .cable),
        Exercise(id: "db-row", name: "Dumbbell Row", muscleGroup: .back, equipment: .dumbbell),
        Exercise(id: "seated-row", name: "Seated Cable Row", muscleGroup: .back, equipment: .cable),
        Exercise(id: "chin-ups", name: "Chin-ups", muscleGroup: .back, equipment: .bodyweight),

        // Shoulders
        Exercise(id: "ohp", name: "Overhead Press", muscleGroup: .shoulders, equipment: .barbell),
        Exercise(id: "db-shoulder-press", name: "Dumbbell Shoulder Press", muscleGroup: .shoulders, equipment: .dumbbell),
        Exercise(id: "lateral-raise", name: "Lateral Raise", muscleGroup: .shoulders, equipment: .dumbbell),
        Exercise(id: "front-raise", name: "Front Raise", muscleGroup: .shoulders, equipment: .dumbbell),
        Exercise(id: "face-pull", name: "Face Pull", muscleGroup: .shoulders, equipment: .cable),
        Exercise(id: "reverse-fly", name: "Reverse Fly", muscleGroup: .shoulders, equipment: .dumbbell),

        // Legs
        Exercise(id: "squat", name: "Barbell Squat", muscleGroup: .legs, equipment: .barbell),
        Exercise(id: "leg-press", name: "Leg Press", muscleGroup: .legs, equipment: .machine),
        Exercise(id: "lunges", name: "Lunges", muscleGroup: .legs, equipment: .dumbbell),
        Exercise(id: "leg-curl", name: "Leg Curl", muscleGroup: .legs, equipment: .machine),
        Exercise(id: "leg-extension", name: "Leg Extension", muscleGroup: .legs, equipment: .machine),
        Exercise(id: "rdl", name: "Romanian Deadlift", muscleGroup: .legs, equipment: .barbell),
        Exercise(id: "calf-raise", name: "Calf Raise", muscleGroup: .legs, equipment: .machine),
        Exercise(id: "bulgarian-split", name: "Bulgarian Split Squat", muscleGroup: .legs, equipment: .dumbbell),

        // Arms
        Exercise(id: "bicep-curl", name: "Bicep Curl", muscleGroup: .arms, equipment: .dumbbell),
        Exercise(id: "barbell-curl", name: "Barbell Curl", muscleGroup: .arms, equipment: .barbell),
        Exercise(id: "hammer-curl", name: "Hammer Curl", muscleGroup: .arms, equipment: .dumbbell),
        Exercise(id: "tricep-pushdown", name: "Tricep Pushdown", muscleGroup: .arms, equipment: .cable),
        Exercise(id: "tricep-dips", name: "Tricep Dips", muscleGroup: .arms, equipment: .bodyweight),
        Exercise(id: "skull-crushers", name: "Skull Crushers", muscleGroup: .arms, equipment: .barbell),
        Exercise(id: "preacher-curl", name: "Preacher Curl", muscleGroup: .arms, equipment: .dumbbell),

        // Core
        Exercise(id: "plank", name: "Plank", muscleGroup: .core, equipment: .bodyweight),
        Exercise(id: "crunches", name: "Crunches", muscleGroup: .core, equipment: .bodyweight),
        Exercise(id: "russian-twist", name: "Russian Twist", muscleGroup: .core, equipment: .bodyweight),
        Exercise(id: "leg-raise", name: "Leg Raise", muscleGroup: .core, equipment: .bodyweight),
        Exercise(id: "cable-crunch", name: "Cable Crunch", muscleGroup: .core, equipment: .cable),
        Exercise(id: "ab-wheel", name: "Ab Wheel Rollout", muscleGroup: .core, equipment: .bodyweight),

        // Cardio
        Exercise(id: "treadmill", name: "Treadmill Run", muscleGroup: .cardio, equipment: .machine),
        Exercise(id: "cycling", name: "Stationary Bike", muscleGroup: .cardio, equipment: .machine),
        Exercise(id: "jump-rope", name: "Jump Rope", muscleGroup: .cardio, equipment: .bodyweight),
        Exercise(id: "rowing-machine", name: "Rowing Machine", muscleGroup: .cardio, equipment: .machine),
    ]

    static func exercises(for muscleGroup: MuscleGroup) -> [Exercise] {
        exercises.filter { $0.muscleGroup == muscleGroup }
    }

    static func search(_ query: String) -> [Exercise] {
        guard !query.isEmpty else { return exercises }
        let lowered = query.lowercased()
        return exercises.filter {
            $0.name.lowercased().contains(lowered) ||
            $0.muscleGroup.displayName.lowercased().contains(lowered) ||
            $0.equipment.displayName.lowercased().contains(lowered)
        }
    }
}
