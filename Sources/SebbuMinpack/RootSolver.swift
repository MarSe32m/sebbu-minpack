// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    public struct RootSolver {
        public let parameterCount: Int
        public let options: RootOptions
        
        @usableFromInline
        internal let validated: ValidatedOptions
        @usableFromInline
        internal var workspace: Workspace
        
        @inlinable
        public init(parameterCount: Int, options: RootOptions = .init()) throws {
            let layout = try WorkspaceLayout(n: parameterCount,m: parameterCount, root: true)
            validated = try ValidatedOptions(options, n: parameterCount)
            _ = try validated.forAlgorithm(.hybrd)
            self.parameterCount = parameterCount
            self.options = options
            workspace = Workspace(layout: layout, root: true)
        }
        
        @inlinable
        public mutating func solve(
            inPlace parameters: inout [Double],
            residuals: ResidualFunction
        ) throws -> RootSummary {
            RootSummary(
                try workspace.run(
                    x: &parameters,
                    options: validated,
                    algorithm: .hybrd,
                    residuals: residuals
                )
            )
        }
        
        @inlinable
        public mutating func solve(
            inPlace parameters: inout [Double],
            residuals: ResidualFunction,
            jacobian: JacobianFunction
        ) throws -> RootSummary {
            try withoutActuallyEscaping(jacobian) { jacobian in
                RootSummary(
                    try workspace.run(
                        x: &parameters,
                        options: validated,
                        algorithm: .hybrj,
                        residuals: residuals,
                        jacobian: jacobian
                    )
                )
            }
        }
    }
}
