import Foundation

final class InAppNotificationPollingScheduler {
    static let shared = InAppNotificationPollingScheduler()

    private let minInterval: TimeInterval = 5 * 60
    private let maxInterval: TimeInterval = 30 * 60
    private var currentInterval: TimeInterval
    private var timer: Timer?
    private var isPolling = false
    private var displayedNotificationIds: Set<String> = []
    private let lock = NSLock()

    private init() {
        currentInterval = minInterval
    }

    func start() {
        DispatchQueue.main.async {
            guard self.timer == nil else { return }
            self.scheduleNextPoll(after: 0)
        }
    }

    func stop() {
        DispatchQueue.main.async {
            self.timer?.invalidate()
            self.timer = nil
            self.currentInterval = self.minInterval
            self.isPolling = false
            self.lock.lock()
            self.displayedNotificationIds.removeAll()
            self.lock.unlock()
        }
    }

    private func scheduleNextPoll(after delay: TimeInterval) {
        timer?.invalidate()
        let interval = max(delay, 0.1)
        let timer = Timer(timeInterval: interval,
                          target: self,
                          selector: #selector(executePoll),
                          userInfo: nil,
                          repeats: false)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc
    private func executePoll() {
        guard !isPolling else {
            scheduleNextPoll(after: currentInterval)
            return
        }
        isPolling = true

        InAppNotificationAPI.shared.fetchNotifications { [weak self] notifications in
            guard let self else { return }
            let result = self.handleNotifications(notifications)
            self.adjustInterval(for: result)
            DispatchQueue.main.async {
                self.isPolling = false
                self.scheduleNextPoll(after: self.currentInterval)
            }
        }
    }

    private func handleNotifications(_ notifications: [InAppNotification]?) -> PollResult {
        guard let notifications = notifications else {
            return .failed
        }

        for notification in notifications {
            if shouldSkip(notification: notification) {
                continue
            }

            guard InAppNotificationManager.shared.shouldDisplay(notification) else {
                continue
            }

            markNotificationAsDisplayed(notification)
            DispatchQueue.main.async {
                InAppNotificationManager.shared.showNotification(notification)
            }
            return .displayed
        }

        return .noNewContent
    }

    private func adjustInterval(for result: PollResult) {
        switch result {
        case .displayed:
            currentInterval = minInterval
        case .noNewContent, .failed:
            let doubled = currentInterval * 2
            currentInterval = min(maxInterval, max(doubled, minInterval))
        }
    }

    private func shouldSkip(notification: InAppNotification) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return displayedNotificationIds.contains(notification.id)
    }

    private func markNotificationAsDisplayed(_ notification: InAppNotification) {
        lock.lock()
        displayedNotificationIds.insert(notification.id)
        if displayedNotificationIds.count > 100 {
            let overflow = displayedNotificationIds.count - 100
            for _ in 0..<overflow {
                displayedNotificationIds.removeFirst()
            }
        }
        lock.unlock()
    }
}

private enum PollResult {
    case displayed
    case noNewContent
    case failed
}
