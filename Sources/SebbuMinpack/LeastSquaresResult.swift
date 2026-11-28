// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    public struct LeastSquaresResult: Sendable {
        public let solution: [Double]
        public let residuals: [Double]
        public let cost: Double
        public let termination: Termination
        public let rawInfo: Int
        public let functionEvaluations: Int
        /// CMinpack's count, or nil for a finite-difference Jacobian.
        public let jacobianEvaluations: Int?
        
        public var isConverged: Bool {
            termination.isConverged
        }
        
        @inlinable
        package init(solution: [Double], residuals: [Double], cost: Double, termination: Termination, rawInfo: Int, functionEvaluations: Int, jacobianEvaluations: Int?) {
            self.solution = solution
            self.residuals = residuals
            self.cost = cost
            self.termination = termination
            self.rawInfo = rawInfo
            self.functionEvaluations = functionEvaluations
            self.jacobianEvaluations = jacobianEvaluations
        }
    }
}
