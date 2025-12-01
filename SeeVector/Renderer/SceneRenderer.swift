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

/// デバッグ用：矢印の座標情報
struct DebugArrowInfo {
    let vector: SIMD3<Float>
    let length: Float
    let dir: SIMD3<Float>

    // Arrow (root) の情報
    let arrowPosition: SIMD3<Float>
    let arrowScale: SIMD3<Float>

    // Shaft の情報
    let shaftLocalPosition: SIMD3<Float>
    let shaftWorldPosition: SIMD3<Float>
    let shaftHeight: Float
    let shaftMinPosition: SIMD3<Float>  // ワールド座標での下端（3D座標）
    let shaftMaxPosition: SIMD3<Float>  // ワールド座標での上端（3D座標）

    // Tip の情報
    let tipLocalPosition: SIMD3<Float>
    let tipWorldPosition: SIMD3<Float>
    let tipRadius: Float

    func printLog() {
        print("\n========== Debug Arrow Info ==========")
        print("📍 Input Vector: (\(vector.x), \(vector.y), \(vector.z))")
        print("📏 Length: \(length)")
        print("🧭 Direction: (\(dir.x), \(dir.y), \(dir.z))")
        print("")
        print("🎯 Arrow (root):")
        print("   Position (world): (\(arrowPosition.x), \(arrowPosition.y), \(arrowPosition.z))")
        print("   Scale: (\(arrowScale.x), \(arrowScale.y), \(arrowScale.z))")
        print("")
        print("🔵 Shaft:")
        print("   Height: \(shaftHeight)")
        print("   Position (local): (\(shaftLocalPosition.x), \(shaftLocalPosition.y), \(shaftLocalPosition.z))")
        print("   Position (world): (\(shaftWorldPosition.x), \(shaftWorldPosition.y), \(shaftWorldPosition.z))")
        print("   ⬇️  下端 (world): (\(shaftMinPosition.x), \(shaftMinPosition.y), \(shaftMinPosition.z)) <- 原点 (0,0,0) に固定されるべき")
        print("   ⬆️  上端 (world): (\(shaftMaxPosition.x), \(shaftMaxPosition.y), \(shaftMaxPosition.z)) <- length * dir になるべき")
        print("")
        print("🔴 Tip:")
        print("   Radius: \(tipRadius)")
        print("   Position (local): (\(tipLocalPosition.x), \(tipLocalPosition.y), \(tipLocalPosition.z))")
        print("   Position (world): (\(tipWorldPosition.x), \(tipWorldPosition.y), \(tipWorldPosition.z))")
        print("")

        // 誤差計算
        let tailError = simd_length(shaftMinPosition)  // 下端から原点までの距離
        let tipError = simd_length(tipWorldPosition - vector)  // tip から期待値までの距離

        print("✅ 精度検証:")
        print("   Shaft下端の誤差: \(tailError) (許容値: 0.001)")
        print("   Tip位置の誤差: \(tipError) (許容値: 0.001)")

        if tailError < 0.001 && tipError < 0.001 {
            print("   🎉 完璧！すべての座標が正確です！")
        } else {
            print("   ⚠️  誤差が許容範囲を超えています")
        }
        print("======================================\n")
    }
}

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
        // y 方向のみスケール - shaft の下端（tail）が原点に固定される
        arrow.scale = [1, length, 1]

        // tip を球形に保つため、逆スケールを適用
        if let tip = arrow.findEntity(named: "tip") as? ModelEntity {
            tip.scale = SIMD3<Float>(1, 1/length, 1)
            let worldTransform = tip.transform(relativeTo: nil)
            print("🔴 Tip local scale: \(tip.scale)")
            print("🔴 Tip world scale: \(worldTransform.scale)")
        }

        // ========== デバッグ情報の収集 ==========
        // shaft と tip を名前で検索
        guard let shaft = arrow.findEntity(named: "shaft") as? ModelEntity,
              let tip = arrow.findEntity(named: "tip") as? ModelEntity else {
            print("⚠️ shaft または tip が見つかりません")
            return
        }

        // Arrow (root) の情報
        let arrowPosition = arrow.position(relativeTo: nil)  // ワールド座標
        let arrowScale = arrow.scale

        // Shaft の情報
        let shaftHeight: Float = 1.0  // VectorArrowEntity で定義された高さ（修正済み）
        let shaftLocalPosition = shaft.position  // ローカル座標（期待値: [0, 0.5, 0]）
        let shaftWorldPosition = shaft.position(relativeTo: nil)  // ワールド座標

        // Shaft の下端・上端を計算
        // RealityKit の円柱は中心が原点なので、下端 = center - height/2、上端 = center + height/2
        // ただし、scale と rotation が適用されているため、ワールド座標での計算が必要

        // Arrow の回転を取得（y軸方向ベクトルを計算）
        let arrowQuaternion = arrow.orientation
        let shaftYAxis = simd_normalize(simd_act(arrowQuaternion, SIMD3<Float>(0, 1, 0)))
        let scaledHalfHeight = (shaftHeight / 2) * arrowScale.y
        let shaftMinYPosition = shaftWorldPosition - shaftYAxis * scaledHalfHeight
        let shaftMaxYPosition = shaftWorldPosition + shaftYAxis * scaledHalfHeight

        // Tip の情報
        let tipRadius: Float = 0.025  // VectorArrowEntity で定義された半径
        let tipLocalPosition = tip.position  // ローカル座標（期待値: [0, 1.0, 0]）
        let tipWorldPosition = tip.position(relativeTo: nil)  // ワールド座標

        // デバッグ情報の構築
        let debugInfo = DebugArrowInfo(
            vector: vector,
            length: length,
            dir: dir,
            arrowPosition: arrowPosition,
            arrowScale: arrowScale,
            shaftLocalPosition: shaftLocalPosition,
            shaftWorldPosition: shaftWorldPosition,
            shaftHeight: shaftHeight,
            shaftMinPosition: shaftMinYPosition,  // 3D座標
            shaftMaxPosition: shaftMaxYPosition,  // 3D座標
            tipLocalPosition: tipLocalPosition,
            tipWorldPosition: tipWorldPosition,
            tipRadius: tipRadius
        )

        // ログ出力
        debugInfo.printLog()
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
