import Foundation

/// "20:05 · 2:05:39"; adds the day when the sidebar section does not already say it.
func recordingSubtitle(_ recording: Recording) -> String {
    let calendar = Calendar.current
    let isRecent = calendar.isDateInToday(recording.createdAt) || calendar.isDateInYesterday(recording.createdAt)
    let created = recording.createdAt.formatted(
        date: isRecent ? .omitted : .numeric, time: .shortened)
    return "\(created) · \(formatTime(recording.duration))"
}
