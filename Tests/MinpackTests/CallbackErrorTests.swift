// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import Testing
@testable import SebbuMinpack

@Suite("Callback error tests")
struct CallbackErrorTests {
    private enum TestError: Error, Equatable {
        case residual(Int)
        case jacobian(Int)
    }
    
    @Test
    func rethrowsResidualErrorsForEveryCoreAlgorithm() throws {
        let throwing: Minpack.ResidualFunction = { _, _ in throw TestError.residual(42) }
        let jacobian: Minpack.JacobianFunction = { _, j in j[0, 0] = 1 }
        #expect(throws: TestError.residual(42)) {
            try Minpack.solve(initialGuess: [1], residuals: throwing)
        }
        #expect(throws: TestError.residual(42)) {
            try Minpack.solve(initialGuess: [1], residuals: throwing, jacobian: jacobian)
        }
        #expect(throws: TestError.residual(42)) {
            try Minpack.leastSquares(initialGuess: [1], residualCount: 1, residuals: throwing)
        }
        #expect(throws: TestError.residual(42)) {
            try Minpack.leastSquares(initialGuess: [1], residualCount: 1, residuals: throwing, jacobian: jacobian)
        }
        let recovered = try Minpack.solve(initialGuess: [0]) { x, f in f[0] = x[0] - 1 }
        #expect(recovered.isConverged)
    }
    
    @Test
    func rethrowsJacobianAndNumericalPerturbationErrors() {
        let residuals: Minpack.ResidualFunction = { x, f in f[0] = x[0] * x[0] - 2 }
        let jacobian: Minpack.JacobianFunction = { _, _ in throw TestError.jacobian(17) }
        #expect(throws: TestError.jacobian(17)) {
            try Minpack.solve(initialGuess: [1], residuals: residuals, jacobian: jacobian)
        }
        #expect(throws: TestError.jacobian(17)) {
            try Minpack.leastSquares(initialGuess: [1], residualCount: 1, residuals: residuals, jacobian: jacobian)
        }
        for root in [true, false] {
            var count = 0
            let failure: Minpack.ResidualFunction = { x, f in
                count += 1
                if count == 2 { throw TestError.residual(2) }
                f[0] = x[0] * x[0] - 2
            }
            #expect(throws: TestError.residual(2)) {
                if root {
                    _ = try Minpack.solve(initialGuess: [1], residuals: failure)
                } else {
                    _ = try Minpack.leastSquares(initialGuess: [1], residualCount: 1, residuals: failure)
                }
            }
            #expect(count == 2)
        }
    }
    
    @Test
    func nonfiniteAndUnfilledCallbackOutputsFail() {
        #expect(throws: Minpack.Error.nonFiniteValue(context: "residuals", index: 0)) {
            try Minpack.solve(initialGuess: [1]) { _, f in f[0] = .infinity }
        }
        #expect(throws: Minpack.Error.nonFiniteValue(context: "residuals", index: 1)) {
            try Minpack.leastSquares(initialGuess: [1], residualCount: 2) { _, f in f[0] = 0 }
        }
        #expect(throws: Minpack.Error.nonFiniteValue(context: "Jacobian", index: 0)) {
            try Minpack.solve(initialGuess: [1], residuals: { _, f in f[0] = 1 }, jacobian: { _, _ in })
        }
    }
    
    @Test
    func nestedIndependentSolve() throws {
        let outer = try Minpack.solve(initialGuess: [0]) { x, f in
            let inner = try Minpack.solve(initialGuess: [0]) { y, g in g[0] = y[0] - 2 }
            f[0] = x[0] - inner.solution[0]
        }
        #expect(abs(outer.solution[0] - 2) < 1e-10)
    }
}
