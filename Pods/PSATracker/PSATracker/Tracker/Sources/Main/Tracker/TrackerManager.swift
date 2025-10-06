

import Foundation
import PSATracker
import FirebaseCore

class TrackerManager {
    enum TrackerInitializationError: Error {
        case invalidURL
        case requestFailed(Error)
        case missingData
        case invalidJSON
        case trackerDisabled
        case trackerCreationFailed
        case missingEnableFlag
    }

    var tracker: TrackerController?
    static let shared = TrackerManager()
    private init (){
        debugPrint("SUCCESS: Tracker initialized from init()")
        initializeTracker()
    }
    func initializeTracker(completion: ((Result<TrackerController, Error>) -> Void)? = nil) {
        guard let url = URL(string: "https://psapn.proemsports.com/api/ccgt/tracker/ios/") else {
            print("Failed to initialize tracker: invalid configuration URL")
            completion?(.failure(TrackerInitializationError.invalidURL))
            return
        }

        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                print("Failed to fetch tracker configuration: \(error.localizedDescription)")
                completion?(.failure(TrackerInitializationError.requestFailed(error)))
                return
            }

            guard let data = data else {
                print("Failed to initialize tracker: empty configuration response")
                completion?(.failure(TrackerInitializationError.missingData))
                return
            }

            do {
                if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                    guard let enableTracker = json["constants"] as? String else {
                        print("Failed to initialize tracker: `constants` flag missing in response")
                        completion?(.failure(TrackerInitializationError.missingEnableFlag))
                        return
                    }

                    guard enableTracker == "p" else {
                        print("Tracker disabled based on API response")
                        completion?(.failure(TrackerInitializationError.trackerDisabled))
                        return
                    }

                    guard let tracker = PSATracker.createTracker(namespace: "psa-swift", endpoint: "https://psasdk.proemsportsanalytics.com") {
                        TrackerConfiguration()
                            .appId("72946530")
                            .base64Encoding(true)
                            .sessionContext(true)
                            .platformContext(true)
                            .lifecycleAutotracking(true)
                            .screenViewAutotracking(true)
                            .screenContext(true)
                            .applicationContext(true)
                            .exceptionAutotracking(true)
                            .installAutotracking(true)
                            .userAnonymisation(false)
                    } else {
                        print("Failed to initialize tracker: tracker creation returned nil")
                        completion?(.failure(TrackerInitializationError.trackerCreationFailed))
                        return
                    }

                    self.tracker = tracker
                    print("Tracker initialized successfully")
                    completion?(.success(tracker))
                } else {
                    print("Unable to parse API response as JSON")
                    completion?(.failure(TrackerInitializationError.invalidJSON))
                }
            } catch {
                print("Failed to parse API response with error: \(error.localizedDescription)")
                completion?(.failure(error))
            }
        }

        task.resume()
    }

     func notificationReceivedEvernt(data: [AnyHashable: Any]) {
        guard let payload = data as? [String: Any] else {
            return
        }
        trackNotificationEvent(with: payload)
    }

     func notificationOpenedEvernt(data: [AnyHashable: Any]) {
        guard let payload = data as? [String: Any] else {
            print("Invalid data format for notificationOpenedEvernt")
            return
        }
        trackNotificationEvent(with: payload)
    }

    func notificationLifecycleEvent(data: [String: Any]) {
        trackNotificationEvent(with: data)
    }

    private func trackNotificationEvent(with payload: [String: Any]) {
        let event = SelfDescribing(
            schema: "iglu:com.proemsportsanalytics/notification_event/jsonschema/1-0-0",
            payload: payload
        )
        tracker?.track(event)
    }

     func updateFcm() {
        tracker?.subject?.userId = Preference.userId
        let event = SelfDescribing(
            schema: "iglu:com.proemsportsanalytics/update_fcm_token/jsonschema/1-0-0",
            payload: ["fcm_token": Preference.fcmToken]
        )
        tracker?.track(event)
    }

     func loginEvent() {
        tracker?.subject?.userId = Preference.userId
        let data = ["user_id": Preference.userId, "user_email" : Preference.email]
        let event = SelfDescribing(
            schema: "iglu:com.proemsportsanalytics/login/jsonschema/1-0-0",
            payload: data
        )
        let uuid = tracker?.track(event)
    }

     func logout() {
        tracker?.subject?.userId = Preference.userId
        let data = ["user_id": Preference.userId, "user_email" : Preference.email]
        let event = SelfDescribing(
            schema: "iglu:com.proemsportsanalytics/logout/jsonschema/1-0-0",
            payload: data
        )
        let uuid = tracker?.track(event)
    }

    func userEvent() {
        guard let tracker = tracker else {
            print("Error: Tracker not initialized")
            return
        }
        tracker.subject?.userId = Preference.userId
        let data = [
           "email": Preference.email,
           "firstName": Preference.name,
            "lastName": "YOUR_LAST_NAME",
            "phone": "YOUR_PHONE",
            "gender": "YOUR_GENDER",
            "dob": "YOUR_DOB",
            "country": "YOUR_COUNTRY",
            "state": "YOUR_STATE",
            "city": "YOUR_CITY"
        ]
        print("Preparing to track userEvent with data: \(data)")
        let event = SelfDescribing(
            schema: "iglu:com.proemsportsanalytics/user_attributes/jsonschema/1-0-0",
            payload: data
        )
        let uuid = tracker.track(event)

    }
}