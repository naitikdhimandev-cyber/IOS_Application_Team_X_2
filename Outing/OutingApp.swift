import SwiftUI
import SwiftData
import UserNotifications

class OutingAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        return true
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .badge])
    }
}

@main
struct OutingApp: App {
    @UIApplicationDelegateAdaptor(OutingAppDelegate.self) var appDelegate
    let container: ModelContainer
    @AppStorage("appearanceMode") private var appearanceMode = "System"
    
    private var resolvedColorScheme: ColorScheme? {
        switch appearanceMode {
        case "Dark": return .dark
        case "Light": return .light
        default: return nil  // System default
        }
    }
    
    init() {
        let schema = Schema([
            Outing.self,
            RSVP.self,
            VenueCandidate.self,
            ChatMessage.self,
            OutingMemory.self,
            Crew.self
        ])
        // A failed schema migration must never make the app unlaunchable. Real data lives on the server;
        // this local store is a cache, so falling back to a temporary in-memory store is safe.
        do {
            container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)])
        } catch {
            devLog("SwiftData store could not be opened, using in-memory store: \(error)")
            do {
                container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
            } catch {
                fatalError("SwiftData in-memory container failed: \(error)")
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(resolvedColorScheme)
        }
        .modelContainer(container)
    }
}
