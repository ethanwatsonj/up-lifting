import Foundation

// MARK: - Exercise Catalog

enum MuscleGroup: String, Codable, CaseIterable, Identifiable {
    case chest, back, shoulders, legs, arms, core, cardio

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .chest: "Chest"
        case .back: "Back"
        case .shoulders: "Shoulders"
        case .legs: "Legs"
        case .arms: "Arms"
        case .core: "Core"
        case .cardio: "Cardio"
        }
    }

    var icon: String {
        switch self {
        case .chest: "figure.strengthtraining.traditional"
        case .back: "figure.rowing"
        case .shoulders: "figure.arms.open"
        case .legs: "figure.walk"
        case .arms: "dumbbell.fill"
        case .core: "figure.core.training"
        case .cardio: "figure.run"
        }
    }
}

enum Equipment: String, Codable {
    case barbell, dumbbell, machine, cable, bodyweight, kettlebell, band

    var displayName: String { rawValue.capitalized }
}

struct Exercise: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let muscleGroup: MuscleGroup
    let equipment: Equipment
}

struct ExerciseSet: Codable, Identifiable {
    let id: String
    var reps: Int
    var weight: Double

    init(id: String = UUID().uuidString, reps: Int = 10, weight: Double = 0) {
        self.id = id
        self.reps = reps
        self.weight = weight
    }
}

// MARK: - Game Models

// One exercise in the back-and-forth chain: who picked it and who has completed it.
struct TurnEntry: Codable, Identifiable {
    let id: String
    let exercise: Exercise
    var sets: [ExerciseSet]
    let proposedBy: String
    var completedBy: [String]

    init(id: String = UUID().uuidString, exercise: Exercise, sets: [ExerciseSet] = [], proposedBy: String) {
        self.id = id
        self.exercise = exercise
        self.sets = sets.isEmpty ? [ExerciseSet()] : sets
        self.proposedBy = proposedBy
        self.completedBy = []
    }

    func isCompleted(by participantID: String) -> Bool {
        completedBy.contains(participantID)
    }

    enum CodingKeys: CodingKey {
        case id, exercise, sets, proposedBy, completedBy
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        exercise = try c.decode(Exercise.self, forKey: .exercise)
        sets = try c.decode([ExerciseSet].self, forKey: .sets)
        proposedBy = try c.decode(String.self, forKey: .proposedBy)
        completedBy = try c.decodeIfPresent([String].self, forKey: .completedBy) ?? []
    }
}

enum GameStatus: String, Codable {
    case active, ended
}

struct GameData: Codable {
    var entries: [TurnEntry]
    var status: GameStatus
    // Unix timestamps so the timer is accurate even if the extension was closed.
    var startedAt: TimeInterval?
    var endedAt: TimeInterval?
    var endedBy: String?
    var lastSentBy: String

    init(
        entries: [TurnEntry] = [],
        status: GameStatus = .active,
        startedAt: TimeInterval? = nil,
        endedAt: TimeInterval? = nil,
        endedBy: String? = nil,
        lastSentBy: String = ""
    ) {
        self.entries = entries
        self.status = status
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.endedBy = endedBy
        self.lastSentBy = lastSentBy
    }

    enum CodingKeys: CodingKey {
        case entries, status, startedAt, endedAt, endedBy, lastSentBy
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        entries = try c.decode([TurnEntry].self, forKey: .entries)
        status = try c.decodeIfPresent(GameStatus.self, forKey: .status) ?? .active
        startedAt = try c.decodeIfPresent(TimeInterval.self, forKey: .startedAt)
        endedAt = try c.decodeIfPresent(TimeInterval.self, forKey: .endedAt)
        endedBy = try c.decodeIfPresent(String.self, forKey: .endedBy)
        lastSentBy = try c.decodeIfPresent(String.self, forKey: .lastSentBy) ?? ""
    }

    func completionCount(for participantID: String) -> Int {
        entries.filter { $0.completedBy.contains(participantID) }.count
    }

    func totalWeightLifted(for participantID: String) -> Double {
        entries
            .filter { $0.completedBy.contains(participantID) }
            .flatMap { $0.sets }
            .reduce(0) { $0 + Double($1.reps) * $1.weight }
    }

    func encode() -> URL? {
        guard let data = try? JSONEncoder().encode(self),
              let encoded = data.base64EncodedString()
                  .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return nil
        }
        var components = URLComponents()
        components.scheme = "uplifting"
        components.host = "game"
        components.queryItems = [URLQueryItem(name: "d", value: encoded)]
        return components.url
    }

    static func decode(from url: URL) -> GameData? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let encoded = components.queryItems?.first(where: { $0.name == "d" })?.value,
              let data = Data(base64Encoded: encoded) else {
            return nil
        }
        return try? JSONDecoder().decode(GameData.self, from: data)
    }
}
