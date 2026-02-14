//
//  ImageProcessingService.swift
//  DF869w
//

import Foundation
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

protocol ImageProcessingServiceProtocol: Sendable {
    func applyFilter(_ filter: PageFilter, to image: UIImage) -> UIImage?
    func generateThumbnail(from image: UIImage, maxSize: CGFloat) -> UIImage?
}

final class ImageProcessingService: ImageProcessingServiceProtocol, @unchecked Sendable {
    private let context = CIContext(options: [.useSoftwareRenderer: false])

    func applyFilter(_ filter: PageFilter, to image: UIImage) -> UIImage? {
        guard let ciImage = CIImage(image: image) else { return nil }
        let output: CIImage?
        switch filter {
        case .original:
            return image
        case .colorEnhance:
            output = applyColorEnhance(ciImage)
        case .grayscale:
            output = applyGrayscale(ciImage)
        case .blackAndWhite:
            output = applyBlackAndWhite(ciImage)
        }
        guard let out = output, let cgImage = context.createCGImage(out, from: out.extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
    }

    private func applyColorEnhance(_ input: CIImage) -> CIImage? {
        let controls = CIFilter.colorControls()
        controls.inputImage = input
        controls.saturation = 1.2
        controls.brightness = 0.05
        controls.contrast = 1.1
        let exposed = CIFilter.exposureAdjust()
        exposed.inputImage = controls.outputImage
        exposed.ev = 0.1
        let sharp = CIFilter.sharpenLuminance()
        sharp.inputImage = exposed.outputImage
        sharp.sharpness = 0.4
        return sharp.outputImage
    }

    private func applyGrayscale(_ input: CIImage) -> CIImage? {
        let filter = CIFilter.colorControls()
        filter.inputImage = input
        filter.saturation = 0
        filter.brightness = 0.02
        filter.contrast = 1.05
        return filter.outputImage
    }

    private func applyBlackAndWhite(_ input: CIImage) -> CIImage? {
        let gray = applyGrayscale(input) ?? input
        guard let threshold = CIFilter(name: "CIColorThreshold") else { return gray }
        threshold.setValue(gray, forKey: kCIInputImageKey)
        threshold.setValue(0.45, forKey: "inputThreshold")
        return threshold.outputImage ?? gray
    }

    func generateThumbnail(from image: UIImage, maxSize: CGFloat = 200) -> UIImage? {
        let scale = min(maxSize / image.size.width, maxSize / image.size.height, 1)
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
