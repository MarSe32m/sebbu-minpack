// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

@usableFromInline
enum Algorithm: String {
    case hybrd, hybrj, lmdif, lmder, lmstr
    
    @inlinable
    var isRoot: Bool { self == .hybrd || self == .hybrj }
    
    @inlinable
    var isAnalytic: Bool { self != .hybrd && self != .lmdif }
}

@inlinable
func termination(info: CInt, algorithm: Algorithm) throws(Minpack.Error) -> Minpack.Termination {
    if info < 0 { return .interrupted}
    if algorithm.isRoot {
        switch info {
            case 1: return .converged(.parameterChange)
            case 2: return .maximumEvaluations
            case 3: return .precisionLimit
            case 4, 5: return .noProgress
            default: break
        }
    } else {
        switch info {
            case 1: return .converged(.functionReduction)
            case 2: return .converged(.parameterChange)
            case 3: return .converged(.both)
            case 4: return .converged(.orthogonality)
            case 5: return .maximumEvaluations
            case 6...8: return .precisionLimit
            default: break
        }
    }
    throw Minpack.Error.internalSolverFailure(
        reason: "\(algorithm.rawValue) returned info=\(info)"
    )
}
