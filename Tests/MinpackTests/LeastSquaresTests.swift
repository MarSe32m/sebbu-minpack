// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import SebbuMinpack
import Testing

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(ucrt)
import ucrt
#endif

@Suite("Least squares tests")
struct LeastSquaresTests {
    @Test
    func overdeterminedLinearFit() throws {
        let t = [0.0, 1, 2, 3]
        let y = [2.0, 1, 6, 7]
        let residuals: Minpack.ResidualFunction = { x, f in
            #expect(x.count == 2 && f.count == 4)
            for i in 0..<4 { f[i] = x[0] + x[1] * t[i] - y[i] }
        }
        var jacobianCalls = 0
        let jacobian: Minpack.JacobianFunction = { _, j in
            jacobianCalls += 1
            #expect(j.count == 8)
            for row in 0..<4 {
                j[row, 0] = 1
                j[row, 1] = t[row]
            }
        }
        let initial = [0.0, 0.0]
        let numerical = try Minpack.leastSquares(initialGuess: initial.span, residualCount: 4, residuals: residuals)
        let analytic = try Minpack.leastSquares(initialGuess: initial.span, residualCount: 4, residuals: residuals, jacobian: jacobian)
        for result in [numerical, analytic] {
            #expect(result.isConverged)
            #expect(Swift.abs(result.solution[0] - 1) < 1e-6 && Swift.abs(result.solution[1] - 2) < 1e-6)
            #expect(Swift.abs(result.cost - 3) < 1e-10)
            #expect(Swift.abs(result.cost - result.residuals.reduce(0) { $0 + 0.5 * $1 * $1 }) < 1e-12)
        }
        #expect(analytic.jacobianEvaluations == jacobianCalls)
        #expect(numerical.jacobianEvaluations == nil)
    }
    
    @Test
    func nonlinearExponentialFit() throws {
        let times = [0.0, 0.2, 0.5, 1, 1.5, 2, 3, 4]
        let observations = times.map { 2.5 * exp(-0.7 * $0) }
        let residuals: Minpack.ResidualFunction = { x, f in
            for i in times.indices { f[i] = x[0] * exp(-x[1] * times[i]) - observations[i] }
        }
        let numerical = try Minpack.leastSquares(initialGuess: [1.0, 0.5], residualCount: times.count, residuals: residuals)
        let analytic = try Minpack.leastSquares(initialGuess: [1.0, 0.5], residualCount: times.count, residuals: residuals) { x, j in
            for i in times.indices {
                j[i, 0] = exp(-x[1] * times[i])
                j[i, 1] = -x[0] * times[i] * exp(-x[1] * times[i])
            }
        }
        for result in [numerical, analytic] {
            #expect(result.isConverged)
            #expect(Swift.abs(result.solution[0] - 2.5) < 1e-6 && Swift.abs(result.solution[1] - 0.7) < 1e-6)
            #expect(result.cost < 1e-16)
        }
    }
    
    @Test
    func rankDeficientFit() throws {
        let result = try Minpack.leastSquares(initialGuess: [0, 0], residualCount: 3) { x, f in
            for i in 0..<3 { f[i] = Double(i + 1) * (x[0] + x[1] - 2) }
        }
        #expect(result.cost < 1e-12)
        #expect(Swift.abs(result.solution[0] + result.solution[1] - 2) < 1e-6)
    }
    
    @Test
    func exactZeroCostAndNonzeroOrthogonalResidual() throws {
        let exact = try Minpack.leastSquares(initialGuess: [3.0], residualCount: 1, residuals: { x, f in f[0] = x[0] - 3 }, jacobian: { _, j in j[0, 0] = 1 })
        #expect(exact.cost == 0)
        let constant = try Minpack.leastSquares(
            initialGuess: [1.0],
            residualCount: 2,
            residuals: { _, f in
                f[0] = 3
                f[1] = 4
            },
            jacobian: { _, j in
                j[0, 0] = 0
                j[1, 0] = 0
            })
        #expect(constant.termination == .converged(.orthogonality))
        #expect(constant.rawInfo == 4 && constant.cost == 12.5)
    }
}
