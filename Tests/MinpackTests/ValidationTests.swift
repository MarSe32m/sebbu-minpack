// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import Testing

@testable import SebbuMinpack

@Suite("Validation tests")
struct ValidationTests {
    @Test
    func invalidDimensionsRejectBeforeCallback() {
        let unused: Minpack.ResidualFunction = { _, _ in Issue.record("callback must not run") }
        #expect(throws: Minpack.Error.self) { try Minpack.solve(initialGuess: [], residuals: unused) }
        #expect(throws: Minpack.Error.self) {
            try Minpack.leastSquares(initialGuess: [1, 2], residualCount: 1, residuals: unused)
        }
        for m in [0, -1, Int.max, Int(CInt.max)] {
            #expect(throws: Minpack.Error.self) {
                try Minpack.leastSquares(initialGuess: [1], residualCount: m, residuals: unused)
            }
        }
    }
    
    @Test
    func allSizeArithmeticIsChecked() {
        #expect(throws: Minpack.Error.self) { try WorkspaceLayout(n: 50_000, m: 50_000, root: true) }
        #expect(throws: Minpack.Error.self) {
            try WorkspaceLayout(n: 2, m: Int(CInt.max) / 2, root: false)
        }
        #expect(throws: Minpack.Error.self) { try checkedMultiply(Int.max, 2, "multiplication") }
        #expect(throws: Minpack.Error.self) { try checkedAdd(Int.max, 1, "addition") }
        #expect(throws: Minpack.Error.self) {
            try ValidatedOptions(Minpack.RootOptions(), n: Int(CInt.max)).forAlgorithm(.hybrd)
        }
    }
    
    @Test
    func invalidNumericalOptions() {
        let unused: Minpack.ResidualFunction = { _, _ in Issue.record("callback must not run") }
        for value in [-1.0, .infinity, -.infinity, .nan] {
            #expect(throws: Minpack.Error.self) {
                try Minpack.solve(
                    initialGuess: [1], options: .init(relativeTolerance: value), residuals: unused)
            }
            for options in [
                Minpack.LeastSquaresOptions(functionTolerance: value),
                .init(parameterTolerance: value), .init(gradientTolerance: value),
            ] {
                #expect(throws: Minpack.Error.self) {
                    try Minpack.leastSquares(
                        initialGuess: [1], residualCount: 1, options: options, residuals: unused)
                }
            }
            #expect(throws: Minpack.Error.self) {
                try Minpack.solve(
                    initialGuess: [1], options: .init(finiteDifferences: .estimatedFunctionError(value)),
                    residuals: unused)
            }
        }
        for value in [0.0, -1, .infinity, .nan] {
            #expect(throws: Minpack.Error.self) {
                try Minpack.solve(
                    initialGuess: [1], options: .init(initialStepFactor: value), residuals: unused)
            }
        }
        for value in [0, -1, Int.max, Int(CInt.max)] {
            #expect(throws: Minpack.Error.self) {
                try Minpack.solve(
                    initialGuess: [1], options: .init(maximumEvaluations: value), residuals: unused)
            }
        }
    }
    
    @Test
    func scalingAndInitialGuessValidation() throws {
        let unused: Minpack.ResidualFunction = { _, _ in Issue.record("callback must not run") }
        for diagonal in [[Double](), [1, 2], [0], [-1], [.infinity], [.nan]] {
            #expect(throws: Minpack.Error.self) {
                try Minpack.solve(
                    initialGuess: [1], options: .init(scaling: .diagonal(diagonal)), residuals: unused)
            }
        }
        for value in [Double.nan, .infinity, -.infinity] {
            #expect(throws: Minpack.Error.nonFiniteValue(context: "initialGuess", index: 0)) {
                try Minpack.solve(initialGuess: [value], residuals: unused)
            }
        }
        let scaled = try Minpack.solve(
            initialGuess: [1],
            options: .init(scaling: .diagonal([0.5]), finiteDifferences: .estimatedFunctionError(1e-12))
        ) { x, f in
            f[0] = x[0] * x[0] - 2
        }
        #expect(scaled.isConverged)
        let fit = try Minpack.leastSquares(
            initialGuess: [0], residualCount: 2,
            options: .init(scaling: .diagonal([2]), finiteDifferences: .estimatedFunctionError(1e-12))
        ) { x, f in
            f[0] = x[0] - 1
            f[1] = x[0] - 3
        }
        #expect(Swift.abs(fit.solution[0] - 2) < 1e-6)
    }
    
    @Test
    func finiteDifferencesRejectedForAnalyticJacobians() {
        let unusedResidual: Minpack.ResidualFunction = { _, _ in Issue.record("callback must not run") }
        let unusedJacobian: Minpack.JacobianFunction = { _ , _ in Issue.record("callback must not run") }
        #expect(throws: Minpack.Error.self) {
            try Minpack.solve(
                initialGuess: [1], options: .init(finiteDifferences: .estimatedFunctionError(0)),
                residuals: unusedResidual, jacobian: unusedJacobian)
        }
        #expect(throws: Minpack.Error.self) {
            try Minpack.leastSquares(
                initialGuess: [1], residualCount: 1,
                options: .init(finiteDifferences: .estimatedFunctionError(0)), residuals: unusedResidual,
                jacobian: unusedJacobian)
        }
    }
}
