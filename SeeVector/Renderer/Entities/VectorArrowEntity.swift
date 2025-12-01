//
//  VectorArrowEntity.swift
//  SeeVector
//
//  Created by Claude on 2025/12/01.
//

import RealityKit
import UIKit

/// ベクトル矢印の Entity を生成する静的ファクトリー
enum VectorArrowEntity {

    /// ベクトル矢印（円柱シャフト + 球状の先端）を生成
    ///
    /// 【設計方針】
    /// - shaft の下端（tail）を常に y=0 に固定（原点に配置）
    /// - shaft の上端を y=1.0 に配置
    /// - tip の中心を y=1.0 に配置（スケール後に vector と一致）
    /// - scale = [1, length, 1] を適用すると、y 方向のみ伸びて tail が原点に固定される
    ///
    /// - Returns: ピンク色のベクトル矢印 ModelEntity
    static func make() -> ModelEntity {
        let root = ModelEntity()
        let tipRadius: Float = 0.025

        // shaft の高さを 1.0 に固定（下端 y=0、上端 y=1.0）
        let shaftHeight: Float = 1.0

        // 円柱シャフト
        // RealityKit の円柱は中心が pivot なので、position を height/2 にして下端を y=0 に配置
        let shaft = ModelEntity(
            mesh: .generateCylinder(height: shaftHeight, radius: 0.015),
            materials: [SimpleMaterial(color: .systemPink, isMetallic: false)]
        )
        shaft.position = [0, shaftHeight / 2, 0]  // [0, 0.5, 0] - 下端が y=0 になる
        shaft.name = "shaft"  // デバッグ用：名前を付与

        // 球状の先端
        // tip の中心を y=1.0 に配置（shaft の上端と同じ高さ）
        // scale = [1, length, 1] 適用後、tip の中心が direction * length に一致
        let tip = ModelEntity(
            mesh: .generateSphere(radius: tipRadius),
            materials: [SimpleMaterial(color: .systemPink, isMetallic: false)]
        )
        tip.position = [0, 1.0, 0]  // shaft の上端と同じ高さ
        tip.name = "tip"  // デバッグ用：名前を付与

        root.addChild(shaft)
        root.addChild(tip)
        return root
    }
}
