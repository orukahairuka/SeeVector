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
    /// - Returns: ピンク色のベクトル矢印 ModelEntity
    static func make() -> ModelEntity {
        let root = ModelEntity()
        let tipRadius: Float = 0.025

        let shaftHeight: Float = 1.0 - tipRadius * 2

        // 円柱シャフト
        let shaft = ModelEntity(
            mesh: .generateCylinder(height: shaftHeight, radius: 0.015),
            materials: [SimpleMaterial(color: .systemPink, isMetallic: false)]
        )
        shaft.position = [0, shaftHeight / 2, 0]

        // 球状の先端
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
