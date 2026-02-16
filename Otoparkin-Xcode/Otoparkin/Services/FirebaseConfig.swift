import Foundation

struct FirebaseConfig {
    static let apiKey = "AIzaSyBduJ-NiePbjgPy_SzsgOQSoZWsqAD0c3Y"
    static let authDomain = "otoparkin.firebaseapp.com"
    static let projectId = "otoparkin"
    static let storageBucket = "otoparkin.firebasestorage.app"
    static let messagingSenderId = "18307216244"
    static let appId = "1:18307216244:web:e27ae91eafc252ec68b221"

    // API Endpoints
    static let authURL = "https://identitytoolkit.googleapis.com/v1"
    static let firestoreURL = "https://firestore.googleapis.com/v1/projects/\(projectId)/databases/(default)/documents"
}
