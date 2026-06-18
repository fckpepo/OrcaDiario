import Foundation

enum DateUtils {
    static let calendar = Calendar.current
    static let ptBR: Locale = Locale(identifier: "pt_BR")

    static let monthYearFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = ptBR
        df.dateFormat = "MMMM yyyy"
        return df
    }()

    static let shortDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = ptBR
        df.dateFormat = "dd/MM/yyyy"
        return df
    }()

    static let dayMonthFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = ptBR
        df.dateFormat = "dd 'de' MMM"
        return df
    }()

    /// "Hoje", "Ontem" ou "dd/MM"
    static func relativeDayString(for date: Date) -> String {
        if calendar.isDateInToday(date) { return "Hoje" }
        if calendar.isDateInYesterday(date) { return "Ontem" }
        return shortDateFormatter.string(from: date)
    }

    static func formattedMonthYear(_ date: Date) -> String {
        monthYearFormatter.string(from: date).capitalized
    }

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }
}
