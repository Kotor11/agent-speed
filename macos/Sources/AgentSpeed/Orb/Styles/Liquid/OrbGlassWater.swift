#if compiler(>=6.2)
import AgentSpeedOrbModel
import AppKit
import SwiftUI

/// The same surface used to clip the Metal readout, in canvas points (y down).
struct OrbWaterShape: Shape, Equatable {
    var frame: SIMD4<Float>
    var surface: SIMD4<Float>
    var phases: SIMD4<Float>
    let ripple0, ripple1, ripple2, ripple3: SIMD4<Float>
    var scale: CGFloat

    init(_ u: OrbLiquidUniforms, scale: CGFloat) {
        frame = u.frame
        surface = u.surface
        phases = u.surface.y == 0 && u.surface.z == 0 ? .zero : u.phases
        (ripple0, ripple1, ripple2, ripple3) = (u.ripple0, u.ripple1, u.ripple2, u.ripple3)
        self.scale = scale
    }

    func path(in rect: CGRect) -> Path {
        let r = Double(frame.w), s = Double(frame.z)
        guard s > 0, r > 0 else { return Path() }
        let cx = rect.midX, cy = rect.midY
        let radius = r * scale
        let circle = Path(ellipseIn: CGRect(x: cx - radius, y: cy - radius, width: 2 * radius, height: 2 * radius))
        let phases = SIMD4<Double>(phases)
        let waves = [ripple0, ripple1, ripple2, ripple3].filter { $0.w > 0 }
        let segments = max(2, Int(ceil(radius))) // at most two points between samples on the x axis
        var water = Path()
        for index in 0...segments {
            let x = r * (2 * Double(index) / Double(segments) - 1)
            var y = Double(surface.x - frame.y) + LiquidMath.wave(x: x, diameter: s,
                amplitude: Double(surface.y) / s, chop: Double(surface.z) / s, phases: phases)
            for ripple in waves {
                let d = abs(x + Double(frame.x - ripple.x)) - Double(ripple.y)
                y -= Double(ripple.z) * exp(-pow(d / (0.075 * s), 2)) * cos(2 * .pi * d / (0.1 * s))
            }
            let p = CGPoint(x: cx + scale * x, y: cy + scale * y)
            if index == 0 { water.move(to: p) } else { water.addLine(to: p) }
        }
        water.addLine(to: CGPoint(x: cx + radius, y: cy + radius))
        water.addLine(to: CGPoint(x: cx - radius, y: cy + radius))
        water.closeSubpath()
        return water.intersection(circle)
    }
}

@available(macOS 26.0, *)
struct OrbGlassWater: View {
    var shape: OrbWaterShape
    var body: some View {
        // Tint follows the waterline. A translucent fill keeps the hue visible on
        // pale backgrounds even at the minimum orb opacity.
        let teal = Color(red: 0.0, green: 0.81, blue: 0.69)
        Color.clear.glassEffect(.regular.tint(teal.opacity(0.80)), in: shape)
            .overlay { shape.fill(teal.opacity(0.52)) }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
#endif
