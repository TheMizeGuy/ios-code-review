import SwiftUI
import WidgetKit

@main
struct ReadingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "reading", provider: Provider()) { ReadingWidgetView(entry: $0) }
            .configurationDisplayName("Reading")
            .description("The book you are reading.")
            .supportedFamilies([.systemSmall])
    }
}

struct ReadingEntry: TimelineEntry {
    let date: Date
    let now: ReadingNow?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ReadingEntry {
        ReadingEntry(date: .now, now: ReadingNow(title: "Emma", percent: 40))
    }

    func getSnapshot(in context: Context, completion: @escaping (ReadingEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingEntry>) -> Void) {
        completion(Timeline(entries: [entry()], policy: .never))
    }

    private func entry() -> ReadingEntry { ReadingEntry(date: .now, now: ReadingNow.read()) }
}

struct ReadingWidgetView: View {
    let entry: ReadingEntry

    var body: some View {
        VStack(alignment: .leading) {
            if let now = entry.now {
                Text(now.title).font(.headline).lineLimit(3)
                Spacer()
                ProgressView(value: Double(now.percent), total: 100) {
                    Text(now.percent, format: .percent)
                }
            } else {
                Text("Nothing open").font(.headline)
                Spacer()
                Text("Open a book in the app.").font(.caption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(.background, for: .widget)
    }
}
