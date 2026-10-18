// Home-screen widget (1.1): today's board and the streak, in the game's calm colours. Data comes from the app
// through the shared App Group (home_widget). Tapping opens the game. Refreshes at midnight for a new day.
import SwiftUI
import WidgetKit

private let group = "group.dev.badral.endlessmahjong"
private let sage = Color(red: 0x4F / 255, green: 0x7F / 255, blue: 0x6A / 255)
private let paper = Color(red: 0xF6 / 255, green: 0xF2 / 255, blue: 0xEA / 255)
private let ink = Color(red: 0x1F / 255, green: 0x23 / 255, blue: 0x28 / 255)

struct BoardEntry: TimelineEntry {
  let date: Date
  let streak: Int
  let doneToday: Bool
}

struct Provider: TimelineProvider {
  func read(_ date: Date) -> BoardEntry {
    let d = UserDefaults(suiteName: group)
    let doneDay = d?.string(forKey: "doneDay") ?? ""
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX"); f.calendar = Calendar(identifier: .gregorian); f.timeZone = .current
    f.dateFormat = "yyyy-MM-dd" // the same key the app writes
    return BoardEntry(date: date, streak: d?.integer(forKey: "streak") ?? 0, doneToday: doneDay == f.string(from: date))
  }
  func placeholder(in context: Context) -> BoardEntry { BoardEntry(date: Date(), streak: 4, doneToday: false) }
  func getSnapshot(in context: Context, completion: @escaping (BoardEntry) -> Void) { completion(read(Date())) }
  func getTimeline(in context: Context, completion: @escaping (Timeline<BoardEntry>) -> Void) {
    let now = Date()
    let midnight = Calendar.current.startOfDay(for: now.addingTimeInterval(86_400))
    completion(Timeline(entries: [read(now), read(midnight)], policy: .after(midnight)))
  }
}

struct TodayBoardView: View {
  let entry: BoardEntry
  @Environment(\.widgetFamily) var family

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 6) {
        Image(systemName: entry.doneToday ? "checkmark.circle.fill" : "sun.max.fill").foregroundColor(sage)
        Text(entry.doneToday ? "Done today" : "Today's board").font(.system(size: 17, weight: .bold)).foregroundColor(ink)
      }
      Text(entry.doneToday ? "Come back tomorrow for a new one." : "A fresh board is ready.")
        .font(.system(size: 15)).foregroundColor(ink.opacity(0.8)).lineLimit(2)
      Spacer(minLength: 0)
      if entry.streak >= 2 {
        Text("\(entry.streak) days in a row").font(.system(size: 16, weight: .bold)).foregroundColor(sage)
      } else {
        Text("Big tiles. No timer.").font(.system(size: 15, weight: .semibold)).foregroundColor(sage)
      }
    }
    .padding(family == .systemSmall ? 2 : 6)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .widgetBackground(paper)
    .widgetURL(URL(string: "endlessmahjong://daily?homeWidget")) // opens today's board (LaunchActions)
  }
}

extension View {
  @ViewBuilder func widgetBackground(_ color: Color) -> some View {
    if #available(iOS 17.0, *) { containerBackground(color, for: .widget) } else { background(color) }
  }
}

@main
struct TodayBoardWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "TodayBoardWidget", provider: Provider()) { TodayBoardView(entry: $0) }
      .configurationDisplayName("Today's board")
      .description("Your daily board and your streak.")
      .supportedFamilies([.systemSmall, .systemMedium])
  }
}
