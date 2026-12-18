// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    public struct LeastSquaresSolver {
        public let parameterCount: Int
        public let residualCount: Int
        public let options: LeastSquaresOptions
        
        @usableFromInline
        internal let validated: ValidatedOptions
        @usableFromInline
        internal var workspace: Workspace
        
        @inlinable
        public init(parameterCount: Int, residualCount: Int, options: LeastSquaresOptions = .init()) throws {
            let layout = try WorkspaceLayout(
                n: parameterCount, m: residualCount, root: false, bounds: options.bounds
            )
            validated = try ValidatedOptions(options, n: parameterCount)
            _ = try validated.forAlgorithm(.lmdif, bounded: layout.box != nil)
            self.parameterCount = parameterCount
            self.residualCount = residualCount
            self.options = options
            workspace = Workspace(layout: layout, root: false)
        }
        
        @inlinable
        public mutating func solve(
            inPlace parameters: inout [Double],
            residuals: ResidualFunction
        ) throws -> LeastSquaresSummary {
            LeastSquaresSummary(
                try workspace.run(
                    x: &parameters,
                    options: validated,
                    algorithm: .lmdif,
                    residuals: residuals
                )
            )
        }
        
        @inlinable
        public mutating func solve(
            inPlace parameters: inout [Double],
            residuals: ResidualFunction,
            jacobian: JacobianFunction
        ) throws -> LeastSquaresSummary {
            try withoutActuallyEscaping(jacobian) { jacobian in
                LeastSquaresSummary(
                    try workspace.run(
                        x: &parameters,
                        options: validated,
                        algorithm: .lmder,
                        residuals: residuals,
                        jacobian: jacobian
                    )
                )
            }
        }
    }
}
