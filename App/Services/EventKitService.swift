import EventKit
import Foundation

final class EventKitService {
    private let store = EKEventStore()

    func writeReminder(for card: ActionCard, completion: @escaping (Result<Void, Error>) -> Void) {
        guard card.status == .confirmed else {
            completion(.failure(NSError(
                domain: "SchoolRelay.EventKit",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "未确认的行动卡不能写入提醒事项。"]
            )))
            return
        }
        store.requestAccess(to: .reminder) { [weak self] granted, error in
            guard let self else { return }
            if let error { return DispatchQueue.main.async { completion(.failure(error)) } }
            guard granted else {
                return DispatchQueue.main.async {
                    completion(.failure(NSError(
                        domain: "SchoolRelay.EventKit",
                        code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "没有提醒事项权限。"]
                    )))
                }
            }
            let reminder = EKReminder(eventStore: self.store)
            reminder.title = card.title
            reminder.notes = "孩子：\(card.childName)\n责任人：\(card.assignee)\n由校讯接力在确认后创建"
            reminder.calendar = self.store.defaultCalendarForNewReminders()
            if let dueDate = card.dueDate {
                reminder.dueDateComponents = Calendar.current.dateComponents(
                    [.year, .month, .day, .hour, .minute],
                    from: dueDate
                )
            }
            do {
                try self.store.save(reminder, commit: true)
                DispatchQueue.main.async { completion(.success(())) }
            } catch {
                DispatchQueue.main.async { completion(.failure(error)) }
            }
        }
    }

    func writeCalendarEvent(for card: ActionCard, completion: @escaping (Result<Void, Error>) -> Void) {
        guard card.status == .confirmed, let dueDate = card.dueDate else {
            completion(.failure(NSError(
                domain: "SchoolRelay.EventKit",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: "请先确认行动卡并设置日期。"]
            )))
            return
        }
        store.requestAccess(to: .event) { [weak self] granted, error in
            guard let self else { return }
            if let error { return DispatchQueue.main.async { completion(.failure(error)) } }
            guard granted else {
                return DispatchQueue.main.async {
                    completion(.failure(NSError(
                        domain: "SchoolRelay.EventKit",
                        code: 4,
                        userInfo: [NSLocalizedDescriptionKey: "没有日历权限。"]
                    )))
                }
            }
            let event = EKEvent(eventStore: self.store)
            event.title = card.title
            event.startDate = dueDate
            event.endDate = dueDate.addingTimeInterval(30 * 60)
            event.calendar = self.store.defaultCalendarForNewEvents
            event.notes = "孩子：\(card.childName)｜责任人：\(card.assignee)｜确认后写入"
            do {
                try self.store.save(event, span: .thisEvent, commit: true)
                DispatchQueue.main.async { completion(.success(())) }
            } catch {
                DispatchQueue.main.async { completion(.failure(error)) }
            }
        }
    }
}
