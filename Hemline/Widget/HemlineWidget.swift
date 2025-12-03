import WidgetKit
import SwiftUI

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), frizzStatus: "Safe", icon: "sun.max.fill")
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        let entry = SimpleEntry(date: Date(), frizzStatus: "Critical", icon: "cloud.fog.fill")
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        // Fetch data from App Group
        let userDefaults = UserDefaults(suiteName: "group.com.hemline.app")
        let status = userDefaults?.string(forKey: "frizzStatus") ?? "Unknown"
        let icon = userDefaults?.string(forKey: "weatherIcon") ?? "questionmark"
        
        let entry = SimpleEntry(date: Date(), frizzStatus: status, icon: icon)

        // Refresh every hour
        let nextUpdateDate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdateDate))
        completion(timeline)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let frizzStatus: String
    let icon: String
}

struct HemlineWidgetEntryView : View {
    var entry: Provider.Entry

    var body: some View {
        ZStack {
            ContainerRelativeShape()
                .fill(LinearGradient(colors: [.black, .gray], startPoint: .top, endPoint: .bottom))
            
            VStack(spacing: 5) {
                HStack {
                    Image(systemName: "humidity.fill")
                        .font(.caption)
                        .foregroundColor(.white)
                    Text("HEMLINE")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white.opacity(0.8))
                }
                
                Spacer()
                
                Image(systemName: entry.icon)
                    .font(.largeTitle)
                    .foregroundColor(.white)
                
                Spacer()
                
                Text(entry.frizzStatus.uppercased())
                    .font(.custom("PlayfairDisplay-Bold", size: 16))
                    .foregroundColor(.white)
                    .minimumScaleFactor(0.8)
            }
            .padding()
        }
    }
}

struct HemlineWidget: Widget {
    let kind: String = "HemlineWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            HemlineWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Hemline Status")
        .description("Check your frizz risk at a glance.")
        .supportedFamilies([.systemSmall])
    }
}
