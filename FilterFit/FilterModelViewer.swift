import SwiftUI
import RealityKit
import UIKit

/// Builds the oil filter shown in the 3D viewer.
///
/// If `OilFilter.usdz` is bundled with the app, that model is used. Art made in
/// Unreal Engine (or any DCC tool) can be exported as USD/USDZ and dropped into
/// the app target under that name. Until then, a procedural placeholder is built
/// from RealityKit primitives so the viewer always shows something.
enum FilterModelLoader {
    static let bundledModelName = "OilFilter"

    /// Returns an entity scaled and centred so its largest dimension is about 0.3 m.
    static func makeModel() -> Entity {
        let raw = bundledModel() ?? placeholderModel()
        let bounds = raw.visualBounds(relativeTo: nil)
        let largest = max(bounds.extents.x, bounds.extents.y, bounds.extents.z)
        let pivot = Entity()
        guard largest > 0 else {
            pivot.addChild(raw)
            return pivot
        }
        let scale = 0.3 / largest
        raw.scale = SIMD3<Float>(repeating: scale)
        raw.position = -bounds.center * scale
        pivot.addChild(raw)
        return pivot
    }

    private static func bundledModel() -> Entity? {
        guard let url = Bundle.main.url(forResource: bundledModelName, withExtension: "usdz") else {
            return nil
        }
        return try? Entity.load(contentsOf: url)
    }

    /// A simple spin-on filter: orange can body, dark top cap, dark base plate and gasket.
    private static func placeholderModel() -> Entity {
        let root = Entity()

        let canColor = UIColor(red: 0.80, green: 0.42, blue: 0.12, alpha: 1)
        let darkColor = UIColor(white: 0.12, alpha: 1)

        let body = ModelEntity(
            mesh: .generateCylinder(height: 0.14, radius: 0.045),
            materials: [SimpleMaterial(color: canColor, roughness: 0.45, isMetallic: false)]
        )
        body.position = [0, 0, 0]

        let topCap = ModelEntity(
            mesh: .generateCylinder(height: 0.012, radius: 0.03),
            materials: [SimpleMaterial(color: darkColor, roughness: 0.6, isMetallic: false)]
        )
        topCap.position = [0, 0.076, 0]

        let basePlate = ModelEntity(
            mesh: .generateCylinder(height: 0.018, radius: 0.05),
            materials: [SimpleMaterial(color: darkColor, roughness: 0.7, isMetallic: false)]
        )
        basePlate.position = [0, -0.082, 0]

        root.addChild(body)
        root.addChild(topCap)
        root.addChild(basePlate)
        return root
    }
}

/// RealityKit view of the filter that rotates on drag and zooms on pinch.
struct FilterModelViewer: UIViewRepresentable {
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.environment.background = .color(.secondarySystemBackground)

        let anchor = AnchorEntity(world: .zero)

        let model = FilterModelLoader.makeModel()
        context.coordinator.pivot = model
        anchor.addChild(model)

        let camera = PerspectiveCamera()
        camera.position = [0, 0, 0.9]
        anchor.addChild(camera)

        let light = DirectionalLight()
        light.light.intensity = 2_500
        light.look(at: .zero, from: [0.4, 0.6, 0.8], relativeTo: nil)
        anchor.addChild(light)

        view.scene.addAnchor(anchor)

        let pan = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePan(_:))
        )
        let pinch = UIPinchGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePinch(_:))
        )
        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(pinch)

        return view
    }

    func updateUIView(_ uiView: ARView, context: Context) {}

    final class Coordinator: NSObject {
        var pivot: Entity?
        private var yaw: Float = 0
        private var pitch: Float = 0
        private var zoom: Float = 1
        private var pinchStartZoom: Float = 1

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            let translation = gesture.translation(in: gesture.view)
            gesture.setTranslation(.zero, in: gesture.view)
            yaw += Float(translation.x) * 0.01
            let limit = Float.pi / 2 - 0.1
            pitch = min(max(pitch + Float(translation.y) * 0.01, -limit), limit)
            applyTransform()
        }

        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            if gesture.state == .began {
                pinchStartZoom = zoom
            }
            zoom = min(max(pinchStartZoom * Float(gesture.scale), 0.5), 3)
            applyTransform()
        }

        private func applyTransform() {
            guard let pivot else { return }
            pivot.orientation = simd_quatf(angle: pitch, axis: [1, 0, 0])
                * simd_quatf(angle: yaw, axis: [0, 1, 0])
            pivot.scale = SIMD3<Float>(repeating: zoom)
        }
    }
}

/// Full-screen sheet holding the 3D viewer.
struct FilterModelSheet: View {
    @Environment(\.dismiss) private var dismiss

    let title: LocalizedStringKey

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                FilterModelViewer()
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                Text("Drag to rotate. Pinch to zoom.")
                    .font(.dyslexic(.footnote))
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// Card on the results screen that opens the 3D filter viewer.
struct FilterModelPreviewCard: View {
    @State private var isShowing3D = false

    var body: some View {
        Button {
            isShowing3D = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "cube.transparent")
                    .font(.dyslexic(.title2))
                    .foregroundStyle(AppColors.mainBlue)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("View 3D filter")
                        .font(.dyslexic(.headline))
                        .foregroundStyle(.primary)
                    Text("Rotate and zoom an oil filter model.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .ffCard(padding: 14, cornerRadius: 16)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $isShowing3D) {
            FilterModelSheet(title: "3D filter")
                .presentationDetents([.large])
        }
    }
}
