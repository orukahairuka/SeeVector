//
//  ContentView.swift
//  SeeVector
//
//  Created by Sakurai Erika on 2025/11/28.
//

import SwiftUI
import RealityKit
import simd

// ===============================================================
// MARK: - Camera Preset
// ===============================================================
enum CameraPreset {
    case xy  // XY平面（正面から）
    case xz  // XZ平面（上から）
    case yz  // YZ平面（横から）
}

// ===============================================================
// MARK: - Main View (Vector Input + 3D View)
// ===============================================================
struct ContentView: View {
    @State private var vector = SIMD3<Float>(1, 2, 3)
    @State private var cameraPreset: CameraPreset? = nil

    var body: some View {
        VStack(spacing: 4) {
            Text("Vector = (\(vector.x), \(vector.y), \(vector.z))")
                .font(.title3)
                .padding(.top, 8)

            // 軸の説明と視点切り替え
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Circle().fill(.red).frame(width: 12, height: 12)
                    Text("X軸")
                }
                HStack(spacing: 4) {
                    Circle().fill(.green).frame(width: 12, height: 12)
                    Text("Y軸")
                }
                HStack(spacing: 4) {
                    Circle().fill(.blue).frame(width: 12, height: 12)
                    Text("Z軸")
                }

                Divider().frame(height: 12)

                // 視点切り替えボタン
                Button("XY") { cameraPreset = .xy }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("XZ") { cameraPreset = .xz }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("YZ") { cameraPreset = .yz }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
            .font(.caption)
            .foregroundColor(.secondary)

            Vector3DView(vector: vector, cameraPreset: $cameraPreset)
                .frame(height: 500)

            VStack(spacing: 8) {
                // テスト用：単位ベクトル
                HStack {
                    Button("X = (1,0,0)") { vector = [1,0,0] }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    Button("Y = (0,1,0)") { vector = [0,1,0] }
                        .buttonStyle(.bordered)
                        .tint(.green)
                    Button("Z = (0,0,1)") { vector = [0,0,1] }
                        .buttonStyle(.bordered)
                        .tint(.blue)
                }

                HStack {
                    Button("A = (1,2,1)") { vector = [1,2,1] }
                        .buttonStyle(.bordered)

                    Button("B = (-1,3,0)") { vector = [-1,3,0] }
                        .buttonStyle(.bordered)

                    Button("C = (0,1,4)") { vector = [0,1,4] }
                        .buttonStyle(.bordered)
                }

                Button("Zero = (0,0,0)") { vector = [0,0,0] }
                    .buttonStyle(.bordered)
                    .tint(.gray)
            }
            .padding()
        }
    }
}


// ===============================================================
// MARK: - UIViewRepresentable (RealityKit View)
// ===============================================================
struct Vector3DView: UIViewRepresentable {
    let vector: SIMD3<Float>
    @Binding var cameraPreset: CameraPreset?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero)

        // 背景を白に設定
        view.environment.background = .color(.white)

        // ====== Anchor ======
        let anchor = AnchorEntity(world: [0,0,0])
        context.coordinator.anchor = anchor
        context.coordinator.view = view
        view.scene.addAnchor(anchor)

        // ====== Camera ======
        let camera = PerspectiveCamera()
        camera.position = [0, 2, 6]
        camera.look(at: [0, 0, 0], from: camera.position, relativeTo: nil)
        camera.name = "camera"
        anchor.addChild(camera)

        // ====== Grid & Axes ======
        anchor.addChild(makeGrid())
        anchor.addChild(makeAxes())

        // ====== Vector Arrow ======
        let arrow = makeArrow()
        arrow.name = "arrow"
        anchor.addChild(arrow)

        // ====== Gestures ======
        let pan = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePan(_:))
        )
        view.addGestureRecognizer(pan)

        let pinch = UIPinchGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePinch(_:))
        )
        view.addGestureRecognizer(pinch)

        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        guard let arrow = view.scene.findEntity(named: "arrow") else { return }

        // 長さと方向
        let length = simd_length(vector)

        // ゼロベクトルの場合は矢印を非表示にする
        if length < 0.001 {
            arrow.isEnabled = false
            return
        }

        arrow.isEnabled = true
        let dir = simd_normalize(vector)

        arrow.orientation = simd_quatf(from: [0,1,0], to: dir)
        arrow.scale = [length, length, length]

        // カメラプリセットが設定されている場合、カメラ位置を変更
        if let preset = cameraPreset {
            context.coordinator.applyCameraPreset(preset)
            DispatchQueue.main.async {
                self.cameraPreset = nil  // リセット
            }
        }
    }
}


// ===============================================================
// MARK: - Coordinator (カメラ操作)
// ===============================================================
class Coordinator: NSObject {
    weak var view: ARView?
    var anchor: AnchorEntity?

    var cameraDistance: Float = 6.0
    var rotX: Float = 0
    var rotY: Float = 0

    @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
        let t = gesture.translation(in: gesture.view)
        rotY -= Float(t.x) * 0.01
        rotX -= Float(t.y) * 0.01
        rotX = max(-1.4, min(1.4, rotX))   // 上下は ±80° に制限
        gesture.setTranslation(.zero, in: gesture.view)
        updateCamera()
    }

    @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        cameraDistance /= Float(gesture.scale)
        cameraDistance = max(1.5, min(20, cameraDistance))
        gesture.scale = 1.0
        updateCamera()
    }

    func updateCamera() {
        guard let anchor else { return }
        guard let camera = anchor.findEntity(named: "camera") else { return }

        let x = cameraDistance * cos(rotX) * sin(rotY)
        let y = cameraDistance * sin(rotX)
        let z = cameraDistance * cos(rotX) * cos(rotY)

        let newPosition: SIMD3<Float> = [x, y, z]
        camera.position = newPosition
        camera.look(at: [0,0,0], from: newPosition, relativeTo: nil)
    }

    func applyCameraPreset(_ preset: CameraPreset) {
        guard let anchor else { return }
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
// MARK: - Grid (3 Planes: XY, YZ, XZ)
// ===============================================================
func makeGrid() -> Entity {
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
func makeAxes() -> Entity {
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
func makeArrow() -> ModelEntity {
    let root = ModelEntity()
    let tipRadius: Float = 0.025  // さらに小さくして精度向上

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
