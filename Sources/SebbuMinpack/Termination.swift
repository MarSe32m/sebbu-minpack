// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    public enum ConvergenceReason: Sendable, Equatable {
        case parameterChange, functionReduction, both, orthogonality
    }
    
    public enum Termination: Sendable, Equatable {
        case converged(ConvergenceReason)
        case maximumEvaluations, noProgress, precisionLimit, interrupted
        
        @inlinable
        public var isConverged: Bool {
            if case .converged = self {
                return true
            }
            return false
        }
    }
    
    public enum Error: Swift.Error, Sendable, Equatable, CustomStringConvertible {
        case invalidDimension(name: String, value: Int, requirement: String)
        case invalidOption(name: String, requirement: String)
        case invalidScaling(reason: String)
        case sizeOverflow(context: String)
        case nonFiniteValue(context: String, index: Int)
        case internalSolverFailure(reason: String)
        
        @inlinable
        public var description: String {
            switch self {
                case .invalidDimension(let name, let value, let requirement):
                    return "Invalid \(name) (\(value)): \(requirement)."
                case .invalidOption(let name, let requirement):
                    return "Invalid \(name): \(requirement)."
                case .invalidScaling(let reason):
                    return "Invalid scaling: \(reason)."
                case .sizeOverflow(let context):
                    return "Size overflow: \(context)."
                case .nonFiniteValue(let context, let index):
                    return "Nonfinite value in \(context) at index \(index)."
                case .internalSolverFailure(let reason):
                    return "Internal solver failure: \(reason)."
            }
        }
    }
}
