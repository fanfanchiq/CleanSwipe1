import Photos

enum PhotoAccessState {
    case unknown, limited, authorized, denied
}

final class PhotoAccessManager: ObservableObject {
    @Published var state: PhotoAccessState = .unknown

    init() { refreshStatus() }

    func refreshStatus() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .notDetermined: state = .unknown
        case .limited:       state = .limited
        case .authorized:    state = .authorized
        case .denied, .restricted: state = .denied
        @unknown default:    state = .denied
        }
    }

    func requestAccess(completion: @escaping () -> Void = {}) {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] _ in
            DispatchQueue.main.async {
                self?.refreshStatus()
                completion()
            }
        }
    }
}
