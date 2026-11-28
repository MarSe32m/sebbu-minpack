// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    public struct RootResult: Sendable {
        public let solution: [Double]
        public let residuals: [Double]
        public let residualNorm: Double
        public let termination: Termination
        public let rawInfo: Int
        public let functionEvaluations: Int
        /// CMinpack's count, or nil for a finite-difference Jacobian
        public let jacobianEvaluations: Int?
        
        @inlinable
        public var isConverged: Bool {
            termination.isConverged
        }
        
        @inlinable
        init(solution: [Double], residuals: [Double], residualNorm: Double, termination: Termination, rawInfo: Int, functionEvaluations: Int, jacobianEvaluations: Int?) {
            self.solution = solution
            self.residuals = residuals
            self.residualNorm = residualNorm
            self.termination = termination
            self.rawInfo = rawInfo
            self.functionEvaluations = functionEvaluations
            self.jacobianEvaluations = jacobianEvaluations
        }
    }
}
