// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    /// Solve f(x) = 0. Uses a forward-difference Jacobian.
    @inlinable
    public static func solve(
        initialGuess: Span<Double>,
        options: RootOptions = .init(),
        residuals: ResidualFunction
    ) throws -> RootResult {
        try root(
            initialGuess,
            options: options,
            residuals: residuals,
            jacobian: nil
        )
    }
    
    /// Solve f(x) = 0. Uses a dense analytic Jacobian.
    @inlinable
    public static func solve(
        initialGuess: Span<Double>,
        options: RootOptions = .init(),
        residuals: ResidualFunction,
        jacobian: JacobianFunction
    ) throws -> RootResult {
        try withoutActuallyEscaping(jacobian) { jacobian in
            try root(
                initialGuess,
                options: options,
                residuals: residuals,
                jacobian: jacobian
            )
        }
    }
    
    /// Solve f(x) = 0. Uses a forward-difference Jacobian.
    @inlinable
    public static func solve(
        initialGuess: [Double],
        options: RootOptions = .init(),
        residuals: ResidualFunction
    ) throws -> RootResult {
        try solve(
            initialGuess: initialGuess.span,
            options: options,
            residuals: residuals
        )
    }
    
    /// Solve f(x) = 0. Uses a dense analytic Jacobian.
    @inlinable
    public static func solve(
        initialGuess: [Double],
        options: RootOptions = .init(),
        residuals: ResidualFunction,
        jacobian: JacobianFunction
    ) throws -> RootResult {
        try solve(
            initialGuess: initialGuess.span,
            options: options,
            residuals: residuals,
            jacobian: jacobian
        )
    }
    
    @inlinable
    static func root(
        _ initialGuess: Span<Double>,
        options: RootOptions,
        residuals: ResidualFunction,
        jacobian: JacobianFunction?
    ) throws -> RootResult {
        let n = initialGuess.count
        let layout = try WorkspaceLayout(n: n, m: n, root: true)
        let validated = try ValidatedOptions(options, n: n)
        let algorithm: Algorithm = jacobian == nil ? .hybrd : .hybrj
        _ = try validated.forAlgorithm(algorithm)
        
        try validateFinite(initialGuess, context: "initialGuess")
        var x = ownedCopy(initialGuess)
        var workspace = Workspace(layout: layout, root: true)
        let run = try workspace.run(
            x: &x,
            options: validated,
            algorithm: algorithm,
            residuals: residuals,
            jacobian: jacobian
        )
        return RootResult(
            solution: x,
            residuals: workspace.residualSnapshot,
            residualNorm: run.norm,
            termination: run.termination,
            rawInfo: run.info,
            functionEvaluations: run.nfev,
            jacobianEvaluations: run.njev
        )
    }
}
