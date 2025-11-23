//
//  WelcomeView.swift
//  RoomPlan 2D
//
//  Created by Dennis van Oosten on 24/02/2023.
//

import SwiftUI

struct WelcomeView: View {
    @State private var projectName: String = ""
    @State private var goToProject = false

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "house")
                .imageScale(.large)
                .foregroundColor(.accentColor)
                .padding(.bottom, 8)

            Text("RoomPlan 2D")
                .font(.title)
                .fontWeight(.bold)

            Text("Crée un projet, scanne un ou plusieurs étages et génère un plan 2D avec dimensions.")
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Spacer().frame(height: 40)

            VStack(alignment: .leading, spacing: 12) {
                Text("Informations projet")
                    .font(.headline)

                TextField("Nom du projet (ex : Villa Martin)", text: $projectName)
                    .textFieldStyle(.roundedBorder)
            }
            .padding(.horizontal)

            Spacer().frame(height: 30)

            Button {
                goToProject = true
            } label: {
                Text("Créer le projet et gérer les étages")
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(projectName.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.accentColor)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                    .fontWeight(.bold)
                    .padding(.horizontal)
            }
            .disabled(projectName.trimmingCharacters(in: .whitespaces).isEmpty)

            Spacer()
        }
        .navigationDestination(isPresented: $goToProject) {
            ProjectView(projectName: projectName.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}

struct ProjectView: View {
    @StateObject private var viewModel: ProjectViewModel
    @State private var newFloorName: String = ""
    @State private var isExporting = false
    @State private var exportStatus: String?

    init(projectName: String) {
        _viewModel = StateObject(wrappedValue: ProjectViewModel(projectName: projectName))
    }

    var body: some View {
        List {
            Section("Étages") {
                ForEach(viewModel.floors) { floor in
                    NavigationLink {
                        RoomCaptureScanView(
                            projectName: viewModel.projectName,
                            floorID: floor.id,
                            floorName: floor.name,
                            existingRoom: floor.capturedRoom
                        ) { room in
                            viewModel.setCapturedRoom(room, for: floor.id)
                        }
                    } label: {
                        HStack {
                            Text(floor.name)
                            Spacer()
                            if floor.capturedRoom != nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            } else {
                                Image(systemName: "circle.dashed")
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                }
                .onDelete(perform: viewModel.removeFloors)
            }

            Section("Ajouter un étage") {
                HStack {
                    TextField("Nom de l’étage (ex : R+1)", text: $newFloorName)
                    Button("Ajouter") {
                        viewModel.addFloor(name: newFloorName)
                        newFloorName = ""
                    }
                    .disabled(newFloorName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }

            if let exportStatus {
                Section {
                    Text(exportStatus)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle(viewModel.projectName)
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                Button {
                    Task {
                        await exportProject()
                    }
                } label: {
                    HStack {
                        if isExporting {
                            ProgressView()
                        }
                        Text("Exporter le projet vers MagicDPE")
                    }
                }
                .disabled(
                    isExporting ||
                    !viewModel.floors.contains(where: { $0.capturedRoom != nil })
                )
            }
        }
    }

    // MARK: - Export de tout le projet (tous les étages)

    private func exportProject() async {
        let floorsWithRooms: [ExportFloor] = viewModel.floors.compactMap { floor in
            guard let room = floor.capturedRoom else { return nil }
            return ExportFloor(name: floor.name, room: room)
        }

        guard !floorsWithRooms.isEmpty else {
            exportStatus = "Aucun étage scanné à exporter."
            return
        }

        isExporting = true
        exportStatus = "Export en cours..."
        defer { isExporting = false }

        do {
            let jsonData = try makeProjectJSON(projectName: viewModel.projectName,
                                               floors: floorsWithRooms)
            let svgString = makeProjectSVG(floors: floorsWithRooms)

            try await sendExportToMagicDPE(
                projectName: viewModel.projectName,
                jsonData: jsonData,
                svg: svgString
            )

            exportStatus = "Export projet OK ✅"
        } catch {
            exportStatus = "Échec export : \(error.localizedDescription)"
        }
    }
}

struct WelcomeView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            WelcomeView()
        }
    }
}

