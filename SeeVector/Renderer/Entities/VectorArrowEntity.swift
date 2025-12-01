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
    /// - shaft の下端（tail）を y=0 に固定（原点に配置）
    /// - shaft の高さを 1.0 に設定
    /// - tip の中心を y=0.975 に配置（tip 表面の上端が y=1.0 になる）
    /// - 均等スケール [length, length, length] 適用後:
    ///   - shaft: 下端 y=0、上端 y=length
    ///   - tip: 中心 y=0.975*length、表面上端 y=length（ベクトル終点と一致）
    ///
    /// - Returns: ピンク色のベクトル矢印 ModelEntity
    static func make() -> ModelEntity {
        let root = ModelEntity()
        let tipRadius: Float = 0.025
        let shaftRadius: Float = 0.015
        let shaftHeight: Float = 1.0

        // 円柱シャフト
        // 下端を y=0 に配置するため、position を height/2 に設定
        let shaft = ModelEntity(
            mesh: .generateCylinder(height: shaftHeight, radius: shaftRadius),
            materials: [SimpleMaterial(color: .systemPink, isMetallic: false)]
        )
        shaft.position = [0, shaftHeight / 2, 0]  // [0, 0.5, 0]
        shaft.name = "shaft"

        // 球状の先端
        // tip の表面（上端）がベクトル終点に来るよう、中心を tipRadius 分下げる
        // 均等スケール [length, length, length] 適用後、tip の上端が length * dir に一致
        let tip = ModelEntity(
            mesh: .generateSphere(radius: tipRadius),
            materials: [SimpleMaterial(color: .systemPink, isMetallic: false)]
        )
        tip.position = [0, shaftHeight - tipRadius, 0]  // [0, 0.975, 0]
        tip.name = "tip"

        root.addChild(shaft)
        root.addChild(tip)
        return root
    }
}
