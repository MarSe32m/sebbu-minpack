// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    /// Multiplicative parameter scaling in the trust-region step norm.
    public enum Scaling: Sendable, Equatable {
        case automatic
        /// Exactly n finite, strictly positive values.
        case diagonal([Double])
    }
    public enum FiniteDifferences: Sendable, Equatable {
        case automatic
        /// Relative error in the function, not a literal finite-difference step.
        case estimatedFunctionError(Double)
    }
}

extension Minpack {
    public struct RootOptions: Sendable {
        public var relativeTolerance: Double
        public var maximumEvaluations: Int?
        public var initialStepFactor: Double
        public var scaling: Scaling
        public var finiteDifferences: FiniteDifferences
        
        @inlinable
        public init(
            relativeTolerance: Double = 1e-8,
            maximumEvaluations: Int? = nil,
            initialStepFactor: Double = 100,
            scaling: Scaling = .automatic,
            finiteDifferences: FiniteDifferences = .automatic
        ) {
            self.relativeTolerance = relativeTolerance
            self.maximumEvaluations = maximumEvaluations
            self.initialStepFactor = initialStepFactor
            self.scaling = scaling
            self.finiteDifferences = finiteDifferences
        }
    }
}

extension Minpack {
    public struct LeastSquaresOptions: Sendable {
        /// One inclusive bound per parameter in initial-guess order, or nil for no bounds.
        /// Starting values must be feasible, including on each call to a reusable solver.
        public var bounds: [Bound]?
        public var functionTolerance: Double
        public var parameterTolerance: Double
        public var gradientTolerance: Double
        public var maximumEvaluations: Int?
        public var initialStepFactor: Double
        public var scaling: Scaling
        public var finiteDifferences: FiniteDifferences
        
        @inlinable
        public init(
            bounds: [Bound]? = nil,
            functionTolerance: Double = 1e-8,
            parameterTolerance: Double = 1e-8,
            gradientTolerance: Double = 1e-8,
            maximumEvaluations: Int? = nil,
            initialStepFactor: Double = 100,
            scaling: Scaling = .automatic,
            finiteDifferences: FiniteDifferences = .automatic
        ) {
            self.bounds = bounds
            self.functionTolerance = functionTolerance
            self.parameterTolerance = parameterTolerance
            self.gradientTolerance = gradientTolerance
            self.maximumEvaluations = maximumEvaluations
            self.initialStepFactor = initialStepFactor
            self.scaling = scaling
            self.finiteDifferences = finiteDifferences
        }
    }
}
