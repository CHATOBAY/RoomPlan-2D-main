//
//  DrawParameters.swift
//  RoomPlan 2D
//
//  Created by Dennis van Oosten on 12/03/2023.
//

import UIKit

// Universal scaling factor
let scalingFactor: CGFloat = 200

// Colors
let floorPlanBackgroundColor = UIColor(named: "BackgroundColor")!
let floorPlanSurfaceColor = UIColor(named: "AccentColor")!

// NEW: style pour les labels de dimensions
let dimensionLabelBackgroundColor = UIColor.black.withAlphaComponent(0.7)
let dimensionLabelTextColor = UIColor.white
let dimensionLabelBorderColor = UIColor.white.withAlphaComponent(0.9)

// Surface widths
let surfaceWith: CGFloat = 16.0
let hideSurfaceWith: CGFloat = 20.0

// Other widths
let windowWidth: CGFloat = 8.0
let doorArcWidth: CGFloat = 8.0
let objectOutlineWidth: CGFloat = 8.0

// zPositions
let hideSurfaceZPosition: CGFloat = 1

let windowZPosition: CGFloat = 10

let doorZPosition: CGFloat = 20
let doorArcZPosition: CGFloat = 21

let objectZPosition: CGFloat = 30
let objectOutlineZPosition: CGFloat = 31

