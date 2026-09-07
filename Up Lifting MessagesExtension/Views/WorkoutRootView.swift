import SwiftUI

// MARK: - Root

struct WorkoutRootView: View {
    @Bindable var manager: GameManager

    var body: some View {
        NavigationStack {
            Group {
                switch manager.turnPhase {
                case .pickingFirst:
                    PickingFirstView(manager: manager)
                case .matchingAndPicking:
                    MatchAndPickView(manager: manager)
                case .waitingForPartner:
                    WaitingView(manager: manager)
                case .ended:
                    LeaderboardView(manager: manager)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            #if DEBUG
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Button { manager.simulatePartnerTurn() } label: {
                        Text("Up Lifting").font(.headline)
                    }
                    .buttonStyle(.plain)
                }
            }
            #else
            .navigationTitle("Up Lifting")
            #endif
        }
        .tint(.red)
    }
}

// MARK: - Phase: Pick First Exercise

struct PickingFirstView: View {
    @Bindable var manager: GameManager

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(.red)
                    Text("Your First Move")
                        .font(.title2.bold())
                    Text("Pick an exercise, do it, then send.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top)

                if manager.draftEntry != nil {
                    ExerciseSetupCard(manager: manager)

                    if !manager.draftIsCompleted {
                        Button { manager.markDraftCompleted() } label: {
                            Label("I Did It — Mark Complete", systemImage: "checkmark.circle.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(.red)
                                .foregroundStyle(.white)
                                .clipShape(.rect(cornerRadius: 14))
                        }
                    } else {
                        completedBadge(name: manager.draftEntry!.exercise.name)
                    }

                    if !manager.draftIsCompleted {
                        Button {
                            manager.draftEntry = nil
                            manager.isShowingExercisePicker = true
                        } label: {
                            Text("Change Exercise")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Button { manager.isShowingExercisePicker = true } label: {
                        Label("Choose Exercise", systemImage: "plus.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.red)
                            .foregroundStyle(.white)
                            .clipShape(.rect(cornerRadius: 14))
                    }
                }

            }
            .padding()
        }
        .sheet(isPresented: $manager.isShowingExercisePicker) {
            ExercisePickerView { exercise in
                manager.selectExercise(exercise)
            }
        }
    }
}

// MARK: - Phase: Match + Pick

struct MatchAndPickView: View {
    @Bindable var manager: GameManager

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                timerBar

                // Step 1: Complete partner's exercise.
                if let pending = manager.pendingEntry {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Complete Your Partner's Move", systemImage: "person.fill.checkmark")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)

                        PendingEntryCard(
                            entry: pending,
                            isCompleted: manager.pendingIsCompleted,
                            onComplete: { manager.markPendingCompleted() }
                        )
                    }
                }

                // Step 2: Pick your own (appears after partner's step is done).
                if manager.pendingEntry == nil || manager.pendingIsCompleted {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Your Move", systemImage: "dumbbell.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.red)

                        if manager.draftEntry != nil {
                            ExerciseSetupCard(manager: manager)

                            if !manager.draftIsCompleted {
                                Button { manager.markDraftCompleted() } label: {
                                    Label("I Did It — Mark Complete", systemImage: "checkmark.circle.fill")
                                        .font(.headline)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(.red)
                                        .foregroundStyle(.white)
                                        .clipShape(.rect(cornerRadius: 14))
                                }
                            } else {
                                completedBadge(name: manager.draftEntry!.exercise.name)
                            }

                            if !manager.draftIsCompleted {
                                Button {
                                    manager.draftEntry = nil
                                    manager.isShowingExercisePicker = true
                                } label: {
                                    Text("Change Exercise")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        } else {
                            Button { manager.isShowingExercisePicker = true } label: {
                                Label("Choose Exercise", systemImage: "plus.circle.fill")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(.red)
                                    .foregroundStyle(.white)
                                    .clipShape(.rect(cornerRadius: 14))
                            }
                        }
                    }
                }

                Divider().padding(.vertical, 4)

                Button(role: .destructive) { manager.endGame() } label: {
                    Label("End Game", systemImage: "flag.checkered")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .sheet(isPresented: $manager.isShowingExercisePicker) {
            ExercisePickerView { exercise in
                manager.selectExercise(exercise)
            }
        }
    }

    private var timerBar: some View {
        HStack {
            Image(systemName: "timer")
                .foregroundStyle(.blue)
            TimerLabel(startedAt: manager.gameData.startedAt)
                .font(.subheadline.bold().monospacedDigit())
            Spacer()
            Text("\(manager.gameData.entries.count) move\(manager.gameData.entries.count == 1 ? "" : "s")")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 12))
    }
}

// MARK: - Phase: Waiting for Partner

struct WaitingView: View {
    @Bindable var manager: GameManager
    @State private var showEndConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Big timer
                VStack(spacing: 4) {
                    Text("Time Elapsed")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    TimerLabel(startedAt: manager.gameData.startedAt)
                        .font(.system(size: 48, weight: .bold, design: .monospaced))
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(.regularMaterial)
                .clipShape(.rect(cornerRadius: 16))

                HStack(spacing: 8) {
                    ProgressView().scaleEffect(0.8).tint(.blue)
                    Text("Waiting for your partner…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !manager.gameData.entries.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Moves So Far")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)

                        ForEach(manager.gameData.entries.reversed()) { entry in
                            EntryHistoryRow(entry: entry, localParticipantID: manager.localParticipantID)
                        }
                    }
                }

                Divider().padding(.vertical, 4)

                Button(role: .destructive) {
                    showEndConfirm = true
                } label: {
                    Label("End Game", systemImage: "flag.checkered")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.ultraThinMaterial)
                        .foregroundStyle(.red)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            .padding()
        }
        .confirmationDialog("End the game?", isPresented: $showEndConfirm, titleVisibility: .visible) {
            Button("End Game", role: .destructive) { manager.endGame() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This ends the session for both players and shows the final leaderboard.")
        }
    }
}

// MARK: - Phase: Leaderboard

struct LeaderboardView: View {
    var manager: GameManager

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer(minLength: 16)

                Image(systemName: "trophy.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.yellow)

                Text("Game Over!")
                    .font(.title.bold())

                if let elapsed = finalElapsed {
                    Text("Total time: \(formatTime(elapsed))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                scoreCard

                if !manager.gameData.entries.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Full Session")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)

                        ForEach(manager.gameData.entries) { entry in
                            EntryHistoryRow(entry: entry, localParticipantID: manager.localParticipantID)
                        }
                    }
                }

                Spacer(minLength: 16)
            }
            .padding()
        }
    }

    private var scoreCard: some View {
        let localWeight = manager.gameData.totalWeightLifted(for: manager.localParticipantID)
        let pid = partnerID
        let partnerWeight = pid.isEmpty ? 0 : manager.gameData.totalWeightLifted(for: pid)

        return VStack(spacing: 0) {
            ScoreRow(
                label: "You",
                weight: localWeight,
                isWinner: localWeight > partnerWeight,
                color: .blue
            )
            Divider()
            ScoreRow(
                label: "Partner",
                weight: partnerWeight,
                isWinner: partnerWeight > localWeight,
                color: .orange
            )
            if localWeight == partnerWeight && localWeight > 0 {
                Divider()
                Text("It's a tie!")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 16))
    }

    private var partnerID: String {
        var ids = Set<String>()
        for entry in manager.gameData.entries {
            ids.formUnion(entry.completedBy)
            ids.insert(entry.proposedBy)
        }
        ids.remove(manager.localParticipantID)
        return ids.first ?? ""
    }

    private var finalElapsed: TimeInterval? {
        guard let start = manager.gameData.startedAt else { return nil }
        let end = manager.gameData.endedAt ?? Date().timeIntervalSince1970
        return end - start
    }

    private func formatTime(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%d:%02d", m, s)
    }
}

// MARK: - Shared Sub-Views

/// Runs a live clock from a stored unix timestamp.
struct TimerLabel: View {
    let startedAt: TimeInterval?
    @State private var elapsed: TimeInterval = 0

    var body: some View {
        Text(formatted)
            .onAppear {
                guard let start = startedAt else { return }
                elapsed = max(0, Date().timeIntervalSince1970 - start)
            }
            .task(id: startedAt) {
                guard let start = startedAt else { return }
                while !Task.isCancelled {
                    elapsed = max(0, Date().timeIntervalSince1970 - start)
                    try? await Task.sleep(for: .seconds(1))
                }
            }
    }

    private var formatted: String {
        let m = Int(elapsed) / 60
        let s = Int(elapsed) % 60
        return String(format: "%d:%02d", m, s)
    }
}

/// Read-only card for the partner's exercise the local user must match.
struct PendingEntryCard: View {
    let entry: TurnEntry
    let isCompleted: Bool
    let onComplete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.exercise.name)
                        .font(.headline)
                    Text(entry.exercise.equipment.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(entry.exercise.muscleGroup.displayName)
                    .font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.orange.opacity(0.15))
                    .foregroundStyle(.orange)
                    .clipShape(.capsule)
            }

            Divider()

            ForEach(Array(entry.sets.enumerated()), id: \.element.id) { index, set in
                HStack {
                    Text("Set \(index + 1)")
                        .font(.subheadline.bold())
                        .frame(width: 52, alignment: .leading)
                    Text("\(set.reps) reps")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .center)
                    if set.weight > 0 {
                        Text("\(Int(set.weight)) lbs")
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .center)
                    } else {
                        Text("Bodyweight")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
            }

            if !isCompleted {
                Button(action: onComplete) {
                    Label("I Did It — Mark Complete", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(.orange)
                        .foregroundStyle(.white)
                        .clipShape(.rect(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("Completed!").font(.subheadline.bold()).foregroundStyle(.green)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(isCompleted ? Color.green.opacity(0.06) : Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(isCompleted ? Color.green.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
        .animation(.easeInOut(duration: 0.2), value: isCompleted)
    }
}

/// Editable card for configuring and completing the local user's draft exercise.
struct ExerciseSetupCard: View {
    @Bindable var manager: GameManager

    var body: some View {
        guard let entry = manager.draftEntry else { return AnyView(EmptyView()) }
        return AnyView(card(entry: entry))
    }

    private func card(entry: TurnEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.exercise.name)
                        .font(.headline)
                    Text(entry.exercise.equipment.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(entry.exercise.muscleGroup.displayName)
                    .font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.red.opacity(0.15))
                    .foregroundStyle(.red)
                    .clipShape(.capsule)
            }

            Divider()

            HStack(spacing: 12) {
                Text("SET").frame(width: 40, alignment: .leading)
                Text("REPS").frame(maxWidth: .infinity, alignment: .center)
                Text("LBS").frame(maxWidth: .infinity, alignment: .center)
                if entry.sets.count > 1 { Spacer().frame(width: 28) }
            }
            .font(.caption2.bold())
            .foregroundStyle(.tertiary)

            ForEach(Array(entry.sets.enumerated()), id: \.element.id) { index, _ in
                HStack(spacing: 12) {
                    Text("\(index + 1)")
                        .font(.subheadline.bold())
                        .frame(width: 40, alignment: .leading)

                    TextField("10", value: Binding(
                        get: { manager.draftEntry?.sets[index].reps ?? 10 },
                        set: { manager.draftEntry?.sets[index].reps = $0 }
                    ), format: .number)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                    TextField("0", value: Binding(
                        get: { manager.draftEntry?.sets[index].weight ?? 0 },
                        set: { manager.draftEntry?.sets[index].weight = $0 }
                    ), format: .number)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                    if entry.sets.count > 1 {
                        Button(role: .destructive) {
                            manager.removeSetFromDraft(at: index)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundStyle(.red.opacity(0.6))
                        }
                        .frame(width: 28)
                    }
                }
            }

            Button { manager.addSetToDraft() } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                    Text("Add Set")
                }
                .font(.caption.bold())
                .foregroundStyle(.red)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 12))
    }
}

/// Single row in the history list, showing who proposed and how many completed.
struct EntryHistoryRow: View {
    let entry: TurnEntry
    let localParticipantID: String

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.exercise.name)
                    .font(.subheadline.bold())
                Text(setsDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(entry.proposedBy == localParticipantID ? "You" : "Partner")
                    .font(.caption.bold())
                    .foregroundStyle(entry.proposedBy == localParticipantID ? .blue : .orange)
                Text("\(entry.completedBy.count) completed")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 10))
    }

    private var setsDescription: String {
        let count = entry.sets.count
        guard let first = entry.sets.first else { return "\(count) set\(count == 1 ? "" : "s")" }
        let weightPart = first.weight > 0 ? " · \(Int(first.weight)) lbs" : ""
        return "\(count) set\(count == 1 ? "" : "s") · \(first.reps) reps\(weightPart)"
    }
}

/// Leaderboard score row.
struct ScoreRow: View {
    let label: String
    let weight: Double
    let isWinner: Bool
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            if isWinner {
                Image(systemName: "crown.fill")
                    .foregroundStyle(.yellow)
            } else {
                Spacer().frame(width: 20)
            }
            Text(label)
                .font(.headline)
                .foregroundStyle(color)
            Spacer()
            Text("\(Int(weight)) lbs lifted")
                .font(.headline.bold())
        }
        .padding(.vertical, 10)
    }
}

// MARK: - Shared helpers

private func completedBadge(name: String) -> some View {
    HStack(spacing: 8) {
        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        Text("\(name) — Done!").font(.headline).foregroundStyle(.green)
    }
    .frame(maxWidth: .infinity)
    .padding()
    .background(Color.green.opacity(0.08))
    .clipShape(.rect(cornerRadius: 14))
    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.green.opacity(0.4), lineWidth: 1.5))
}
