// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

@inlinable
@inline(always)
package func checkedAdd(_ a: Int, _ b: Int, _ context: String) throws(Minpack.Error) -> Int {
    let (value, overflow) = a.addingReportingOverflow(b)
    guard !overflow else {
        throw Minpack.Error.sizeOverflow(context: context)
    }
    return value
}

@inlinable
@inline(always)
package func checkedMultiply(_ a: Int, _ b: Int, _ context: String) throws(Minpack.Error) -> Int {
    let (value,overflow) = a.multipliedReportingOverflow(by: b)
    guard !overflow else {
        throw Minpack.Error.sizeOverflow(context: context)
    }
    return value
}

@inlinable
@inline(always)
package func validateDimension(_ value: Int, name: String) throws(Minpack.Error) {
    guard value > 0, CInt(exactly: value) != nil else {
        throw Minpack.Error.invalidDimension(
            name: name,
            value: value,
            requirement: "must be positive and representable as CInt"
        )
    }
}

@inlinable
@inline(always)
package func validateFinite(_ values: Span<Double>, context: String) throws(Minpack.Error) {
    for i in 0..<values.count where !values[i].isFinite {
        throw Minpack.Error.nonFiniteValue(context: context, index: i)
    }
}

@inlinable
@inline(always)
package func validateTolerance(_ value: Double, name: String) throws(Minpack.Error) {
    guard value.isFinite, value >= 0 else {
        throw Minpack.Error.invalidOption(
            name: name,
            requirement: "must be finite and nonnegative"
        )
    }
}

@inlinable
func validatedBounds(_ bounds: [Minpack.Bound]?, n: Int) throws(Minpack.Error) -> [Minpack.Bound]? {
    guard let bounds else { return nil }
    guard bounds.count == n else {
        throw .invalidDimension(name: "bounds.count", value: bounds.count, requirement: "must equal \(n)")
    }
    var bounded = false
    for (i, bound) in bounds.enumerated() {
        guard bound.lower <= bound.upper, bound.lower < .infinity, bound.upper > -.infinity else {
            throw .invalidOption(
                name: "bounds[\(i)]",
                requirement: "lower must not exceed upper and the interval must contain a finite value"
            )
        }
        if bound.lower.isFinite || bound.upper.isFinite { bounded = true }
    }
    return bounded ? bounds : nil
}

@usableFromInline
package struct ValidatedOptions {
    @usableFromInline
    let ftol: Double
    
    @usableFromInline
    let xtol: Double
    
    @usableFromInline
    let gtol: Double
    
    @usableFromInline
    let factor: Double
    
    @usableFromInline
    let scaling: Minpack.Scaling
    
    @usableFromInline
    let finiteDifferences: Minpack.FiniteDifferences
    
    @usableFromInline
    let maximumEvaluations: Int?
    
    @usableFromInline
    let parameterCount: Int
    
    @inlinable
    package init(_ options: Minpack.RootOptions, n: Int) throws {
        try validateTolerance(options.relativeTolerance, name: "relativeTolerance")
        try self.init(
            ftol: 0,
            xtol: options.relativeTolerance,
            gtol: 0,
            factor: options.initialStepFactor,
            scaling: options.scaling,
            finiteDifferences: options.finiteDifferences,
            maximumEvaluations: options.maximumEvaluations,
            n: n
        )
    }
    
    @inlinable
    package init(_ options: Minpack.LeastSquaresOptions, n: Int) throws {
        try validateTolerance(options.functionTolerance, name: "functionTolerance")
        try validateTolerance(options.parameterTolerance, name: "parameterTolerance")
        try validateTolerance(options.gradientTolerance, name: "gradientTolerance")
        try self.init(
            ftol: options.functionTolerance,
            xtol: options.parameterTolerance,
            gtol: options.gradientTolerance,
            factor: options.initialStepFactor,
            scaling: options.scaling,
            finiteDifferences: options.finiteDifferences,
            maximumEvaluations: options.maximumEvaluations,
            n: n
        )
    }
    
    @inlinable
    package init(
        ftol: Double,
        xtol: Double,
        gtol: Double,
        factor: Double,
        scaling: Minpack.Scaling,
        finiteDifferences: Minpack.FiniteDifferences,
        maximumEvaluations: Int?,
        n: Int
    ) throws {
        guard factor.isFinite, factor > 0 else {
            throw Minpack.Error.invalidOption(
                name: "initialStepFactor",
                requirement: "must be finite and positive"
            )
        }
        if case .diagonal(let values) = scaling {
            guard values.count == n else {
                throw Minpack.Error.invalidScaling(
                    reason: "expected \(n) entries, got \(values.count)"
                )
            }
            for i in values.indices where !values[i].isFinite || values[i] <= 0 {
                throw Minpack.Error.invalidScaling(reason: "entry \(i) must be finite and positive")
            }
        }
        if case .estimatedFunctionError(let error) = finiteDifferences {
            try validateTolerance(error, name: "estimatedFunctionError")
        }
        if let maximumEvaluations {
            guard maximumEvaluations > 0, CInt(exactly: maximumEvaluations) != nil else {
                throw Minpack.Error.invalidOption(
                    name: "maximumEvaluations",
                    requirement: "must be positive and representable as CInt"
                )
            }
        }
        self.ftol = ftol
        self.xtol = xtol
        self.gtol = gtol
        self.factor = factor
        self.scaling = scaling
        self.finiteDifferences = finiteDifferences
        self.maximumEvaluations = maximumEvaluations
        self.parameterCount = n
    }
    
    @inlinable
    func forAlgorithm(_ algorithm: Algorithm, bounded: Bool = false) throws -> (maxfev: CInt, epsfcn: Double, mode: CInt) {
        var epsfcn = 0.0
        if case .estimatedFunctionError(let error) = finiteDifferences {
            guard !algorithm.isAnalytic else {
                throw Minpack.Error.invalidOption(
                    name: "finiteDifferences",
                    requirement: "must be automatic with an analytic Jacobian"
                )
            }
            epsfcn = error
        }
        let limit: Int
        if let maximumEvaluations {
            limit = maximumEvaluations
        } else {
            let nPlusOne = try checkedAdd(parameterCount, 1, "default evaluation limit")
            limit = try checkedMultiply(algorithm.isAnalytic ? 100 : 200, nPlusOne, "default evaluation limit")
        }
        let probes = try checkedMultiply(parameterCount, bounded && algorithm == .lmdif ? 2 : 1, "Jacobian probes")
        let headroom = try checkedAdd(probes, 1, "evaluation counter headroom")
        guard limit <= Int(CInt.max) - headroom else {
            throw Minpack.Error.sizeOverflow(context: "evaluation limit plus iteration headroom exceeds CInt")
        }
        let mode: CInt = if case .automatic = scaling { 1 } else { 2 }
        return (CInt(limit), epsfcn, mode)
    }
}
