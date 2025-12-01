//
//  GridEntity.swift
//  SeeVector
//
//  Created by Claude on 2025/12/01.
//

import RealityKit
import UIKit

/// 3平面グリッド（XY, YZ, XZ）の Entity を生成する静的ファクトリー
enum GridEntity {

    /// 3平面グリッド（XZ, XY, YZ）を生成
    /// - Returns: 黒半透明のグリッドを含む Entity
    static func make() -> Entity {
        let root = Entity()
        let gridSize: Float = 5
        let step: Float = 1
        let thin: Float = 0.01
        let gridColor = UIColor.black.withAlphaComponent(0.15)

        for i in -Int(gridSize)...Int(gridSize) {
            let offset = Float(i) * step

            // XZ平面グリッド（水平面）
            let xzLineX = ModelEntity(
                mesh: .generateBox(size: [gridSize * 2, thin, thin]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            xzLineX.position = [0, 0, offset]
            root.addChild(xzLineX)

            let xzLineZ = ModelEntity(
                mesh: .generateBox(size: [thin, thin, gridSize * 2]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            xzLineZ.position = [offset, 0, 0]
            root.addChild(xzLineZ)

            // XY平面グリッド（正面）
            let xyLineX = ModelEntity(
                mesh: .generateBox(size: [gridSize * 2, thin, thin]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            xyLineX.position = [0, offset, 0]
            root.addChild(xyLineX)

            let xyLineY = ModelEntity(
                mesh: .generateBox(size: [thin, gridSize * 2, thin]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            xyLineY.position = [offset, 0, 0]
            root.addChild(xyLineY)

            // YZ平面グリッド（側面）
            let yzLineY = ModelEntity(
                mesh: .generateBox(size: [thin, gridSize * 2, thin]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            yzLineY.position = [0, 0, offset]
            root.addChild(yzLineY)

            let yzLineZ = ModelEntity(
                mesh: .generateBox(size: [thin, thin, gridSize * 2]),
                materials: [SimpleMaterial(color: gridColor, isMetallic: false)]
            )
            yzLineZ.position = [0, offset, 0]
            root.addChild(yzLineZ)
        }

        return root
    }
}
