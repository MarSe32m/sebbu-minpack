// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

/// Nonlinear equations and optionally bounded nonlinear least squares using CMinpack.
public enum Minpack {}

extension Minpack {
    /// Fill all outputs. Views are valid only for the duration of the callback.
    /// inout permits mutation of Swift's noncopyable MutableSpan.
    public typealias ResidualFunction = (Span<Double>, inout MutableSpan<Double>) throws -> Void
    
    /// Fill every entry, including zeros, on every call. The layout is
    /// J[row, column] = d f[row] / d x[column]
    public typealias JacobianFunction = (Span<Double>, inout MutableJacobianMatrix<Double>) throws -> Void
    
    /// Zero-based row index. Fill all n derivatives in that row.
    public typealias JacobianRowFunction = (Span<Double>, Int, inout MutableSpan<Double>) throws -> Void
}

@inlinable
func ownedCopy(_ values: Span<Double>) -> [Double] {
    var result: [Double] = []
    result.reserveCapacity(values.count)
    for i in 0..<values.count {
        result.append(values[i])
    }
    return result
}
