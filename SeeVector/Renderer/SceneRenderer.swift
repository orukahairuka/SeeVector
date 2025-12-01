//
//  SceneRenderer.swift
//  SeeVector
//
//  Created by Claude on 2025/11/28.
//  Refactored on 2025/12/01.
//

import RealityKit
import simd
import UIKit

/// ARView の初期化、Anchor 管理、Entity 組み立てを担当
class SceneRenderer {
    private weak var arView: ARView?
    private var anchor: AnchorEntity?
    private var arrow: ModelEntity?
    private var camera: PerspectiveCamera?

    private let cameraController: CameraOrbitController
    private var gestureRouter: GestureRouter?

    init(arView: ARView) {
        self.arView = arView
        self.cameraController = CameraOrbitController()
        setupScene()
    }

    // MARK: - Scene Setup

    private func setupScene() {
        guard let arView = arView else { return }

        // 背景を白に設定
        arView.environment.background = .color(.white)

        // Anchor
        let anchor = AnchorEntity(world: [0, 0, 0])
        self.anchor = anchor
        arView.scene.addAnchor(anchor)

        // Camera
        let camera = PerspectiveCamera()
        camera.position = [0, 0, 6]
        camera.look(at: [0, 0, 0], from: camera.position, relativeTo: nil)
        camera.name = "camera"
        anchor.addChild(camera)
        self.camera = camera
        self.cameraController.camera = camera
        self.cameraController.anchor = anchor

        // Grid & Axes
        anchor.addChild(GridEntity.make())
        anchor.addChild(AxisEntity.make())

        // Vector Arrow
        let arrow = VectorArrowEntity.make()
        arrow.name = "arrow"
        anchor.addChild(arrow)
        self.arrow = arrow
    }

    // MARK: - Vector Update

    /// ベクトルの向きと長さを更新
    /// - Parameter vector: 更新するベクトル
    func updateVector(_ vector: SIMD3<Float>) {
        guard let arrow = arrow else { return }

        let length = simd_length(vector)

        // ゼロベクトルの場合は矢印を非表示にする
        if length < 0.001 {
            arrow.isEnabled = false
            return
        }

        arrow.isEnabled = true
        let dir = simd_normalize(vector)

        arrow.orientation = simd_quatf(from: [0, 1, 0], to: dir)
        arrow.scale = [length, length, length]
    }

    // MARK: - Camera Control

    /// カメラのプリセット視点を適用
    /// - Parameter preset: 適用するカメラプリセット
    func applyCameraPreset(_ preset: CameraPreset) {
        cameraController.applyCameraPreset(preset)
    }

    // MARK: - Gesture Handling

    /// ジェスチャーをアタッチ
    /// - Parameter router: ジェスチャールーター
    func attachGestures(using router: GestureRouter) {
        self.gestureRouter = router
        router.cameraController = cameraController

        guard let arView = arView else { return }

        let pan = UIPanGestureRecognizer(
            target: router,
            action: #selector(GestureRouter.handlePan(_:))
        )
        arView.addGestureRecognizer(pan)

        let pinch = UIPinchGestureRecognizer(
            target: router,
            action: #selector(GestureRouter.handlePinch(_:))
        )
        arView.addGestureRecognizer(pinch)
    }
}
