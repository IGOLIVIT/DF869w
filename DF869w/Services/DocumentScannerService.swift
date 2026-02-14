//
//  DocumentScannerService.swift
//  DF869w
//

import Foundation
import VisionKit
import UIKit

protocol DocumentScannerServiceProtocol {
    func isSupported() -> Bool
    func scanDocument(completion: @escaping (Result<[UIImage], DocumentScannerError>) -> Void)
}

enum DocumentScannerError: LocalizedError {
    case notSupported
    case cancelled
    case failed(Error)

    var errorDescription: String? {
        switch self {
        case .notSupported: return "Document scanning is not available on this device."
        case .cancelled: return "Scan was cancelled."
        case .failed(let e): return e.localizedDescription
        }
    }
}

final class DocumentScannerService: DocumentScannerServiceProtocol {
    func isSupported() -> Bool {
        VNDocumentCameraViewController.isSupported
    }

    func scanDocument(completion: @escaping (Result<[UIImage], DocumentScannerError>) -> Void) {
        guard VNDocumentCameraViewController.isSupported else {
            completion(.failure(.notSupported))
            return
        }
        DispatchQueue.main.async {
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let rootVC = windowScene.windows.first?.rootViewController else {
                completion(.failure(.failed(NSError(domain: "DocLoom", code: -1, userInfo: [NSLocalizedDescriptionKey: "No window found"]))))
                return
            }
            let scanner = VNDocumentCameraViewController()
            let delegate = ScannerDelegate(completion: completion)
            objc_setAssociatedObject(scanner, &ScannerDelegate.key, delegate, .OBJC_ASSOCIATION_RETAIN)
            scanner.delegate = delegate
            rootVC.present(scanner, animated: true)
        }
    }
}

private final class ScannerDelegate: NSObject, VNDocumentCameraViewControllerDelegate {
    static var key: UInt8 = 0
    var completion: ((Result<[UIImage], DocumentScannerError>) -> Void)?

    init(completion: @escaping (Result<[UIImage], DocumentScannerError>) -> Void) {
        self.completion = completion
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        var images: [UIImage] = []
        for i in 0..<scan.pageCount {
            images.append(scan.imageOfPage(at: i))
        }
        controller.dismiss(animated: true) { [weak self] in
            self?.completion?(.success(images))
            self?.completion = nil
        }
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        controller.dismiss(animated: true) { [weak self] in
            self?.completion?(.failure(.cancelled))
            self?.completion = nil
        }
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        controller.dismiss(animated: true) { [weak self] in
            self?.completion?(.failure(.failed(error)))
            self?.completion = nil
        }
    }
}
