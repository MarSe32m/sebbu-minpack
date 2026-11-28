// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    public struct RootSummary: Sendable {
        public let residualNorm: Double
        public let termination: Termination
        public let rawInfo: Int
        public let functionEvaluations: Int
        /// CMinpack's count or nil for a finite-difference Jacobian
        public let jacobianEvaluations: Int?
        
        @inlinable
        public var isConverged: Bool { termination.isConverged}
        
        @inlinable
        init(_ run: RunResult) {
            residualNorm = run.norm
            termination = run.termination
            rawInfo = run.info
            functionEvaluations = run.nfev
            jacobianEvaluations = run.njev
        }
    }
}
