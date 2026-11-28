// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import Testing

@testable import SebbuMinpack

@Suite("Status tests")
struct StatusTests {
    @Test
    func everyDocumentedStatusMapping() throws {
        let root: [Minpack.Termination] = [
            .converged(.parameterChange), .maximumEvaluations, .precisionLimit, .noProgress, .noProgress,
        ]
        let fit: [Minpack.Termination] = [
            .converged(.functionReduction), .converged(.parameterChange),
            .converged(.both), .converged(.orthogonality), .maximumEvaluations, .precisionLimit,
            .precisionLimit, .precisionLimit,
        ]
        for algorithm in [Algorithm.hybrd, .hybrj, .lmdif, .lmder, .lmstr] {
            for (i, expected) in (algorithm.isRoot ? root : fit).enumerated() {
                #expect(try termination(info: CInt(i + 1), algorithm: algorithm) == expected)
            }
            #expect(try termination(info: -1, algorithm: algorithm) == .interrupted)
            #expect(throws: Minpack.Error.self) { try termination(info: 0, algorithm: algorithm) }
            #expect(throws: Minpack.Error.self) { try termination(info: 99, algorithm: algorithm) }
        }
    }
    
    @Test
    func realEvaluationLimitsAndStagnation() throws {
        for analytic in [false, true] {
            let f: Minpack.ResidualFunction = { x, f in f[0] = x[0] * x[0] - 2 }
            let j: Minpack.JacobianFunction = { x, j in j[0, 0] = 2 * x[0] }
            let root =
            try analytic
            ? Minpack.solve(
                initialGuess: [10], options: .init(maximumEvaluations: 1), residuals: f, jacobian: j)
            : Minpack.solve(initialGuess: [10], options: .init(maximumEvaluations: 1), residuals: f)
            #expect(root.termination == .maximumEvaluations && root.rawInfo == 2)
            let fit =
            try analytic
            ? Minpack.leastSquares(
                initialGuess: [10], residualCount: 1, options: .init(maximumEvaluations: 1), residuals: f,
                jacobian: j)
            : Minpack.leastSquares(
                initialGuess: [10], residualCount: 1, options: .init(maximumEvaluations: 1), residuals: f)
            #expect(fit.termination == .maximumEvaluations && fit.rawInfo == 5)
            #expect(!root.isConverged && !fit.isConverged)
        }
        let stagnant = try Minpack.solve(initialGuess: [1]) { _, f in f[0] = 1 }
        #expect(stagnant.termination == .noProgress && stagnant.residualNorm == 1)
    }
    
    @Test
    func preservesFinalResidualAndEvaluationCounts() throws {
        var calls = 0
        let root = try Minpack.solve(initialGuess: [1.0]) { x, f in
            calls += 1
            f[0] = x[0] * x[0] - 2
        }
        #expect(root.functionEvaluations == calls)
        #expect(root.residuals[0] == root.solution[0] * root.solution[0] - 2)
        calls = 0
        let fit = try Minpack.leastSquares(initialGuess: [1.0], residualCount: 1) { x, f in
            calls += 1
            f[0] = x[0] * x[0] - 2
        }
        #expect(fit.functionEvaluations == calls)
        #expect(fit.residuals[0] == fit.solution[0] * fit.solution[0] - 2)
    }
    
    @Test
    func stableNormAndRepresentableLargeCost() throws {
        let root = try Minpack.solve(
            initialGuess: [1, 1],
            residuals: { _, f in
                f[0] = 1e200
                f[1] = 1e-200
            },
            jacobian: { _, j in for i in 0..<4 { j[i / 2, i % 2] = 0 } })
        #expect(root.residualNorm.isFinite && Swift.abs(root.residualNorm / 1e200 - 1) < 1e-15)
        let fit = try Minpack.leastSquares(
            initialGuess: [1], residualCount: 1,
            residuals: { _, f in f[0] = 1.5e154 }, jacobian: { _, j in j[0, 0] = 0 })
        #expect(fit.cost.isFinite && Swift.abs(fit.cost / 1.125e308 - 1) < 1e-15)
    }
}
