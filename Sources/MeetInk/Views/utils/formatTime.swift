func formatTime(_ seconds: Double) -> String {
    let duration = Duration.seconds(seconds)
    return duration.formatted(seconds < 3600 ? .time(pattern: .minuteSecond) : .time(pattern: .hourMinuteSecond))
}
