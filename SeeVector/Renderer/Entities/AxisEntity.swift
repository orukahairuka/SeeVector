//
//  AxisEntity.swift
//  SeeVector
//
//  Created by Claude on 2025/12/01.
//

import RealityKit
import simd
import UIKit

/// 座標軸（X, Y, Z）の Entity を生成する静的ファクトリー
enum AxisEntity {

    /// 3軸（X: 赤、Y: 緑、Z: 青）の座標軸を方向矢印付きで生成
    /// - Returns: 3つの軸と矢印を含む Entity
    static func make() -> Entity {
        let root = Entity()
        let len: Float = 5
        let t: Float = 0.03
        let arrowHeight: Float = 0.3
        let arrowRadius: Float = 0.08

        // X軸（赤）
        let xAxis = ModelEntity(
            mesh: .generateBox(size: [len, t, t]),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        xAxis.position = [len/2, 0, 0]
        root.addChild(xAxis)

        let xArrow = ModelEntity(
            mesh: .generateCone(height: arrowHeight, radius: arrowRadius),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        xArrow.position = [len + arrowHeight/2, 0, 0]
        xArrow.orientation = simd_quatf(angle: .pi/2, axis: [0, 0, 1])
        root.addChild(xArrow)

        // Y軸（緑）
        let yAxis = ModelEntity(
            mesh: .generateBox(size: [t, len, t]),
            materials: [SimpleMaterial(color: .green, isMetallic: false)]
        )
        yAxis.position = [0, len/2, 0]
        root.addChild(yAxis)

        let yArrow = ModelEntity(
            mesh: .generateCone(height: arrowHeight, radius: arrowRadius),
            materials: [SimpleMaterial(color: .green, isMetallic: false)]
        )
        yArrow.position = [0, len + arrowHeight/2, 0]
        root.addChild(yArrow)

        // Z軸（青）
        let zAxis = ModelEntity(
            mesh: .generateBox(size: [t, t, len]),
            materials: [SimpleMaterial(color: .blue, isMetallic: false)]
        )
        zAxis.position = [0, 0, len/2]
        root.addChild(zAxis)

        let zArrow = ModelEntity(
            mesh: .generateCone(height: arrowHeight, radius: arrowRadius),
            materials: [SimpleMaterial(color: .blue, isMetallic: false)]
        )
        zArrow.position = [0, 0, len + arrowHeight/2]
        zArrow.orientation = simd_quatf(angle: .pi/2, axis: [1, 0, 0])
        root.addChild(zArrow)

        return root
    }
}
