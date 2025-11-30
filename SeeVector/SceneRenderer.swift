//
//  SceneRenderer.swift
//  SeeVector
//
//  Created by Claude on 2025/11/28.
//

import RealityKit
import simd
import UIKit

// ===============================================================
// MARK: - Scene Renderer
// ===============================================================
class SceneRenderer {
    private weak var arView: ARView?
    private var anchor: AnchorEntity?
    private var arrow: ModelEntity?
    private var camera: PerspectiveCamera?

    private let cameraController: CameraController
    private var gestureHandler: GestureHandler?

    init(arView: ARView) {
        self.arView = arView
        self.cameraController = CameraController()
        setupScene()
    }

    // ===============================================================
    // MARK: - Scene Setup
    // ===============================================================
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
        camera.position = [0, 2, 6]
        camera.look(at: [0, 0, 0], from: camera.position, relativeTo: nil)
        camera.name = "camera"
        anchor.addChild(camera)
        self.camera = camera
        self.cameraController.camera = camera
        self.cameraController.anchor = anchor

        // Grid & Axes
        anchor.addChild(EntityFactory.makeGrid())
        anchor.addChild(EntityFactory.makeAxes())

        // Vector Arrow
        let arrow = EntityFactory.makeArrow()
        arrow.name = "arrow"
        anchor.addChild(arrow)
        self.arrow = arrow
    }

    // ===============================================================
    // MARK: - Public API
    // ===============================================================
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

    func applyCameraPreset(_ preset: CameraPreset) {
        cameraController.applyCameraPreset(preset)
    }

    func attachGestures(using handler: GestureHandler) {
        self.gestureHandler = handler
        handler.cameraController = cameraController

        guard let arView = arView else { return }

        let pan = UIPanGestureRecognizer(
            target: handler,
            action: #selector(GestureHandler.handlePan(_:))
        )
        arView.addGestureRecognizer(pan)

        let pinch = UIPinchGestureRecognizer(
            target: handler,
            action: #selector(GestureHandler.handlePinch(_:))
        )
        arView.addGestureRecognizer(pinch)
    }
}

// ===============================================================
// MARK: - Camera Controller
// ===============================================================
class CameraController {
    weak var camera: PerspectiveCamera?
    weak var anchor: AnchorEntity?

    var cameraDistance: Float = 6.0
    var rotX: Float = 0
    var rotY: Float = 0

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
}

// ===============================================================
// MARK: - Gesture Handler
// ===============================================================
class GestureHandler: NSObject {
    weak var cameraController: CameraController?

    @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let controller = cameraController else { return }

        let t = gesture.translation(in: gesture.view)
        controller.rotY -= Float(t.x) * 0.01
        controller.rotX -= Float(t.y) * 0.01
        controller.rotX = max(-1.4, min(1.4, controller.rotX))
        gesture.setTranslation(.zero, in: gesture.view)
        controller.updateCamera()
    }

    @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        guard let controller = cameraController else { return }

        controller.cameraDistance /= Float(gesture.scale)
        controller.cameraDistance = max(1.5, min(20, controller.cameraDistance))
        gesture.scale = 1.0
        controller.updateCamera()
    }
}

// ===============================================================
// MARK: - Entity Factory
// ===============================================================
enum EntityFactory {

    // ===============================================================
    // MARK: - Grid (3 Planes: XY, YZ, XZ)
    // ===============================================================
    static func makeGrid() -> Entity {
        let root = Entity()
        let gridSize: Float = 5
        let step: Float = 1
        let thin: Float = 0.01

        // 視認性の高い色設定
        let gridColor = UIColor.black.withAlphaComponent(0.15)

        for i in -Int(gridSize)...Int(gridSize) {
            let offset = Float(i) * step

            // === XZ平面（地面）===
            // X方向の線
            let xzLineX = ModelEntity(
                mesh: .generateBox(size: [gridSize * 2, thin, thin]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            xzLineX.position = [0, 0, offset]
            root.addChild(xzLineX)

            // Z方向の線
            let xzLineZ = ModelEntity(
                mesh: .generateBox(size: [thin, thin, gridSize * 2]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            xzLineZ.position = [offset, 0, 0]
            root.addChild(xzLineZ)

            // === XY平面（正面）===
            // X方向の線
            let xyLineX = ModelEntity(
                mesh: .generateBox(size: [gridSize * 2, thin, thin]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            xyLineX.position = [0, offset, 0]
            root.addChild(xyLineX)

            // Y方向の線
            let xyLineY = ModelEntity(
                mesh: .generateBox(size: [thin, gridSize * 2, thin]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            xyLineY.position = [offset, 0, 0]
            root.addChild(xyLineY)

            // === YZ平面（側面）===
            // Y方向の線
            let yzLineY = ModelEntity(
                mesh: .generateBox(size: [thin, gridSize * 2, thin]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            yzLineY.position = [0, 0, offset]
            root.addChild(yzLineY)

            // Z方向の線
            let yzLineZ = ModelEntity(
                mesh: .generateBox(size: [thin, thin, gridSize * 2]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            yzLineZ.position = [0, offset, 0]
            root.addChild(yzLineZ)
        }

        return root
    }

    // ===============================================================
    // MARK: - XYZ Axes (with arrows and labels)
    // ===============================================================
    static func makeAxes() -> Entity {
        let root = Entity()
        let len: Float = 5
        let t: Float = 0.03
        let arrowHeight: Float = 0.3
        let arrowRadius: Float = 0.08

        // === X axis (Red) ===
        let xAxis = ModelEntity(
            mesh: .generateBox(size: [len, t, t]),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        xAxis.position = [len/2, 0, 0]
        root.addChild(xAxis)

        // X軸の矢印（正の方向）
        let xArrow = ModelEntity(
            mesh: .generateCone(height: arrowHeight, radius: arrowRadius),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        xArrow.position = [len + arrowHeight/2, 0, 0]
        xArrow.orientation = simd_quatf(angle: .pi/2, axis: [0, 0, 1])
        root.addChild(xArrow)

        // === Y axis (Green) ===
        let yAxis = ModelEntity(
            mesh: .generateBox(size: [t, len, t]),
            materials: [SimpleMaterial(color: .green, isMetallic: false)]
        )
        yAxis.position = [0, len/2, 0]
        root.addChild(yAxis)

        // Y軸の矢印（正の方向）
        let yArrow = ModelEntity(
            mesh: .generateCone(height: arrowHeight, radius: arrowRadius),
            materials: [SimpleMaterial(color: .green, isMetallic: false)]
        )
        yArrow.position = [0, len + arrowHeight/2, 0]
        root.addChild(yArrow)

        // === Z axis (Blue) ===
        let zAxis = ModelEntity(
            mesh: .generateBox(size: [t, t, len]),
            materials: [SimpleMaterial(color: .blue, isMetallic: false)]
        )
        zAxis.position = [0, 0, len/2]
        root.addChild(zAxis)

        // Z軸の矢印（正の方向）
        let zArrow = ModelEntity(
            mesh: .generateCone(height: arrowHeight, radius: arrowRadius),
            materials: [SimpleMaterial(color: .blue, isMetallic: false)]
        )
        zArrow.position = [0, 0, len + arrowHeight/2]
        zArrow.orientation = simd_quatf(angle: .pi/2, axis: [1, 0, 0])
        root.addChild(zArrow)

        return root
    }

    // ===============================================================
    // MARK: - Vector Arrow
    // ===============================================================
    static func makeArrow() -> ModelEntity {
        let root = ModelEntity()
        let tipRadius: Float = 0.025

        // 円柱は球の底面まで伸ばす
        let shaftHeight: Float = 1.0 - tipRadius * 2

        // Shaft（球の底面まで）
        let shaft = ModelEntity(
            mesh: .generateCylinder(height: shaftHeight, radius: 0.015),
            materials: [SimpleMaterial(color: .systemPink, isMetallic: false)]
        )
        shaft.position = [0, shaftHeight / 2, 0]

        // 先端に小さな球を追加（方向を示すため）
        // 球の上端が正確にベクトルの長さ1.0になるように配置
        let tip = ModelEntity(
            mesh: .generateSphere(radius: tipRadius),
            materials: [SimpleMaterial(color: .systemPink, isMetallic: false)]
        )
        tip.position = [0, 1.0 - tipRadius, 0]

        root.addChild(shaft)
        root.addChild(tip)
        return root
    }
}
