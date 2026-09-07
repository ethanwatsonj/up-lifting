import Foundation
import Observation
import SwiftUI

enum TurnPhase {
    case pickingFirst        // first turn: no entries yet, just pick and send
    case matchingAndPicking  // must complete partner's last exercise, then pick your own
    case waitingForPartner   // already sent this turn, waiting
    case ended               // game over, show leaderboard
}

@Observable
class GameManager {
    var gameData: GameData
    var localParticipantID: String = ""
    var totalParticipants: Int = 2
    var isCompact: Bool = true
    var isFromMessageHistory: Bool = false

    // Local turn draft — not serialized, resets on each activation.
    var draftEntry: TurnEntry?
    var draftIsCompleted: Bool = false
    var pendingIsCompleted: Bool = false
    var isShowingExercisePicker: Bool = false

    var onSendGame: ((GameData) -> Void)?
    var onRequestExpanded: (() -> Void)?

    private static let persistenceKey = "uplifting_game_v2"

    init(gameData: GameData = GameData()) {
        self.gameData = gameData
    }

    // MARK: - Computed Turn State

    var turnPhase: TurnPhase {
        if gameData.status == .ended { return .ended }
        // Not yet set up (brief window before willBecomeActive fires)
        if localParticipantID.isEmpty { return .waitingForPartner }
        if gameData.lastSentBy == localParticipantID { return .waitingForPartner }
        if gameData.entries.isEmpty { return .pickingFirst }
        return .matchingAndPicking
    }

    // The last entry the local user still needs to complete (match partner's exercise).
    var pendingEntry: TurnEntry? {
        guard turnPhase == .matchingAndPicking else { return nil }
        return gameData.entries.last(where: { !$0.isCompleted(by: localParticipantID) })
    }

    var canSend: Bool {
        let pendingDone = pendingEntry == nil || pendingIsCompleted
        return pendingDone && draftIsCompleted
    }

    // MARK: - Turn Actions

    func selectExercise(_ exercise: Exercise) {
        draftEntry = TurnEntry(exercise: exercise, proposedBy: localParticipantID)
        draftIsCompleted = false
    }

    func addSetToDraft() {
        draftEntry?.sets.append(ExerciseSet())
    }

    func removeSetFromDraft(at index: Int) {
        guard (draftEntry?.sets.count ?? 0) > 1 else { return }
        draftEntry?.sets.remove(at: index)
    }

    func markDraftCompleted() {
        draftIsCompleted = true
        if canSend { sendTurn() }
    }

    func markPendingCompleted() {
        pendingIsCompleted = true
        if canSend { sendTurn() }
    }

    func sendTurn() {
        guard var draft = draftEntry, draftIsCompleted else { return }

        // Record that the local user completed the pending (partner's) exercise.
        if let pendingID = pendingEntry?.id,
           let idx = gameData.entries.firstIndex(where: { $0.id == pendingID }),
           !gameData.entries[idx].completedBy.contains(localParticipantID) {
            gameData.entries[idx].completedBy.append(localParticipantID)
        }

        // Proposer always auto-completes their own exercise.
        if !draft.completedBy.contains(localParticipantID) {
            draft.completedBy.append(localParticipantID)
        }

        if gameData.startedAt == nil {
            gameData.startedAt = Date().timeIntervalSince1970
        }

        gameData.entries.append(draft)
        gameData.lastSentBy = localParticipantID

        draftEntry = nil
        draftIsCompleted = false
        pendingIsCompleted = false

        sendGame()
    }

    func endGame() {
        gameData.status = .ended
        gameData.endedAt = Date().timeIntervalSince1970
        gameData.endedBy = localParticipantID
        gameData.lastSentBy = localParticipantID
        sendGame()
    }

    // MARK: - Persistence & Messaging

    func sendGame() {
        saveLocally()
        onSendGame?(gameData)
    }

    func requestExpanded() {
        onRequestExpanded?()
    }

    func saveLocally() {
        guard let data = try? JSONEncoder().encode(gameData) else { return }
        UserDefaults.standard.set(data, forKey: Self.persistenceKey)
    }

    static func loadLocally() -> GameData? {
        guard let data = UserDefaults.standard.data(forKey: persistenceKey),
              let gameData = try? JSONDecoder().decode(GameData.self, from: data) else {
            return nil
        }
        return gameData
    }

    // MARK: - Debug

    #if DEBUG
    private let debugPartnerID = "debug-partner-000"

    func simulatePartnerTurn() {
        guard gameData.status == .active,
              gameData.lastSentBy == localParticipantID else { return }

        // Partner completes the last exercise the local user sent.
        if !gameData.entries.isEmpty {
            let last = gameData.entries.count - 1
            if !gameData.entries[last].completedBy.contains(debugPartnerID) {
                gameData.entries[last].completedBy.append(debugPartnerID)
            }
        }

        // Partner picks a random exercise and self-completes it.
        guard let randomExercise = ExerciseLibrary.exercises.randomElement() else { return }
        var partnerEntry = TurnEntry(
            exercise: randomExercise,
            sets: [ExerciseSet(reps: 10, weight: 45), ExerciseSet(reps: 8, weight: 45)],
            proposedBy: debugPartnerID
        )
        partnerEntry.completedBy = [debugPartnerID]

        if gameData.startedAt == nil {
            gameData.startedAt = Date().timeIntervalSince1970
        }

        gameData.entries.append(partnerEntry)
        gameData.lastSentBy = debugPartnerID

        saveLocally()
    }
    #endif
}
