import SwiftUI
import MetalKit

/// Визуализатор рисуется Metal'ом напрямую из уровнӗ FFT — без SwiftUI-перерисовок.
struct MetalVisualizerView: UIViewRepresentable {
    let state: VisualizerState
    var height: CGFloat = 20

    func makeCoordinator() -> Renderer {
        Renderer(state: state)
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        view.delegate = context.coordinator
        view.preferredFramesPerSecond = 60
        view.isPaused = false
        view.enableSetNeedsDisplay = false
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.backgroundColor = .clear
        view.layer.isOpaque = false
        return view
    }

    func updateUIView(_ uiView: MTKView, context: Context) {}

    final class Renderer: NSObject, MTKViewDelegate {
        private struct Vertex {
            var position: SIMD2<Float>
            var color: SIMD4<Float>
        }

        private let state: VisualizerState
        private let device: MTLDevice?
        private let commandQueue: MTLCommandQueue?
        private let pipeline: MTLRenderPipelineState?
        private let vertexBuffer: MTLBuffer?

        init(state: VisualizerState) {
            self.state = state
            let device = MTLCreateSystemDefaultDevice()
            self.device = device
            self.commandQueue = device?.makeCommandQueue()

            var pipeline: MTLRenderPipelineState?
            if let device,
               let library = try? device.makeLibrary(source: Self.shader, options: nil),
               let vertex = library.makeFunction(name: "vertex_main"),
               let fragment = library.makeFunction(name: "fragment_main") {
                let descriptor = MTLRenderPipelineDescriptor()
                descriptor.vertexFunction = vertex
                descriptor.fragmentFunction = fragment
                descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
                descriptor.colorAttachments[0].isBlendingEnabled = true
                descriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
                descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
                pipeline = try? device.makeRenderPipelineState(descriptor: descriptor)
            }
            self.pipeline = pipeline
            self.vertexBuffer = device?.makeBuffer(
                length: 6 * 4 * MemoryLayout<Vertex>.stride,
                options: .storageModeShared
            )
            super.init()
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let pipeline, let buffer = vertexBuffer,
                  let pass = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable else { return }

            let width = max(view.bounds.width, 1)
            let height = max(view.bounds.height, 1)
            let levels = state.levels
            var vertices: [Vertex] = []
            vertices.reserveCapacity(24)

            for index in 0..<6 {
                let level = index < levels.count ? levels[index] : 0.05
                let half = max(2, min(height / 2, height / 2 * CGFloat(level)))
                let centerX = (CGFloat(index) + 0.5) * width / 6
                let barWidth: CGFloat = 3
                let x0 = Float((centerX - barWidth / 2) / width * 2 - 1)
                let x1 = Float((centerX + barWidth / 2) / width * 2 - 1)
                let yTop = Float(half * 2 / height)
                let yBottom = -yTop
                let white = SIMD4<Float>(1, 1, 1, 1)
                vertices.append(Vertex(position: SIMD2<Float>(x0, yTop), color: white))
                vertices.append(Vertex(position: SIMD2<Float>(x1, yTop), color: white))
                vertices.append(Vertex(position: SIMD2<Float>(x0, yBottom), color: white))
                vertices.append(Vertex(position: SIMD2<Float>(x1, yBottom), color: white))
            }
            vertices.withUnsafeBytes { raw in
                memcpy(buffer.contents(), raw.baseAddress, vertices.count * MemoryLayout<Vertex>.stride)
            }

            guard let commandBuffer = commandQueue?.makeCommandBuffer(),
                  let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else { return }
            encoder.setRenderPipelineState(pipeline)
            encoder.setVertexBuffer(buffer, offset: 0, index: 0)
            for index in 0..<6 {
                encoder.drawPrimitives(type: MTLPrimitiveType.triangleStrip, vertexStart: index * 4, vertexCount: 4)
            }
            encoder.endEncoding()
            commandBuffer.present(drawable)
            commandBuffer.commit()
        }

        private static let shader = """
        #include <metal_stdlib>
        using namespace metal;

        struct Vertex {
            float2 position [[attribute(0)]];
            float4 color [[attribute(1)]];
        };

        struct VertexOut {
            float4 position [[position]];
            float4 color;
        };

        vertex VertexOut vertex_main(const device Vertex *vertices [[buffer(0)]], uint vid [[vertex_id]]) {
            VertexOut out;
            out.position = float4(vertices[vid].position, 0.0, 1.0);
            out.color = vertices[vid].color;
            return out;
        }

        fragment float4 fragment_main(VertexOut in [[stage_in]]) {
            return in.color;
        }
        """
    }
}
