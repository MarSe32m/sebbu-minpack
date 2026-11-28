// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    public struct LeastSquaresSummary: Sendable {
        public let cost: Double
        public let termination: Termination
        public let rawInfo: Int
        public let functionEvaluations: Int
        /// CMinpack's count, or nil for a finite-difference Jacobian.
        public let jacobianEvaluations: Int?
        
        @inlinable
        public var isConverged: Bool {
            termination.isConverged
        }
        
        @inlinable
        init(_ run: RunResult) {
            cost = run.cost
            termination = run.termination
            rawInfo = run.info
            functionEvaluations = run.nfev
            jacobianEvaluations = run.njev
        }
    }
}
