import SwiftUI

struct CompactView: View {
    @Bindable var manager: GameManager

    var body: some View {
        switch manager.turnPhase {
        case .pickingFirst, .matchingAndPicking:
            activeCompact
        case .waitingForPartner:
            waitingCompact
        case .ended:
            endedCompact
        }
    }

    // MARK: - Active Turn (pick first OR match + pick)

    private var activeCompact: some View {
        ScrollView {
            VStack(spacing: 10) {
                if manager.gameData.startedAt != nil {
                    timerBar
                }

                // Step 1: Complete partner's exercise.
                if let pending = manager.pendingEntry {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Complete Their Move", systemImage: "person.fill.checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                        CompactPendingCard(
                            entry: pending,
                            isCompleted: manager.pendingIsCompleted,
                            onComplete: { manager.markPendingCompleted() }
                        )
                    }
                }

                // Step 2: Pick and complete your own exercise.
                if manager.pendingEntry == nil || manager.pendingIsCompleted {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Your Move", systemImage: "dumbbell.fill")
                            .font(.caption.bold())
                            .foregroundStyle(.red)

                        if manager.draftEntry != nil {
                            CompactDraftCard(manager: manager)

                            if !manager.draftIsCompleted {
                                Button { manager.markDraftCompleted() } label: {
                                    Label("I Did It — Mark Complete", systemImage: "checkmark.circle.fill")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(.red)
                                        .foregroundStyle(.white)
                                        .clipShape(.rect(cornerRadius: 12))
                                }
                            } else {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                    Text("\(manager.draftEntry!.exercise.name) — Done!")
                                        .font(.subheadline.bold()).foregroundStyle(.green)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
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
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(.red)
                                    .foregroundStyle(.white)
                                    .clipShape(.rect(cornerRadius: 12))
                            }
                        }
                    }
                }

            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .sheet(isPresented: $manager.isShowingExercisePicker) {
            ExercisePickerView { exercise in manager.selectExercise(exercise) }
        }
    }

    // MARK: - Waiting

    private var waitingCompact: some View {
        HStack(spacing: 12) {
            ProgressView().scaleEffect(0.8).tint(.blue)
            VStack(alignment: .leading, spacing: 2) {
                Text("Waiting for Partner")
                    .font(.headline)
                TimerLabel(startedAt: manager.gameData.startedAt)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button { manager.requestExpanded() } label: {
                Image(systemName: "chevron.up").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding()
        .buttonStyle(.plain)
    }

    // MARK: - Ended

    private var endedCompact: some View {
        Button { manager.requestExpanded() } label: {
            HStack(spacing: 12) {
                Image(systemName: "trophy.fill").font(.title2).foregroundStyle(.yellow)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Game Over!").font(.headline)
                    Text("Tap to see the leaderboard").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.up").font(.caption).foregroundStyle(.secondary)
            }
            .padding()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Timer Bar

    private var timerBar: some View {
        HStack {
            Image(systemName: "timer").font(.caption).foregroundStyle(.blue)
            TimerLabel(startedAt: manager.gameData.startedAt)
                .font(.caption.bold().monospacedDigit())
            Spacer()
            let count = manager.gameData.entries.count
            Text("\(count) move\(count == 1 ? "" : "s")")
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 8))
    }
}

// MARK: - Compact Pending Card

struct CompactPendingCard: View {
    let entry: TurnEntry
    let isCompleted: Bool
    let onComplete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(entry.exercise.name).font(.subheadline.bold())
                Spacer()
                Text(setsLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
        .padding(10)
        .background(isCompleted ? Color.green.opacity(0.06) : Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isCompleted ? Color.green.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
        .animation(.easeInOut(duration: 0.2), value: isCompleted)
    }

    private var setsLabel: String {
        let count = entry.sets.count
        guard let first = entry.sets.first else { return "\(count) sets" }
        let w = first.weight > 0 ? " @ \(Int(first.weight))lbs" : ""
        return "\(count)×\(first.reps)\(w)"
    }
}

// MARK: - Compact Draft Card (stepper-based, no keyboard)

struct CompactDraftCard: View {
    @Bindable var manager: GameManager

    private var setsCount: Int { manager.draftEntry?.sets.count ?? 1 }
    private var reps: Int { manager.draftEntry?.sets.first?.reps ?? 10 }
    private var weight: Double { manager.draftEntry?.sets.first?.weight ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(manager.draftEntry?.exercise.name ?? "")
                    .font(.subheadline.bold())
                Spacer()
                Text(manager.draftEntry?.exercise.muscleGroup.displayName ?? "")
                    .font(.caption.bold())
                    .foregroundStyle(.red)
            }

            Divider()

            HStack(spacing: 0) {
                stepperColumn(
                    value: "\(setsCount)",
                    label: "Sets",
                    stepper: Stepper("", value: Binding(
                        get: { setsCount },
                        set: { adjustSets(to: $0) }
                    ), in: 1...6)
                )

                Divider().frame(height: 52)

                stepperColumn(
                    value: "\(reps)",
                    label: "Reps",
                    stepper: Stepper("", value: Binding(
                        get: { reps },
                        set: { setAllReps($0) }
                    ), in: 1...50)
                )

                Divider().frame(height: 52)

                stepperColumn(
                    value: weight == 0 ? "BW" : "\(Int(weight))",
                    label: "Lbs",
                    stepper: Stepper("", value: Binding(
                        get: { weight },
                        set: { setAllWeight($0) }
                    ), in: 0...500, step: 5)
                )
            }
        }
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 10))
    }

    private func stepperColumn<S: View>(value: String, label: String, stepper: S) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.title3.bold()).padding(.bottom, 2)
            stepper.labelsHidden().scaleEffect(0.8)
            Text(label).font(.caption2).foregroundStyle(.secondary).padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
    }

    private func adjustSets(to count: Int) {
        guard manager.draftEntry != nil else { return }
        let current = manager.draftEntry!.sets.count
        if count > current {
            for _ in 0..<(count - current) {
                let r = manager.draftEntry!.sets.first?.reps ?? 10
                let w = manager.draftEntry!.sets.first?.weight ?? 0
                manager.draftEntry!.sets.append(ExerciseSet(reps: r, weight: w))
            }
        } else if count < current {
            manager.draftEntry!.sets = Array(manager.draftEntry!.sets.prefix(count))
        }
    }

    private func setAllReps(_ r: Int) {
        guard manager.draftEntry != nil else { return }
        for i in manager.draftEntry!.sets.indices { manager.draftEntry!.sets[i].reps = r }
    }

    private func setAllWeight(_ w: Double) {
        guard manager.draftEntry != nil else { return }
        for i in manager.draftEntry!.sets.indices { manager.draftEntry!.sets[i].weight = w }
    }
}
