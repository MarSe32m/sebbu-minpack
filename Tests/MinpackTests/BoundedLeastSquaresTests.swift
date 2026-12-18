// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import Testing
@testable import SebbuMinpack

@Suite("Bounded least squares")
struct BoundedLeastSquaresTests {
    @Test
    func activeSlopeRefitsInterceptWithEveryJacobian() throws {
        let t = [0.0, 1, 2, 3]
        let y = [2.0, 1, 6, 7]
        let initial = [0.0, 0.0]
        let options = Minpack.LeastSquaresOptions(bounds: [.unbounded, .atMost(1)])
        var calls = 0
        let residual: Minpack.ResidualFunction = { x, f in
            calls += 1
            let slope = x[1]
            #expect(slope <= 1)
            for i in t.indices { f[i] = x[0] + slope * t[i] - y[i] }
        }
        let numerical = try Minpack.leastSquares(
            initialGuess: initial.span, residualCount: t.count, options: options, residuals: residual
        )
        #expect(numerical.functionEvaluations == calls)
        let dense = try Minpack.leastSquares(
            initialGuess: initial, residualCount: t.count, options: options, residuals: residual,
            jacobian: { _, j in
                for i in t.indices {
                    j[i, 0] = 1
                    j[i, 1] = t[i]
                }
            }
        )
        let rowWise = try Minpack.leastSquares(
            initialGuess: initial, residualCount: t.count, options: options, residuals: residual,
            jacobianRow: { _, i, row in
                row[0] = 1
                row[1] = t[i]
            }
        )
        for result in [numerical, dense, rowWise] {
            #expect(result.isConverged)
            #expect(abs(result.solution[0] - 2.5) < 1e-6)
            #expect(result.solution[1] == 1)
            #expect(abs(result.cost - 5.5) < 1e-10)
        }
    }

    @Test
    func differencesStayInsideAndSkipFixedCoordinates() throws {
        let initial = [0.0, 1.0, 1.25]
        let result = try Minpack.leastSquares(
            initialGuess: initial, residualCount: 3,
            options: .init(bounds: [.atLeast(0), .within(0...1), .fixed(1.25)])
        ) { x, f in
            let a = x[0], b = x[1], c = x[2]
            #expect(a >= 0 && b >= 0 && b <= 1 && c == 1.25)
            f[0] = a + 1
            f[1] = b - 2
            f[2] = c - 5
        }
        #expect(result.solution == initial)
        #expect(result.termination == .converged(.orthogonality))
        #expect(result.functionEvaluations == 3) // initial point plus two inward probes
    }

    @Test
    func invalidBoundsAndStartingPointsRejectBeforeCallback() {
        let unused: Minpack.ResidualFunction = { _, _ in Issue.record("unexpected callback") }
        let invalid: [[Minpack.Bound]] = [
            [], [.unbounded, .unbounded], [.init(lower: 2, upper: 1)],
            [.atLeast(.nan)], [.atMost(.nan)], [.atLeast(.infinity)], [.atMost(-.infinity)],
            [.fixed(.infinity)], [.fixed(1)], [.atLeast(1)], [.atMost(-1)]
        ]
        for bounds in invalid {
            #expect(throws: Minpack.Error.self) {
                try Minpack.leastSquares(
                    initialGuess: [0], residualCount: 1, options: .init(bounds: bounds), residuals: unused
                )
            }
        }
    }

    @Test
    func reusableSolverRechecksFeasibilityAndRecovers() throws {
        var solver = try Minpack.LeastSquaresSolver(
            parameterCount: 1, residualCount: 1, options: .init(bounds: [.within(0...1)])
        )
        var x = [0.5]
        let first = try solver.solve(inPlace: &x) { x, f in f[0] = x[0] - 2 }
        #expect(first.isConverged && x == [1])
        x[0] = -1
        #expect(throws: Minpack.Error.self) {
            try solver.solve(inPlace: &x) { _, _ in Issue.record("unexpected callback") }
        }
        #expect(x == [-1])
        x[0] = 1
        let next = try solver.solve(
            inPlace: &x, residuals: { x, f in f[0] = x[0] - 0.5 },
            jacobian: { _, j in j[0, 0] = 1 }
        )
        #expect(next.isConverged && abs(x[0] - 0.5) < 1e-8)
    }

    @Test
    func openBoundsUseOriginalStorageAndIteration() throws {
        let plain = try WorkspaceLayout(n: 2, m: 20, root: false, rowWise: true)
        let open = try WorkspaceLayout(n: 2, m: 20, root: false, rowWise: true, bounds: [.unbounded, .unbounded])
        let box = try WorkspaceLayout(n: 2, m: 20, root: false, rowWise: true, bounds: [.unbounded, .fixed(0)])
        #expect(open.count == plain.count)
        #expect(box.count == plain.count + 5 * plain.n)
        #expect(box.matrixCount == 4)
        let residual: Minpack.ResidualFunction = { x, f in f[0] = x[0] * x[0] - 2 }
        let a = try Minpack.leastSquares(initialGuess: [1], residualCount: 1, residuals: residual)
        let b = try Minpack.leastSquares(
            initialGuess: [1], residualCount: 1, options: .init(bounds: [.unbounded]), residuals: residual
        )
        #expect(a.solution == b.solution && a.rawInfo == b.rawInfo)
        #expect(a.functionEvaluations == b.functionEvaluations)
    }

    @Test
    func boundedDifferencesReserveCounterSpaceForRetries() throws {
        let options = Minpack.LeastSquaresOptions(bounds: [.atLeast(0)], maximumEvaluations: Int(CInt.max) - 2)
        #expect(throws: Minpack.Error.self) {
            try Minpack.leastSquares(initialGuess: [1], residualCount: 1, options: options) { _, _ in
                Issue.record("unexpected callback")
            }
        }
    }
}
