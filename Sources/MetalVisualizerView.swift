import SwiftUI
import MetalKit

/// Визуализатор рисуется Metal'ом напрямую из уровней FFT — без SwiftUI-перерисовок.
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
            var uv: SIMD2<Float>
            var barHeight: Float
        }

        private let state: VisualizerState
        private let device: MTLDevice?
        private let commandQueue: MTLCommandQueue?
        private let pipeline: MTLRenderPipelineState?
        private let vertexBuffer: MTLBuffer?
        private let uniformBuffer: MTLBuffer?
        private var smoothed: [Float] = Array(repeating: 0.05, count: 6)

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
            self.uniformBuffer = device?.makeBuffer(
                length: MemoryLayout<SIMD2<Float>>.stride,
                options: .storageModeShared
            )
            super.init()
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let pipeline, let verticesBuffer = vertexBuffer, let uniforms = uniformBuffer,
                  let pass = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable else { return }

            let width = max(view.bounds.width, 1)
            let height = max(view.bounds.height, 1)
            let levels = state.levels
            for i in 0..<6 {
                let target = i < levels.count ? levels[i] : 0.05
                smoothed[i] += (target - smoothed[i]) * 0.35
            }
            let barWidth: CGFloat = 4
            var vertices: [Vertex] = []
            vertices.reserveCapacity(24)

            for index in 0..<6 {
                let level = smoothed[index]
                let half = max(2, min(height / 2, height / 2 * CGFloat(level)))
                let centerX = (CGFloat(index) + 0.5) * width / 6
                let x0 = Float((centerX - barWidth / 2) / width * 2 - 1)
                let x1 = Float((centerX + barWidth / 2) / width * 2 - 1)
                let yTop = Float(half * 2 / height)
                let yBottom = -yTop
                let pixelHeight = Float(half * 2)
                vertices.append(Vertex(position: SIMD2<Float>(x0, yTop), uv: SIMD2<Float>(0, 0), barHeight: pixelHeight))
                vertices.append(Vertex(position: SIMD2<Float>(x1, yTop), uv: SIMD2<Float>(1, 0), barHeight: pixelHeight))
                vertices.append(Vertex(position: SIMD2<Float>(x0, yBottom), uv: SIMD2<Float>(0, 1), barHeight: pixelHeight))
                vertices.append(Vertex(position: SIMD2<Float>(x1, yBottom), uv: SIMD2<Float>(1, 1), barHeight: pixelHeight))
            }
            let uniform = SIMD2<Float>(Float(barWidth), 0)
            uniforms.contents().storeBytes(of: uniform, as: SIMD2<Float>.self)
            vertices.withUnsafeBytes { raw in
                memcpy(verticesBuffer.contents(), raw.baseAddress, vertices.count * MemoryLayout<Vertex>.stride)
            }

            guard let commandBuffer = commandQueue?.makeCommandBuffer(),
                  let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else { return }
            encoder.setRenderPipelineState(pipeline)
            encoder.setVertexBuffer(verticesBuffer, offset: 0, index: 0)
            encoder.setVertexBuffer(uniforms, offset: 0, index: 1)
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
            float2 uv [[attribute(1)]];
            float barHeight [[attribute(2)]];
        };

        struct Uniforms {
            float barWidth;
        };

        struct VertexOut {
            float4 position [[position]];
            float2 uv;
            float barWidth;
            float barHeight;
        };

        vertex VertexOut vertex_main(const device Vertex *vertices [[buffer(0)]],
                                     constant Uniforms &uniforms [[buffer(1)]],
                                     uint vid [[vertex_id]]) {
            VertexOut out;
            out.position = float4(vertices[vid].position, 0.0, 1.0);
            out.uv = vertices[vid].uv;
            out.barWidth = uniforms.barWidth;
            out.barHeight = vertices[vid].barHeight;
            return out;
        }

        fragment float4 fragment_main(VertexOut in [[stage_in]]) {
            float2 barSize = float2(in.barWidth, in.barHeight);
            float radius = in.barWidth * 0.5;
            float2 point = in.uv * barSize;
            float2 halfSize = barSize * 0.5;
            float2 delta = abs(point - halfSize) - (halfSize - float2(radius));
            float distance = length(max(delta, 0.0)) + min(max(delta.x, delta.y), 0.0) - radius;
            float alpha = 1.0 - smoothstep(-1.0, 1.0, distance);
            return float4(1.0, 1.0, 1.0, alpha);
        }
        """
    }
}
