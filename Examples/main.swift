import SebbuMinpack

// Root finding
let initial = [1.0, 1.0]
let root = try Minpack.solve(initialGuess: initial.span) { x, f in
    f[0] = x[0] * x[0] + x[1] - 4
    f[1] = x[0] + x[1] * x[1] - 4
}
precondition(root.isConverged && root.residualNorm < 1e-7)
print("Root:", root.solution, "norm:", root.residualNorm, root.termination)

// Nonlinear least-squares fitting of a rational decay function
// f(t) = A / (1 + k * t)
let times = [0.0, 0.2, 0.5, 1, 1.5, 2, 3, 4]
let observations = times.map { 2.5 / (1 + 0.7 * $0) }
let guess = [1.0, 0.5]

let fitted = try Minpack.leastSquares(
    initialGuess: guess.span,
    residualCount: observations.count
) { x, f in
    for i in observations.indices {
        f[i] = x[0] / (1 + x[1] * times[i]) - observations[i]
    }
}
precondition(fitted.cost < 1e-16)
print("Rational decay fit:", fitted.solution, "cost:", fitted.cost)

// Least squares with numerical and analytic Jacobians
let t = [0.0, 1, 2, 3]
let y = [2.0, 1, 6, 7]
let residual: Minpack.ResidualFunction = { x, f in
    for i in t.indices { f[i] = x[0] + x[1] * t[i] - y[i] }
}
let numerical = try Minpack.leastSquares(
    initialGuess: [0, 0],
    residualCount: t.count,
    residuals: residual
)
let analytic = try Minpack.leastSquares(
    initialGuess: [0, 0],
    residualCount: t.count,
    residuals: residual,
    jacobian: { _, j in
        for row in t.indices {
            j[row, 0] = 1
            j[row, 1] = t[row]
        }
    }
)
precondition(abs(analytic.solution[0] - numerical.solution[0]) < 1e-6)
precondition(abs(analytic.cost - 3) < 1e-10)
print("Linear fit:", analytic.solution, "irreducible cost:", analytic.cost)

// Using bounds. Constraining the slope to at most 1 changes the optimal x[0] to 2.5
let bounded = try Minpack.leastSquares(
    initialGuess: [0, 0],
    residualCount: t.count,
    options: .init(bounds: [.unbounded, .atMost(1)]),
    residuals: residual
)
precondition(bounded.isConverged && bounded.solution[1] == 1)
precondition(abs(bounded.solution[0] - 2.5) < 1e-6 && abs(bounded.cost - 5.5) < 1e-10)
print("Bounded fit", bounded.solution, "cost", bounded.cost)

// Using a reusable solver
var solver = try Minpack.LeastSquaresSolver(parameterCount: 2, residualCount: t.count)
var parameters = [0.0, 0.0]
let summary = try solver.solve(inPlace: &parameters, residuals: residual)
precondition(summary.isConverged)
print("Reused workspace:", parameters, "cost:", summary.cost)

// Using a row-wise Jacobian
let rowWise = try Minpack.leastSquares(
    initialGuess: [0, 0],
    residualCount: t.count,
    residuals: residual,
    jacobianRow: { _, rowIndex, row in
        row[0] = 1
        row[1] = t[rowIndex]
    }
)
precondition(abs(rowWise.cost - analytic.cost) < 1e-10)
print("Row-wise fit:", rowWise.solution, "Jacobian sweeps:", rowWise.jacobianEvaluations ?? 0)
