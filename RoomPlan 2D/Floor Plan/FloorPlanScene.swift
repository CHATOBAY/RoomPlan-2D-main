//
//  FloorPlanScene.swift
//  RoomPlan 2D
//
//  Created by Dennis van Oosten on 10/03/2023.
//

import RoomPlan
import SpriteKit
import UIKit

class FloorPlanScene: SKScene {

    // MARK: - Properties

    private let surfaces: [CapturedRoom.Surface]

    // MARK: - Init

    init(capturedRoom: CapturedRoom) {
        // On ne dessine QUE les surfaces (murs, portes, fenêtres, ouvertures)
        self.surfaces = capturedRoom.doors
            + capturedRoom.openings
            + capturedRoom.walls
            + capturedRoom.windows

        super.init(size: CGSize(width: 1500, height: 1500))

        self.scaleMode = .aspectFill
        self.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        self.backgroundColor = floorPlanBackgroundColor

        addCamera()
        drawSurfaces()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        let panGestureRecognizer = UIPanGestureRecognizer()
        panGestureRecognizer.addTarget(self, action: #selector(panGestureAction(_:)))
        view.addGestureRecognizer(panGestureRecognizer)

        let pinchGestureRecognizer = UIPinchGestureRecognizer()
        pinchGestureRecognizer.addTarget(self, action: #selector(pinchGestureAction(_:)))
        view.addGestureRecognizer(pinchGestureRecognizer)

        let rotationGestureRecognizer = UIRotationGestureRecognizer()
        rotationGestureRecognizer.addTarget(self, action: #selector(rotationGestureAction(_:)))
        view.addGestureRecognizer(rotationGestureRecognizer)
    }

    // MARK: - Draw

    private func drawSurfaces() {
        for surface in surfaces {
            let surfaceNode = FloorPlanSurface(capturedSurface: surface)
            addChild(surfaceNode)
        }
    }

    // MARK: - Camera

    private func addCamera() {
        let cameraNode = SKCameraNode()
        addChild(cameraNode)
        self.camera = cameraNode
    }

    private var previousCameraScale = CGFloat()
    private var previousCameraPosition = CGPoint()
    private var previousCameraRotation = CGFloat()

    // Pan
    @objc private func panGestureAction(_ sender: UIPanGestureRecognizer) {
        guard let camera = self.camera else { return }

        if sender.state == .began {
            previousCameraPosition = camera.position
        }

        let translationScale = camera.xScale
        let panTranslation = sender.translation(in: self.view)

        let newCameraPosition = CGPoint(
            x: previousCameraPosition.x + panTranslation.x * -translationScale,
            y: previousCameraPosition.y + panTranslation.y * translationScale
        )

        camera.position = newCameraPosition
    }

    // Zoom
    @objc private func pinchGestureAction(_ sender: UIPinchGestureRecognizer) {
        guard let camera = self.camera else { return }

        if sender.state == .began {
            previousCameraScale = camera.xScale
        }

        let newScale = previousCameraScale * 1 / sender.scale
        camera.setScale(max(0.1, min(newScale, 5.0)))
    }

    // Rotation du plan
    @objc private func rotationGestureAction(_ sender: UIRotationGestureRecognizer) {
        guard let camera = self.camera else { return }

        if sender.state == .began {
            previousCameraRotation = camera.zRotation
        }

        camera.zRotation = previousCameraRotation - sender.rotation
    }
}

