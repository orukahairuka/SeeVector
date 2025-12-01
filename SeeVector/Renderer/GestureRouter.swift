//
//  GestureRouter.swift
//  SeeVector
//
//  Created by Claude on 2025/12/01.
//

import UIKit

/// UIGestureRecognizer を CameraOrbitController に橋渡しする役割
class GestureRouter: NSObject {
    weak var cameraController: CameraOrbitController?

    /// パンジェスチャーハンドラー（カメラ回転）
    @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let controller = cameraController else { return }

        let translation = gesture.translation(in: gesture.view)
        controller.rotate(dx: Float(translation.x), dy: Float(translation.y))
        gesture.setTranslation(.zero, in: gesture.view)
    }

    /// ピンチジェスチャーハンドラー（カメラズーム）
    @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        guard let controller = cameraController else { return }

        controller.zoom(scale: Float(gesture.scale))
        gesture.scale = 1.0
    }
}
