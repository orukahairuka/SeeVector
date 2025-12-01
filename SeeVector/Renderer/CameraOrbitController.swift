//
//  CameraOrbitController.swift
//  SeeVector
//
//  Created by Claude on 2025/12/01.
//

import RealityKit
import simd

/// カメラの回転・ズーム・プリセット管理を担当するコントローラー
class CameraOrbitController {
    weak var camera: PerspectiveCamera?
    weak var anchor: AnchorEntity?

    var cameraDistance: Float = 6.0
    var rotX: Float = 0
    var rotY: Float = 0

    /// カメラ位置を現在の回転角とズーム距離に基づいて更新
    func updateCamera() {
        guard let anchor = anchor else { return }
        guard let camera = anchor.findEntity(named: "camera") else { return }

        let x = cameraDistance * cos(rotX) * sin(rotY)
        let y = cameraDistance * sin(rotX)
        let z = cameraDistance * cos(rotX) * cos(rotY)

        let newPosition: SIMD3<Float> = [x, y, z]
        camera.position = newPosition
        camera.look(at: [0, 0, 0], from: newPosition, relativeTo: nil)
    }

    /// カメラのプリセット視点を適用
    /// - Parameter preset: 適用するカメラプリセット（xy, xz, yz）
    func applyCameraPreset(_ preset: CameraPreset) {
        guard let anchor = anchor else { return }
        guard let camera = anchor.findEntity(named: "camera") else { return }

        let distance: Float = 8

        switch preset {
        case .xy:  // XY平面（Z軸から見る）
            camera.position = [0, 0, distance]
            rotX = 0
            rotY = 0
        case .xz:  // XZ平面（Y軸から見る、上から）
            camera.position = [0, distance, 0]
            rotX = .pi / 2
            rotY = 0
        case .yz:  // YZ平面（X軸から見る、横から）
            camera.position = [distance, 0, 0]
            rotX = 0
            rotY = .pi / 2
        }

        camera.look(at: [0, 0, 0], from: camera.position, relativeTo: nil)
        cameraDistance = distance
    }

    /// パンジェスチャーの移動量を回転に反映
    /// - Parameters:
    ///   - dx: X方向の移動量
    ///   - dy: Y方向の移動量
    func rotate(dx: Float, dy: Float) {
        rotY -= dx * 0.01
        rotX -= dy * 0.01
        rotX = max(-1.4, min(1.4, rotX))
        updateCamera()
    }

    /// ピンチジェスチャーのスケールをズームに反映
    /// - Parameter scale: ピンチスケール
    func zoom(scale: Float) {
        cameraDistance /= scale
        cameraDistance = max(1.5, min(20, cameraDistance))
        updateCamera()
    }
}
