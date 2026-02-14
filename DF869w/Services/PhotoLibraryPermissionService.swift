//
//  PhotoLibraryPermissionService.swift
//  DF869w
//

import Photos
import UIKit

enum PhotoLibraryAuthorizationStatus {
    case authorized
    case denied
    case notDetermined
    case limited
}

final class PhotoLibraryPermissionService {
    var status: PhotoLibraryAuthorizationStatus {
        switch PHPhotoLibrary.authorizationStatus(for: .readWrite) {
        case .authorized: return .authorized
        case .denied: return .denied
        case .restricted: return .denied
        case .notDetermined: return .notDetermined
        case .limited: return .limited
        @unknown default: return .denied
        }
    }

    func requestAccess(completion: @escaping (Bool) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
            let granted: Bool
            switch status {
            case .authorized, .limited: granted = true
            default: granted = false
            }
            DispatchQueue.main.async { completion(granted) }
        }
    }

    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
