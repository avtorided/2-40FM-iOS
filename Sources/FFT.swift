import Foundation

private struct Complex {
    var re: Float
    var im: Float

    static func + (lhs: Complex, rhs: Complex) -> Complex {
        Complex(re: lhs.re + rhs.re, im: lhs.im + rhs.im)
    }

    static func - (lhs: Complex, rhs: Complex) -> Complex {
        Complex(re: lhs.re - rhs.re, im: lhs.im - rhs.im)
    }

    static func * (lhs: Complex, rhs: Complex) -> Complex {
        Complex(re: lhs.re * rhs.re - lhs.im * rhs.im,
                im: lhs.re * rhs.im + lhs.im * rhs.re)
    }
}

/// Небольшой итеративный radix-2 FFT без внешних зависимостей.
enum FFT {
    static func magnitudes(_ input: [Float]) -> [Float] {
        var n = 1
        while n < input.count { n *= 2 }

        var real = input + [Float](repeating: 0, count: n - input.count)
        var imag = [Float](repeating: 0, count: n)

        var j = 0
        for i in 1..<n {
            var bit = n >> 1
            while (j & bit) != 0 {
                j ^= bit
                bit >>= 1
            }
            j ^= bit
            if i < j {
                real.swapAt(i, j)
                imag.swapAt(i, j)
            }
        }

        var length = 2
        while length <= n {
            let angle = -2 * Float.pi / Float(length)
            let step = Complex(re: cos(angle), im: sin(angle))
            var start = 0
            while start < n {
                let half = length / 2
                var twiddle = Complex(re: 1, im: 0)
                for k in 0..<half {
                    let u = Complex(re: real[start + k], im: imag[start + k])
                    let v = Complex(re: real[start + k + half], im: imag[start + k + half]) * twiddle
                    let sum = u + v
                    let difference = u - v
                    real[start + k] = sum.re
                    imag[start + k] = sum.im
                    real[start + k + half] = difference.re
                    imag[start + k + half] = difference.im
                    twiddle = twiddle * step
                }
                start += length
            }
            length *= 2
        }

        return (0..<(n / 2)).map {
            sqrt(real[$0] * real[$0] + imag[$0] * imag[$0]) / Float(n)
        }
    }
}
