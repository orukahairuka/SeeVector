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

                HStack {
                    Button("D = (1,1,1)") { vector = [1,1,1] }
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

        // SceneRendererを作成
        let renderer = SceneRenderer(arView: view)
        context.coordinator.renderer = renderer

        // ジェスチャーをアタッチ
        let gestureRouter = GestureRouter()
        renderer.attachGestures(using: gestureRouter)

        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        guard let renderer = context.coordinator.renderer else { return }

        // ベクトルを更新
        renderer.updateVector(vector)

        // カメラプリセットが設定されている場合、カメラ位置を変更
        if let preset = cameraPreset {
            renderer.applyCameraPreset(preset)
            DispatchQueue.main.async {
                self.cameraPreset = nil  // リセット
            }
        }
    }
}


// ===============================================================
// MARK: - Coordinator
// ===============================================================
class Coordinator: NSObject {
    var renderer: SceneRenderer?
}
