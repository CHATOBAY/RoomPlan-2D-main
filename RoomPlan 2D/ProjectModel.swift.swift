//
//  ProjectModel.swift
//  RoomPlan 2D
//

import Foundation
import RoomPlan

/// Un étage du projet
struct ProjectFloor: Identifiable {
    let id: UUID
    var name: String
    var capturedRoom: CapturedRoom?   // non-Hashable → exclu du hash/équatable
}

/// ⚠️ On fournit manuellement Equatable (sans capturedRoom)
extension ProjectFloor: Equatable {
    static func == (lhs: ProjectFloor, rhs: ProjectFloor) -> Bool {
        return lhs.id == rhs.id && lhs.name == rhs.name
    }
}

/// ⚠️ On fournit manuellement Hashable (sans capturedRoom)
extension ProjectFloor: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(name)
        // capturedRoom n’est PAS hashé (car non-Hashable)
    }
}

/// Modèle de projet complet
final class ProjectViewModel: ObservableObject {
    @Published var projectName: String
    @Published var floors: [ProjectFloor]

    init(projectName: String) {
        self.projectName = projectName
        self.floors = [
            ProjectFloor(id: UUID(), name: "RDC", capturedRoom: nil)
        ]
    }

    func addFloor(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        floors.append(ProjectFloor(id: UUID(), name: trimmed, capturedRoom: nil))
    }

    func removeFloors(at offsets: IndexSet) {
        floors.remove(atOffsets: offsets)
    }

    func setCapturedRoom(_ room: CapturedRoom, for floorID: UUID) {
        if let idx = floors.firstIndex(where: { $0.id == floorID }) {
            floors[idx].capturedRoom = room
        }
    }
}
