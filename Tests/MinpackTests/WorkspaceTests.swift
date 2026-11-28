// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import Testing

@testable import SebbuMinpack

@Suite("Workspace tests")
struct WorkspaceTests {
    private enum ReuseError: Error {
        case stop
    }
    
    @Test
    func rootWorkspaceReuseAndRecovery() throws {
        var solver = try Minpack.RootSolver(parameterCount: 1, options: .init(scaling: .diagonal([2])))
        #expect(solver.parameterCount == 1)
        var x = [0.0]
        #expect(throws: ReuseError.self) {
            try solver.solve(inPlace: &x) { _, _ in throw ReuseError.stop }
        }
        for target in 1...30 {
            x[0] = 0
            var calls = 0
            let f: Minpack.ResidualFunction = { x, f in
                calls += 1
                f[0] = x[0] - Double(target)
            }
            let summary =
            try target.isMultiple(of: 2)
            ? solver.solve(inPlace: &x, residuals: f, jacobian: { _, j in j[0, 0] = 1 })
            : solver.solve(inPlace: &x, residuals: f)
            #expect(summary.isConverged && summary.residualNorm < 1e-8)
            #expect(Swift.abs(x[0] - Double(target)) < 1e-8)
            #expect(summary.functionEvaluations == calls)
            #expect((summary.jacobianEvaluations != nil) == target.isMultiple(of: 2))
        }
    }
    
    @Test
    func leastSquaresWorkspaceReuseAndRecovery() throws {
        var solver = try Minpack.LeastSquaresSolver(parameterCount: 1, residualCount: 3)
        #expect(solver.parameterCount == 1 && solver.residualCount == 3)
        var x = [0.0]
        #expect(throws: ReuseError.self) {
            try solver.solve(
                inPlace: &x, residuals: { _, f in for i in 0..<3 { f[i] = 1 } },
                jacobian: { _, _ in throw ReuseError.stop })
        }
        for target in 1...30 {
            x[0] = 0
            let f: Minpack.ResidualFunction = { x, f in
                for i in 0..<3 { f[i] = x[0] - Double(target + i - 1) }
            }
            let summary =
            try target.isMultiple(of: 2)
            ? solver.solve(inPlace: &x, residuals: f, jacobian: { _, j in for i in 0..<3 { j[i, 0] = 1 } })
            : solver.solve(inPlace: &x, residuals: f)
            #expect(summary.isConverged)
            #expect(Swift.abs(x[0] - Double(target)) < 1e-6 && Swift.abs(summary.cost - 1) < 1e-10)
        }
    }
    
    @Test
    func reusableShapeValidationAndValueCopies() throws {
        #expect(throws: Minpack.Error.self) { try Minpack.RootSolver(parameterCount: 0) }
        #expect(throws: Minpack.Error.self) {
            try Minpack.LeastSquaresSolver(parameterCount: 2, residualCount: 1)
        }
        var solver = try Minpack.RootSolver(parameterCount: 1)
        var invalid = [1.0, 2.0]
        #expect(throws: Minpack.Error.self) {
            try solver.solve(inPlace: &invalid) { _, _ in Issue.record("must not run") }
        }
        var copy = solver
        var a = [0.0]
        var b = [0.0]
        _ = try solver.solve(inPlace: &a) { x, f in f[0] = x[0] - 2 }
        _ = try copy.solve(inPlace: &b) { x, f in f[0] = x[0] - 9 }
        #expect(Swift.abs(a[0] - 2) < 1e-10 && Swift.abs(b[0] - 9) < 1e-10)
    }
    
    @Test
    func independentSolvesRunConcurrently() async throws {
        let total = try await withThrowingTaskGroup(of: Double.self) { group in
            for target in 1...32 {
                group.addTask {
                    if target.isMultiple(of: 2) {
                        let result = try Minpack.solve(initialGuess: [0]) { x, f in f[0] = x[0] - Double(target) }
                        return result.solution[0]
                    }
                    let result = try Minpack.leastSquares(
                        initialGuess: [0], residualCount: 2,
                        residuals: { x, f in
                            f[0] = x[0] - Double(target)
                            f[1] = 2 * f[0]
                        },
                        jacobian: { _, j in
                            j[0, 0] = 1
                            j[1, 0] = 2
                        }
                    )
                    return result.solution[0]
                }
            }
            var sum = 0.0
            for try await value in group { sum += value }
            return sum
        }
        #expect(Swift.abs(total - 528) < 1e-7)
    }
}
