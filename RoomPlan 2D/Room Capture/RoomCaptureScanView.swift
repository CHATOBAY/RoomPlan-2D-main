//
//  RoomCaptureView.swift
//  RoomPlan 2D
//
//  Created by Dennis van Oosten on 24/02/2023.
//

import SwiftUI
import _SpriteKit_SwiftUI
import RoomPlan

// MARK: - Types export projet

/// Étape intermédiaire pour l’export : un étage + son CapturedRoom
struct ExportFloor {
    let name: String
    let room: CapturedRoom
}

// DTO pour le JSON envoyé à MagicDPE
private struct SurfaceDTO: Codable {
    let category: String
    let lengthMeters: Double
    let floorName: String
    let transformPosition: [Double]
    let transformEulerAngles: [Double]
}

private struct FloorDTO: Codable {
    let name: String
    let surfaces: [SurfaceDTO]
}

private struct ProjectDTO: Codable {
    let projectName: String
    let floors: [FloorDTO]
}

// MARK: - Fonctions utilitaires (surfaces → JSON / SVG)

/// Récupère toutes les surfaces intéressantes (sans les meubles)
func surfacesFor(room: CapturedRoom) -> [CapturedRoom.Surface] {
    return room.doors + room.openings + room.walls + room.windows
}

/// JSON complet projet + étages
func makeProjectJSON(projectName: String, floors: [ExportFloor]) throws -> Data {
    let floorDTOs: [FloorDTO] = floors.map { exportFloor in
        let surfaces = surfacesFor(room: exportFloor.room)

        let mapped = surfaces.map { s in
            SurfaceDTO(
                category: "\(s.category)",
                lengthMeters: Double(s.dimensions.x),
                floorName: exportFloor.name,
                transformPosition: [
                    Double(s.transform.position.x),
                    Double(s.transform.position.y),
                    Double(s.transform.position.z)
                ],
                transformEulerAngles: [
                    Double(s.transform.eulerAngles.x),
                    Double(s.transform.eulerAngles.y),
                    Double(s.transform.eulerAngles.z)
                ]
            )
        }

        return FloorDTO(name: exportFloor.name, surfaces: mapped)
    }

    let projectDTO = ProjectDTO(projectName: projectName, floors: floorDTOs)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted]
    return try encoder.encode(projectDTO)
}

/// SVG combiné, contenant toutes les surfaces de tous les étages.
/// Les étages partagent la même emprise au sol (pas de décalage graphique),
/// mais sont identifiables via les groupes <g id="FloorName">.
func makeProjectSVG(floors: [ExportFloor]) -> String {
    struct Line {
        var x1: Double
        var y1: Double
        var x2: Double
        var y2: Double
        var category: String
        var floorName: String
    }

    var allLines: [Line] = []

    for exportFloor in floors {
        let surfaces = surfacesFor(room: exportFloor.room)
        for s in surfaces {
            let lengthMeters = Double(s.dimensions.x)
            guard lengthMeters > 0 else { continue }

            let half = lengthMeters / 2.0

            // Utilise la rotation autour de l’axe Y (yaw)
            let yaw = Double(s.transform.eulerAngles.y)
            let cosA = cos(yaw)
            let sinA = sin(yaw)

            let centerX = Double(-s.transform.position.x) * Double(scalingFactor)
            let centerY = Double(s.transform.position.z) * Double(scalingFactor)

            let dx = half * Double(scalingFactor)

            let ax = centerX + (-dx * cosA)
            let ay = centerY + (-dx * sinA)
            let bx = centerX + (dx * cosA)
            let by = centerY + (dx * sinA)

            allLines.append(Line(
                x1: ax, y1: ay,
                x2: bx, y2: by,
                category: "\(s.category)",
                floorName: exportFloor.name
            ))
        }
    }

    guard !allLines.isEmpty else {
        return "<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>"
    }

    let minX = allLines.map { min($0.x1, $0.x2) }.min() ?? 0
    let maxX = allLines.map { max($0.x1, $0.x2) }.max() ?? 0
    let minY = allLines.map { min($0.y1, $0.y2) }.min() ?? 0
    let maxY = allLines.map { max($0.y1, $0.y2) }.max() ?? 0

    let width = maxX - minX
    let height = maxY - minY

    func svgLine(_ l: Line) -> String {
        // SVG : Y vers le bas, on inverse
        let x1 = l.x1 - minX
        let y1 = (maxY - l.y1)
        let x2 = l.x2 - minX
        let y2 = (maxY - l.y2)

        // Style : couleurs différentes selon category
        let strokeWidth: Double = 4.0
        let color: String
        if l.category.lowercased().contains("door") {
            // Assure que les portes sont bien visibles
            color = "#ff9900"
        } else if l.category.lowercased().contains("window") {
            color = "#00aaff"
        } else if l.category.lowercased().contains("opening") {
            color = "#ffffff"
        } else {
            color = "#000000"
        }

        return """
        <line x1="\(x1)" y1="\(y1)" x2="\(x2)" y2="\(y2)" stroke="\(color)" stroke-width="\(strokeWidth)" stroke-linecap="square" />
        """
    }

    // Regroupement par étage
    let floorsNames = Array(Set(allLines.map { $0.floorName }))
    let groupsSVG = floorsNames.map { floorName -> String in
        let lines = allLines.filter { $0.floorName == floorName }
        let s = lines.map(svgLine).joined(separator: "\n")
        return """
        <g id="\(floorName.replacingOccurrences(of: "\"", with: ""))">
        \(s)
        </g>
        """
    }.joined(separator: "\n")

    let svg = """
    <svg xmlns="http://www.w3.org/2000/svg" width="\(width)" height="\(height)" viewBox="0 0 \(width) \(height)">
    \(groupsSVG)
    </svg>
    """

    return svg
}

// Envoi HTTP vers MagicDPE (multipart)
// Tu peux garder la même URL côté PHP et adapter ton script pour accepter cette nouvelle structure JSON.
func sendExportToMagicDPE(projectName: String, jsonData: Data, svg: String) async throws {
    guard let url = URL(string: "https://magicdpe.com/getplan/getit.php") else {
        throw URLError(.badURL)
    }

    var request = URLRequest(url: url)
    request.httpMethod = "POST"

    let boundary = "----MagicDPEBoundary\(UUID().uuidString)"
    request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

    var body = Data()

    func appendField(name: String, value: String) {
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(value)\r\n".data(using: .utf8)!)
    }

    func appendFileField(name: String, filename: String, mimeType: String, data: Data) {
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        body.append(data)
        body.append("\r\n".data(using: .utf8)!)
    }

    appendField(name: "project_name", value: projectName)
    appendField(name: "export_type", value: "multi_floor_v1")

    appendFileField(name: "project_data", filename: "project.json",
                    mimeType: "application/json", data: jsonData)

    if let svgData = svg.data(using: .utf8) {
        appendFileField(name: "floorplan_svg", filename: "project.svg",
                        mimeType: "image/svg+xml", data: svgData)
    }

    body.append("--\(boundary)--\r\n".data(using: .utf8)!)
    request.httpBody = body

    _ = try await URLSession.shared.data(for: request)
}

// MARK: - Vue de scan pour un étage

struct RoomCaptureScanView: View {
    private let model = RoomCaptureModel.shared

    let projectName: String
    let floorID: UUID
    let floorName: String
    let existingRoom: CapturedRoom?
    let onSave: (CapturedRoom) -> Void

    @State private var isScanning = false
    @State private var isShowingFloorPlan = false
    @State private var currentRoom: CapturedRoom?

    var body: some View {
        ZStack {
            RoomCaptureRepresentable()
                .ignoresSafeArea()

            VStack {
                HStack {
                    VStack(alignment: .leading) {
                        Text(projectName)
                            .font(.headline)
                            .foregroundColor(.white)
                        Text("Étage : \(floorName)")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    Spacer()
                }
                .padding()
                .background(Color.black.opacity(0.4))

                Spacer()

                Button(isScanning ? "Terminer le scan" : "Afficher le plan 2D") {
                    if isScanning {
                        stopSession()
                    } else {
                        // Si on a déjà un scan (ancien ou nouveau), on affiche le plan 2D
                        currentRoom = model.finalRoom ?? existingRoom
                        if currentRoom != nil {
                            isShowingFloorPlan = true
                        }
                    }
                }
                .padding()
                .background(Color.accentColor)
                .foregroundColor(.white)
                .clipShape(Capsule())
                .fontWeight(.bold)
                .padding(.bottom)
            }
        }
        .onAppear {
            startSession()
            currentRoom = existingRoom
        }
        .onDisappear {
            // Sécurité : on arrête la session quand on quitte l’écran
            model.stopSession()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .fullScreenCover(isPresented: $isShowingFloorPlan) {
            if let room = currentRoom {
                FloorPlan2DContainerView(
                    capturedRoom: room,
                    projectName: projectName,
                    floorName: floorName,
                    onExportSingleFloor: { svg in
                        // Utilisé si tu veux un export "étage seul" plus tard
                    }
                )
                .ignoresSafeArea()
                .onDisappear {
                    // Sauvegarde l’étage dans le projet parent
                    onSave(room)
                }
            } else {
                VStack {
                    Text("Aucune donnée de scan disponible.")
                    Button("Fermer") {
                        isShowingFloorPlan = false
                    }
                }
            }
        }
    }

    private func startSession() {
        isScanning = true
        model.startSession()
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func stopSession() {
        isScanning = false
        model.stopSession()
        UIApplication.shared.isIdleTimerDisabled = false

        if let room = model.finalRoom {
            currentRoom = room
            onSave(room)
        }
    }
}

// Conteneur pour l’affichage SpriteKit du plan 2D d’un étage
struct FloorPlan2DContainerView: View {
    let capturedRoom: CapturedRoom
    let projectName: String
    let floorName: String
    var onExportSingleFloor: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .top) {
            SpriteView(scene: FloorPlanScene(capturedRoom: capturedRoom))
                .ignoresSafeArea()

            VStack {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(projectName)
                            .font(.headline)
                            .foregroundColor(.white)
                        Text("Étage : \(floorName)")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                    }

                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }
                .padding()
                .background(Color.black.opacity(0.5))

                Spacer()
            }
        }
    }
}

