// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import SebbuMinpack
import Testing

@Suite("Root solver tests")
struct RootSolverTests {
    @Test
    func oneDimensionalRoot() throws {
        let result = try Minpack.solve(initialGuess: [1.0]) { x, f in f[0] = x[0] * x[0] - 2 }
        #expect(result.isConverged && result.jacobianEvaluations == nil)
        #expect(Swift.abs(result.solution[0] - Double(2).squareRoot()) < 1e-8)
        #expect(result.residualNorm < 1e-8)
    }
    
    @Test
    func coupledRootsWithBothJacobians() throws {
        let initial = [1.0, 1.0]
        let residuals: Minpack.ResidualFunction = { x, f in
            #expect(x.count == 2 && f.count == 2)
            f[0] = x[0] * x[0] + x[1] - 4
            f[1] = x[0] + x[1] * x[1] - 4
        }
        let numerical = try Minpack.solve(initialGuess: initial.span, residuals: residuals)
        let analytic = try Minpack.solve(initialGuess: initial.span, residuals: residuals) { x, j in
            #expect(j.count == 4)
            j[0, 0] = 2 * x[0]
            j[1, 0] = 1
            j[0, 1] = 1
            j[1, 1] = 2 * x[1]
        }
        #expect(numerical.isConverged && analytic.isConverged)
        #expect(numerical.residualNorm < 1e-7 && analytic.residualNorm < 1e-7)
        #expect(Swift.abs(numerical.solution[0] - analytic.solution[0]) < 1e-8)
        #expect((analytic.jacobianEvaluations ?? 0) > 0)
        let arrayAnalytic = try Minpack.solve(
            initialGuess: [1.0],
            residuals: { x, f in f[0] = x[0] - 3 }, jacobian: { _, j in j[0, 0] = 1 })
        #expect(Swift.abs(arrayAnalytic.solution[0] - 3) < 1e-12)
    }
    
    @Test
    func nonsymmetricRootJacobianUsesColumns() throws {
        let result = try Minpack.solve(
            initialGuess: [0, 0],
            residuals: { x, f in
                f[0] = x[0] + 2 * x[1] - 5
                f[1] = 3 * x[0] + 4 * x[1] - 11
            },
            jacobian: { _, j in
                j[0, 0] = 1
                j[1, 0] = 3
                j[0, 1] = 2
                j[1, 1] = 4
            }
        )
        #expect(Swift.abs(result.solution[0] - 1) < 1e-8)
        #expect(Swift.abs(result.solution[1] - 2) < 1e-8)
    }
}
