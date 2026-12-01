import SwiftUI
import UserNotifications

struct Recipe: Decodable, Identifiable {
    var id: String { title }
    let title: String
    let category: String
    let summary: String
    let ingredients: [String]
    let steps: [String]
}

@main
struct GatherAndFlame: App {
    init() {
        UNUserNotificationCenter.current().delegate = TimerAlerts.shared
    }

    var body: some Scene {
        WindowGroup {
            KitchenView()
                .tint(.orange)
        }
    }
}

final class TimerAlerts: NSObject, UNUserNotificationCenterDelegate {
    static let shared = TimerAlerts()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

struct KitchenView: View {
    private let recipes: [Recipe] = {
        guard let url = Bundle.main.url(forResource: "Recipes", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let recipes = try? JSONDecoder().decode([Recipe].self, from: data) else {
            return []
        }
        return recipes
    }()

    private var categories: [String] {
        Set(recipes.map(\.category)).sorted()
    }

    var body: some View {
        NavigationStack {
            List {
                NavigationLink {
                    KitchenTimer()
                } label: {
                    Label("Kitchen timer", systemImage: "timer")
                }
                if recipes.isEmpty {
                    Text("Recipes could not be loaded.")
                }
                ForEach(categories, id: \.self) { category in
                    Section(category) {
                        ForEach(recipes.filter { $0.category == category }) { recipe in
                            NavigationLink(recipe.title) {
                                RecipeView(recipe: recipe)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Gather & Flame")
        }
    }
}

struct RecipeView: View {
    let recipe: Recipe

    var body: some View {
        List {
            Text(recipe.title).font(.headline)
            Text(recipe.summary).foregroundStyle(.secondary)
            if !recipe.steps.isEmpty {
                NavigationLink("Start cooking") {
                    CookingSteps(steps: recipe.steps)
                }
            }
            Section("Ingredients") {
                ForEach(recipe.ingredients.indices, id: \.self) { index in
                    Text(recipe.ingredients[index])
                }
            }
        }
        .navigationTitle(recipe.category)
    }
}

struct CookingSteps: View {
    let steps: [String]
    @State private var index = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(steps[index])
                    .id(index)
                NavigationLink {
                    KitchenTimer()
                } label: {
                    Label("Kitchen timer", systemImage: "timer")
                }
                if index + 1 < steps.count {
                    Button("Next step") { index += 1 }
                }
                if index > 0 {
                    Button("Previous step") { index -= 1 }
                }
            }
        }
        .id(index)
        .navigationTitle("Step \(index + 1) of \(steps.count)")
    }
}

struct KitchenTimer: View {
    @AppStorage("timerEnd") private var timerEnd: Double = 0
    @State private var minutes = 15
    @State private var scheduling = false
    @State private var notice: String?
    private let notificationID = "gather-and-flame.timer"

    var body: some View {
        List {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = max(0, Int(ceil(timerEnd - context.date.timeIntervalSince1970)))
                if remaining > 0 {
                    Text(String(format: "%d:%02d", remaining / 60, remaining % 60))
                        .font(.title.monospacedDigit())
                        .accessibilityLabel("\(remaining / 60) minutes \(remaining % 60) seconds left")
                    Button("Cancel timer", role: .destructive, action: cancel)
                } else {
                    if timerEnd > 0 {
                        Label("Time’s up", systemImage: "bell")
                    }
                    Stepper("\(minutes) min", value: $minutes, in: 1...240)
                    Button("Start timer") {
                        Task { await start() }
                    }
                    .disabled(scheduling)
                }
            }
            if let notice {
                Text(notice).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Kitchen timer")
    }

    @MainActor
    private func start() async {
        guard !scheduling, timerEnd <= Date().timeIntervalSince1970 else { return }
        scheduling = true
        defer { scheduling = false }
        notice = nil
        let duration = TimeInterval(minutes * 60)
        let center = UNUserNotificationCenter.current()
        do {
            if try await center.requestAuthorization(options: [.alert, .sound]) {
                let content = UNMutableNotificationContent()
                content.title = "Gather & Flame"
                content.body = "Your \(minutes)-minute kitchen timer is up."
                content.sound = .default
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: duration, repeats: false)
                try await center.add(UNNotificationRequest(identifier: notificationID, content: content, trigger: trigger))
            } else {
                notice = "Enable notifications for timer alerts."
            }
        } catch {
            notice = "Timer alert unavailable. Check the countdown here."
        }
        timerEnd = Date().addingTimeInterval(duration).timeIntervalSince1970
    }

    private func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationID])
        timerEnd = 0
        notice = nil
    }
}
