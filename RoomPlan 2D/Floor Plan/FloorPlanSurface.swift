//
//  FloorPlanSurface.swift
//  RoomPlan 2D
//
//  Created by Dennis van Oosten on 12/03/2023.
//

import SpriteKit
import RoomPlan

class FloorPlanSurface: SKNode {

    private let capturedSurface: CapturedRoom.Surface

    // MARK: - Computed properties

    private var halfLength: CGFloat {
        return CGFloat(capturedSurface.dimensions.x) * scalingFactor / 2
    }

    private var pointA: CGPoint {
        CGPoint(x: -halfLength, y: 0)
    }

    private var pointB: CGPoint {
        CGPoint(x: halfLength, y: 0)
    }

    private var pointC: CGPoint {
        pointB.rotateAround(point: pointA, by: 0.25 * .pi)
    }

    // MARK: - Init

    init(capturedSurface: CapturedRoom.Surface) {
        self.capturedSurface = capturedSurface
        super.init()

        // Position de la surface
        let surfacePositionX = -CGFloat(capturedSurface.transform.position.x) * scalingFactor
        let surfacePositionY = CGFloat(capturedSurface.transform.position.z) * scalingFactor
        self.position = CGPoint(x: surfacePositionX, y: surfacePositionY)

        // Rotation de la surface
        self.zRotation = -CGFloat(capturedSurface.transform.eulerAngles.z - capturedSurface.transform.eulerAngles.y)

        switch capturedSurface.category {
        case .door:
            drawDoor()
        case .opening:
            drawOpening()
        case .wall:
            drawWall()
        case .window:
            drawWindow()
        @unknown default:
            drawWall()
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Dimension label

    private func addDimensionLabel() {
        let lengthMeters = capturedSurface.dimensions.x
        // On ignore les toutes petites surfaces
        guard lengthMeters > 0.05 else { return }

        let text = String(format: "%.2f m", lengthMeters)

        let label = SKLabelNode(text: text)
        label.fontName = "HelveticaNeue-Medium"
        label.fontSize = 18.0
        label.fontColor = dimensionLabelTextColor
        label.horizontalAlignmentMode = .center
        label.verticalAlignmentMode = .center

        // Milieu de la surface
        let midPoint = CGPoint(
            x: (pointA.x + pointB.x) / 2.0,
            y: (pointA.y + pointB.y) / 2.0
        )

        // Vecteur direction AB
        let dx = pointB.x - pointA.x
        let dy = pointB.y - pointA.y
        let length = max(1.0, sqrt(dx * dx + dy * dy))
        let nx = -dy / length   // normale
        let ny = dx / length

        // On pousse le label en dehors du mur pour limiter les superpositions
        let offset: CGFloat = 24.0
        let labelPosition = CGPoint(
            x: midPoint.x + nx * offset,
            y: midPoint.y + ny * offset
        )

        // Fond avec coins arrondis
        let approximateWidth = max(60.0, CGFloat(text.count) * 9.0)
        let approximateHeight: CGFloat = 26.0

        let backgroundRect = SKShapeNode(rectOf: CGSize(width: approximateWidth, height: approximateHeight), cornerRadius: 6.0)
        backgroundRect.fillColor = dimensionLabelBackgroundColor
        backgroundRect.strokeColor = dimensionLabelBorderColor
        backgroundRect.lineWidth = 1.5

        let container = SKNode()
        container.position = labelPosition
        // On annule la rotation de la surface pour avoir du texte horizontal
        container.zRotation = -self.zRotation
        container.zPosition = doorArcZPosition + 50

        container.addChild(backgroundRect)
        container.addChild(label)

        addChild(container)
    }

    // MARK: - Draw

    private func drawDoor() {
        let hideWallPath = createPath(from: pointA, to: pointB)
        let doorPath = createPath(from: pointA, to: pointC)

        // cacher le mur sous la porte
        let hideWallShape = createShapeNode(from: hideWallPath)
        hideWallShape.strokeColor = floorPlanBackgroundColor
        hideWallShape.lineWidth = hideSurfaceWith
        hideWallShape.zPosition = hideSurfaceZPosition

        // battant de porte
        let doorShape = createShapeNode(from: doorPath)
        doorShape.lineCap = .square
        doorShape.zPosition = doorZPosition

        // arc de porte
        let doorArcPath = CGMutablePath()
        doorArcPath.addArc(
            center: pointA,
            radius: halfLength * 2,
            startAngle: 0.25 * .pi,
            endAngle: 0,
            clockwise: true
        )

        let dashPattern: [CGFloat] = [24.0, 8.0]
        let dashedArcPath = doorArcPath.copy(dashingWithPhase: 1, lengths: dashPattern)

        let doorArcShape = createShapeNode(from: dashedArcPath)
        doorArcShape.lineWidth = doorArcWidth
        doorArcShape.zPosition = doorArcZPosition

        addChild(hideWallShape)
        addChild(doorShape)
        addChild(doorArcShape)

        addDimensionLabel()
    }

    private func drawOpening() {
        let openingPath = createPath(from: pointA, to: pointB)

        let hideWallShape = createShapeNode(from: openingPath)
        hideWallShape.strokeColor = floorPlanBackgroundColor
        hideWallShape.lineWidth = hideSurfaceWith
        hideWallShape.zPosition = hideSurfaceZPosition

        addChild(hideWallShape)

        addDimensionLabel()
    }

    private func drawWall() {
        let wallPath = createPath(from: pointA, to: pointB)
        let wallShape = createShapeNode(from: wallPath)
        wallShape.lineCap = .square

        addChild(wallShape)
        addDimensionLabel()
    }

    private func drawWindow() {
        let windowPath = createPath(from: pointA, to: pointB)

        let hideWallShape = createShapeNode(from: windowPath)
        hideWallShape.strokeColor = floorPlanBackgroundColor
        hideWallShape.lineWidth = hideSurfaceWith
        hideWallShape.zPosition = hideSurfaceZPosition

        let windowShape = createShapeNode(from: windowPath)
        windowShape.lineWidth = windowWidth
        windowShape.zPosition = windowZPosition

        addChild(hideWallShape)
        addChild(windowShape)

        addDimensionLabel()
    }

    // MARK: - Helper functions

    private func createPath(from pointA: CGPoint, to pointB: CGPoint) -> CGMutablePath {
        let path = CGMutablePath()
        path.move(to: pointA)
        path.addLine(to: pointB)
        return path
    }

    private func createShapeNode(from path: CGPath) -> SKShapeNode {
        let shapeNode = SKShapeNode(path: path)
        shapeNode.strokeColor = floorPlanSurfaceColor
        shapeNode.lineWidth = surfaceWith
        return shapeNode
    }
}

