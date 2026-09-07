import UIKit
import Messages
import SwiftUI

class MessagesViewController: MSMessagesAppViewController {

    private var gameManager = GameManager()

    override func viewDidLoad() {
        super.viewDidLoad()
        let hc = UIHostingController(rootView: RootContainerView(manager: gameManager))
        addChild(hc)
        hc.view.translatesAutoresizingMaskIntoConstraints = false
        hc.view.backgroundColor = .clear
        view.addSubview(hc.view)
        NSLayoutConstraint.activate([
            hc.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hc.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hc.view.topAnchor.constraint(equalTo: view.topAnchor),
            hc.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        hc.didMove(toParent: self)
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)

        gameManager.localParticipantID = conversation.localParticipantIdentifier.uuidString
        gameManager.totalParticipants = conversation.remoteParticipantIdentifiers.count + 1

        if let message = conversation.selectedMessage, let url = message.url {
            // Tapped a message bubble — that message is the source of truth.
            let decoded = GameData.decode(from: url) ?? GameData()
            gameManager.gameData = decoded
            gameManager.isFromMessageHistory = decoded.status == .ended
            gameManager.saveLocally()
        } else if let saved = GameManager.loadLocally(), saved.status == .active {
            // Reopened from the compact bar mid-game — restore last known state.
            gameManager.gameData = saved
            gameManager.isFromMessageHistory = false
        } else {
            // No active game — fresh start.
            gameManager.gameData = GameData()
            gameManager.isFromMessageHistory = false
        }

        // Always reset draft on activation; the user starts their turn fresh.
        gameManager.draftEntry = nil
        gameManager.draftIsCompleted = false
        gameManager.pendingIsCompleted = false

        gameManager.isCompact = (presentationStyle == .compact)

        gameManager.onSendGame = { [weak self] data in
            self?.sendGame(data, conversation: conversation)
        }
        gameManager.onRequestExpanded = { [weak self] in
            self?.requestPresentationStyle(.expanded)
        }
    }

    override func didReceive(_ message: MSMessage, conversation: MSConversation) {
        super.didReceive(message, conversation: conversation)
        if let url = message.url, let data = GameData.decode(from: url) {
            gameManager.gameData = data
            gameManager.saveLocally()
        }
    }

    override func willTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.willTransition(to: presentationStyle)
        gameManager.isCompact = (presentationStyle == .compact)
    }

    // MARK: - Message Sending

    private func sendGame(_ data: GameData, conversation: MSConversation) {
        guard let url = data.encode() else { return }

        let session = conversation.selectedMessage?.session ?? MSSession()
        let message = MSMessage(session: session)
        message.url = url

        let layout = MSMessageTemplateLayout()
        layout.image = createGameImage(for: data)

        if data.status == .ended {
            layout.caption = "Game Over!"
            layout.subcaption = "\(data.entries.count) exercises total"
        } else {
            layout.caption = data.entries.last?.exercise.name ?? "Up Lifting"
            layout.subcaption = "Your turn! 💪"
            layout.trailingCaption = "\(data.entries.count) done"
        }
        layout.trailingSubcaption = "Up Lifting"
        message.layout = layout

        conversation.send(message) { error in
            if let error { print("Failed to send message: \(error)") }
        }

        requestPresentationStyle(.compact)
    }

    private func createGameImage(for data: GameData) -> UIImage {
        let size = CGSize(width: 300, height: 300)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let colors: [CGColor] = data.status == .ended
                ? [UIColor.systemGreen.cgColor, UIColor.systemTeal.cgColor]
                : [UIColor.systemRed.cgColor, UIColor(red: 0.75, green: 0.1, blue: 0.15, alpha: 1).cgColor]

            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors as CFArray,
                locations: [0, 1]
            ) {
                context.cgContext.drawLinearGradient(
                    gradient,
                    start: .zero,
                    end: CGPoint(x: size.width, y: size.height),
                    options: []
                )
            }

            let iconName = data.status == .ended ? "trophy.fill" : "dumbbell.fill"
            let config = UIImage.SymbolConfiguration(pointSize: 64, weight: .bold)
            if let icon = UIImage(systemName: iconName, withConfiguration: config)?
                .withTintColor(.white, renderingMode: .alwaysOriginal) {
                let iconRect = CGRect(
                    x: (size.width - icon.size.width) / 2,
                    y: (size.height - icon.size.height) / 2 - 20,
                    width: icon.size.width,
                    height: icon.size.height
                )
                icon.draw(in: iconRect)
            }

            let label = data.status == .ended ? "Game Over!" : "\(data.entries.count) moves"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: UIColor.white,
            ]
            let textSize = label.size(withAttributes: attrs)
            label.draw(
                at: CGPoint(x: (size.width - textSize.width) / 2, y: size.height / 2 + 30),
                withAttributes: attrs
            )
        }
    }
}

private struct RootContainerView: View {
    @Bindable var manager: GameManager

    var body: some View {
        if manager.isCompact {
            CompactView(manager: manager)
        } else {
            WorkoutRootView(manager: manager)
        }
    }
}
