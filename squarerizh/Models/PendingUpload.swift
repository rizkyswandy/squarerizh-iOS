//
//  PendingUpload.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 05/03/26.
//

import Foundation
import UIKit

enum UploadStatus {
    case uploading
    case failed
}

struct PendingUpload: Identifiable {
    let id: UUID
    let imageData: Data
    let thumbnail: UIImage
    let paidBy: String
    let isTreat: Bool
    var status: UploadStatus
    var errorMessage: String?

    init(image: UIImage, paidBy: String, isTreat: Bool) {
        self.id = UUID()
        self.paidBy = paidBy
        self.isTreat = isTreat
        self.status = .uploading
        self.errorMessage = nil

        // Compress image for upload
        let resized = Self.resizeImage(image, maxDimension: 1280)
        let maxBytes = 1_500_000
        var quality: CGFloat = 0.7
        var data = resized.jpegData(compressionQuality: quality)
        while let d = data, d.count > maxBytes, quality > 0.1 {
            quality -= 0.1
            data = resized.jpegData(compressionQuality: quality)
        }
        self.imageData = data ?? Data()

        // Small thumbnail for UI display
        let thumb = Self.resizeImage(image, maxDimension: 80)
        self.thumbnail = thumb
    }

    private static func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        guard size.width > maxDimension || size.height > maxDimension else { return image }
        let scale = size.width > size.height
            ? maxDimension / size.width
            : maxDimension / size.height
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
