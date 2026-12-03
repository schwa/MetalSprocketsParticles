import Metal
import MetalSprockets
@testable import MetalSprocketsParticles
import MetalSprocketsParticlesShaders
import simd
import Testing

@Suite(.serialized, .requiresMetal4)
struct TurbulenceOriginTests {
    /// Particle offsets from `origin` after a few steps of turbulence, with the emitter transformed to `origin`.
    func offsets(origin: SIMD3<Float>) throws -> [SIMD3<Float>] {
        let runner = try Runner()
        var transform = matrix_identity_float4x4
        transform.columns.3 = SIMD4(origin, 1)
        let emitter = EmitterModules.standard(position: .zero, shape: .sphere(radius: 0.5), velocity: .zero, spread: 0, gravity: .zero, lifetime: 10...10, birthRate: 0)
        let system = try ParticleSystemRuntime(device: runner.device, capacity: 64, modules: emitter, seed: 4)
        system.forceFields = [.turbulence(strength: 5, scale: 1.3, speed: 0.5)]
        try runner.run(try system.simulate(deltaTime: 1.0 / 60.0, transforms: [transform]))
        system.burst(64)
        for _ in 0..<10 {
            try runner.run(try system.simulate(deltaTime: 1.0 / 60.0, transforms: [transform]))
        }
        let pointer = system.buffer.contents().bindMemory(to: Particle.self, capacity: system.capacity)
        return UnsafeBufferPointer(start: pointer, count: system.capacity).map { SIMD3($0.position.x, $0.position.y, $0.position.z) - origin }
    }

    @Test func turbulenceDoesNotDependOnEmitterPosition() throws {
        let here = try offsets(origin: .zero)
        let there = try offsets(origin: [37, 0, 0])
        let moved = here.map { simd_length($0) }.reduce(0, +)
        #expect(moved > 0)
        for (a, b) in zip(here, there) {
            #expect(simd_distance(a, b) < 1e-3)
        }
    }
}
