// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import Testing

@testable import SebbuMinpack

@Suite("Row Jacobian tests")
struct RowJacobianTests {
    private enum RowError: Error, Equatable {
        case stop(Int)
    }
    
    @Test
    func rowWiseMatchesDenseJacobianAndCountsSweeps() throws {
        let t = [0.0, 1, 2, 3, 4]
        let y = [1.2, 2.9, 5.0, 7.3, 8.8]
        let f: Minpack.ResidualFunction = { x, f in
            for i in t.indices { f[i] = x[0] + x[1] * t[i] - y[i] }
        }
        var seen: [Int] = []
        let initial = [0.0, 0.0]
        let rowWise = try Minpack.leastSquares(
            initialGuess: initial.span, residualCount: t.count,
            residuals: f,
            jacobianRow: { x, i, row in
                #expect(x.count == 2 && row.count == 2)
                seen.append(i)
                row[0] = 1
                row[1] = t[i]
            })
        let dense = try Minpack.leastSquares(
            initialGuess: initial, residualCount: t.count,
            residuals: f,
            jacobian: { _, j in
                for i in t.indices {
                    j[i, 0] = 1
                    j[i, 1] = t[i]
                }
            })
        #expect(rowWise.isConverged && dense.isConverged && abs(rowWise.cost - dense.cost) < 1e-10)
        for i in 0..<2 { #expect(abs(rowWise.solution[i] - dense.solution[i]) < 1e-8) }
        let sweeps = try #require(rowWise.jacobianEvaluations)
        #expect(sweeps > 0 && seen.count == t.count * sweeps)
        for i in seen.indices { #expect(seen[i] == i % t.count) }
        #expect(seen.first == 0 && seen.last == t.count - 1)
        let arrayRow = try Minpack.leastSquares(
            initialGuess: [0], residualCount: 2,
            residuals: { x, f in
                f[0] = x[0] - 2
                f[1] = 2 * f[0]
            },
            jacobianRow: { _, i, row in row[0] = Double(i + 1) })
        #expect(arrayRow.cost < 1e-18)
    }
    
    @Test
    func rowWiseWorkspaceSizeAndValidation() throws {
        let dense = try WorkspaceLayout(n: 3, m: 1000, root: false)
        let row = try WorkspaceLayout(n: 3, m: 1000, root: false, rowWise: true)
        #expect(row.matrixCount == 9 && row.leadingDimension == 3)
        #expect(dense.count - row.count == 3000 - 9)
        #expect(throws: Minpack.Error.self) {
            try Minpack.leastSquares(
                initialGuess: [1], residualCount: 1,
                options: .init(finiteDifferences: .estimatedFunctionError(0)),
                residuals: { _, _ in Issue.record("must not run") },
                jacobianRow: { _, _, _ in Issue.record("must not run") })
        }
    }
    
    @Test
    func rowErrorsAndResidualErrorsPropagate() throws {
        for failingRow in [0, 2] {
            #expect(throws: RowError.stop(failingRow)) {
                try Minpack.leastSquares(
                    initialGuess: [1], residualCount: 3,
                    residuals: { _, f in for i in 0..<3 { f[i] = 1 } },
                    jacobianRow: { _, i, row in
                        if i == failingRow { throw RowError.stop(i) }
                        row[0] = 1
                    })
            }
        }
        #expect(throws: RowError.stop(-1)) {
            try Minpack.leastSquares(
                initialGuess: [1], residualCount: 1,
                residuals: { _, _ in throw RowError.stop(-1) },
                jacobianRow: { _, _, _ in Issue.record("must not run") })
        }
        let recovered = try Minpack.leastSquares(
            initialGuess: [0], residualCount: 1,
            residuals: { x, f in f[0] = x[0] - 5 }, jacobianRow: { _, _, row in row[0] = 1 })
        #expect(Swift.abs(recovered.solution[0] - 5) < 1e-10)
    }
}
