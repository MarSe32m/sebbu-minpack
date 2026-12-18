// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    /// Minimize 0.5 * ||f(x)||², requiring m >= n > 0. Uses a forward-difference Jacobian.
    @inlinable
    public static func leastSquares(
        initialGuess: Span<Double>,
        residualCount: Int,
        options: LeastSquaresOptions = .init(),
        residuals: ResidualFunction
    ) throws -> LeastSquaresResult {
        try fit(
            initialGuess,
            m: residualCount,
            options: options,
            residuals: residuals,
            jacobian: nil
        )
    }
    
    /// Minimize 0.5 * ||f(x)||², requiring m >= n > 0. Uses a dense analytic Jacobian.
    @inlinable
    public static func leastSquares(
        initialGuess: Span<Double>,
        residualCount: Int,
        options: LeastSquaresOptions = .init(),
        residuals: ResidualFunction,
        jacobian: JacobianFunction
    ) throws -> LeastSquaresResult {
        try withoutActuallyEscaping(jacobian) { jacobian in
            try fit(
                initialGuess,
                m: residualCount,
                options: options,
                residuals: residuals,
                jacobian: jacobian
            )
        }
    }
    
    /// Minimize 0.5 * ||f(x)||², requiring m >= n > 0. Uses n*n matrix workspace and zero-based Jacobian rows.
    @inlinable
    public static func leastSquares(
        initialGuess: Span<Double>,
        residualCount: Int,
        options: LeastSquaresOptions = .init(),
        residuals: ResidualFunction,
        jacobianRow: JacobianRowFunction
    ) throws -> LeastSquaresResult {
        try withoutActuallyEscaping(jacobianRow) { jacobianRow in
            try fit(
                initialGuess,
                m: residualCount,
                options: options,
                residuals: residuals,
                jacobian: nil,
                jacobianRow: jacobianRow
            )
        }
    }
    
    /// Minimize 0.5 * ||f(x)||², requiring m >= n > 0. Uses a forward-difference Jacobian.
    @inlinable
    public static func leastSquares(
        initialGuess: [Double],
        residualCount: Int,
        options: LeastSquaresOptions = .init(),
        residuals: ResidualFunction
    ) throws -> LeastSquaresResult {
        try leastSquares(
            initialGuess: initialGuess.span,
            residualCount: residualCount,
            options: options,
            residuals: residuals
        )
    }
    
    /// Minimize 0.5 * ||f(x)||², requiring m >= n > 0. Uses a dense analytic Jacobian.
    @inlinable
    public static func leastSquares(
        initialGuess: [Double],
        residualCount: Int,
        options: LeastSquaresOptions = .init(),
        residuals: ResidualFunction,
        jacobian: JacobianFunction
    ) throws -> LeastSquaresResult {
        try leastSquares(
            initialGuess: initialGuess.span,
            residualCount: residualCount,
            options: options,
            residuals: residuals,
            jacobian: jacobian
        )
    }
    
    /// Minimize 0.5 * ||f(x)||², requiring m >= n > 0. Uses n*n matrix workspace and zero-based Jacobian rows.
    @inlinable
    public static func leastSquares(
        initialGuess: [Double],
        residualCount: Int,
        options: LeastSquaresOptions = .init(),
        residuals: ResidualFunction,
        jacobianRow: JacobianRowFunction
    ) throws -> LeastSquaresResult {
        try withoutActuallyEscaping(jacobianRow) { jacobianRow in
            try leastSquares(
                initialGuess: initialGuess.span,
                residualCount: residualCount,
                options: options,
                residuals: residuals,
                jacobianRow: jacobianRow
            )
        }
    }
    
    @inlinable
    package static func fit(
        _ initialGuess: Span<Double>,
        m: Int,
        options: LeastSquaresOptions,
        residuals: ResidualFunction,
        jacobian: JacobianFunction?,
        jacobianRow: JacobianRowFunction? = nil
    ) throws -> LeastSquaresResult {
        let n = initialGuess.count
        let layout = try WorkspaceLayout(n: n, m: m, root: false, rowWise: jacobianRow != nil, bounds: options.bounds)
        let validated = try ValidatedOptions(options, n: n)
        let algorithm: Algorithm = jacobianRow != nil ? .lmstr : (
            jacobian == nil ? .lmdif : .lmder
        )
        _ = try validated.forAlgorithm(algorithm, bounded: layout.box != nil)
        try layout.validateInitialGuess(initialGuess)
        var x = ownedCopy(initialGuess)
        var workspace = Workspace(layout: layout, root: false)
        
        let run = try workspace.run(
            x: &x,
            options: validated,
            algorithm: algorithm,
            residuals: residuals,
            jacobian: jacobian,
            jacobianRow: jacobianRow
        )
        
        return LeastSquaresResult(
            solution: x,
            residuals: workspace.residualSnapshot,
            cost: run.cost,
            termination: run.termination,
            rawInfo: run.info,
            functionEvaluations: run.nfev,
            jacobianEvaluations: run.njev
        )
    }
}
