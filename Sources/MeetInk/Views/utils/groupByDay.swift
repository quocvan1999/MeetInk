import Foundation

/// Sidebar sections for recordings already sorted newest first.
func groupByDay(_ recordings: [Recording]) -> [(title: String, recordings: [Recording])] {
    let calendar = Calendar.current
    let weekAgo = calendar.date(byAdding: .day, value: -7, to: .now)!
    var groups: [(title: String, recordings: [Recording])] = []
    for recording in recordings {
        let date = recording.createdAt
        let title = if calendar.isDateInToday(date) {
            "Hôm nay"
        } else if calendar.isDateInYesterday(date) {
            "Hôm qua"
        } else if date > weekAgo {
            "7 ngày qua"
        } else {
            "Cũ hơn"
        }
        if groups.last?.title == title {
            groups[groups.count - 1].recordings.append(recording)
        } else {
            groups.append((title, [recording]))
        }
    }
    return groups
}
