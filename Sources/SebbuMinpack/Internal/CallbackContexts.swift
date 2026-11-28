// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

@usableFromInline
package struct CallbackContext {
    @usableFromInline
    let n: Int
    @usableFromInline
    let m: Int
    @usableFromInline
    let matrixCount: Int
    @usableFromInline
    let residuals: Minpack.ResidualFunction
    @usableFromInline
    let jacobian: Minpack.JacobianFunction?
    @usableFromInline
    let jacobianRow: Minpack.JacobianRowFunction?
    @usableFromInline
    var error: (any Swift.Error)?
    
    @inlinable
    init(
        n: Int, m: Int, matrixCount: Int,
        residuals: @escaping Minpack.ResidualFunction,
        jacobian: Minpack.JacobianFunction?,
        jacobianRow: Minpack.JacobianRowFunction?,
        error: (any Error)? = nil
    ) {
        self.n = n
        self.m = m
        self.matrixCount = matrixCount
        self.residuals = residuals
        self.jacobian = jacobian
        self.jacobianRow = jacobianRow
        self.error = error
    }
    
    @inlinable
    mutating func fail(_ reason: String) -> CInt {
        if error == nil {
            error = Minpack.Error.internalSolverFailure(reason: reason)
        }
        return -1
    }
    
    @inlinable
    mutating func evaluate(
        x: UnsafePointer<Double>?,
        output: UnsafeMutablePointer<Double>?,
        count: Int,
        mode: CInt,
        row: Int? = nil
    ) -> CInt {
        if error != nil {
            return -1
        }
        guard let x, let output else {
            return fail("null callback buffer")
        }
        do {
            let input = UnsafeBufferPointer(start: x, count: n)
            try validateFinite(input.span, context: "callback parameters")
            // We poison the existing elements so that we can detect unwritten outputs
            for i in 0..<count { output[i] = .nan }
            let buffer = UnsafeMutableBufferPointer(start: output, count: count)
            if let row {
                guard let jacobianRow else {
                    return fail("missing row callback")
                }
                var span = buffer.mutableSpan
                try jacobianRow(input.span, row, &span)
                guard span.count == count else {
                    return fail("callback changed output span length")
                }
            } else if mode == 2 {
                guard let jacobian else {
                    return fail("missing Jacobian callback")
                }
                let span = buffer.mutableSpan
                var matrixSpan = MutableJacobianMatrix(consuming: span, rows: m, columns: n)
                try jacobian(input.span, &matrixSpan)
            } else {
                var span = buffer.mutableSpan
                try residuals(input.span, &span)
                guard span.count == count else {
                    return fail("callback changed output span length")
                }
            }
            // We need to validate the original C region even if the callback rebinds the view
            for i in 0..<count where !output[i].isFinite {
                throw Minpack.Error.nonFiniteValue(
                    context: mode == 2 ? "Jacobian" : "residuals",
                    index: i
                )
            }
            return 0
        } catch {
            if self.error == nil {
                self.error = error
            }
            return -1
        }
    }
}

@inlinable
func rootNumericalCallback(
    _ p: UnsafeMutableRawPointer?,
    _ n: CInt,
    _ x: UnsafePointer<Double>?,
    _ f: UnsafeMutablePointer<Double>?,
    _ flag: CInt
) -> CInt {
    guard let p else { return -1 }
    let context = p.assumingMemoryBound(to: CallbackContext.self)
    guard Int(n) == context.pointee.n, flag == 1 || flag == 2 else {
        return context.pointee.fail(
            "invalid hybrd callback dimensions or mode"
        )
    }
    return context.pointee.evaluate(x: x, output: f, count: Int(n), mode: 1)
}

@inlinable
func rootAnalyticCallback(
    _ p: UnsafeMutableRawPointer?,
    _ n: CInt,
    _ x: UnsafePointer<Double>?,
    _ f: UnsafeMutablePointer<Double>?,
    
    _ j: UnsafeMutablePointer<Double>?,
    _ ld: CInt,
    _ flag: CInt
) -> CInt {
    guard let p else { return -1 }
    let context = p.assumingMemoryBound(to: CallbackContext.self)
    guard Int(n) == context.pointee.n, ld == n, flag == 1 || flag == 2 else {
        return context.pointee.fail(
            "invalid hybrj callback dimensions or mode"
        )
    }
    let count = flag == 1 ? Int(n) : context.pointee.matrixCount
    return context.pointee.evaluate(x: x, output: flag == 1 ? f : j, count: count, mode: flag)
}

@inlinable
func leastSquaresNumericalCallback(
    _ p: UnsafeMutableRawPointer?,
    _ m: CInt,
    _ n: CInt,
    _ x: UnsafePointer<Double>?,
    _ f: UnsafeMutablePointer<Double>?,
    _ flag: CInt
) -> CInt {
    guard let p else { return -1 }
    let context = p.assumingMemoryBound(to: CallbackContext.self)
    guard Int(n) == context.pointee.n, Int(m) == context.pointee.m, flag == 1 || flag == 2 else {
        return context.pointee.fail(
            "invalid lmdif callback dimensions or mode"
        )
    }
    return context.pointee.evaluate(x: x, output: f, count: Int(m),mode: 1)
}

@inlinable
func leastSquaresAnalyticCallback(
    _ p: UnsafeMutableRawPointer?,
    _ m: CInt,
    _ n: CInt,
    _ x: UnsafePointer<Double>?,
    _ f: UnsafeMutablePointer<Double>?,
    _ j: UnsafeMutablePointer<Double>?,
    _ ld: CInt,
    _ flag: CInt
) -> CInt {
    guard let p else { return -1 }
    let context = p.assumingMemoryBound(to: CallbackContext.self)
    guard Int(n) == context.pointee.n, Int(m) == context.pointee.m, ld == m, flag == 1 || flag == 2 else {
        return context.pointee.fail(
            "invalid lmder callback dimensions or mode"
        )
    }
    let count = flag == 1 ? Int(m) : context.pointee.matrixCount
    return context.pointee.evaluate(x: x, output: flag == 1 ? f : j, count: count, mode: flag)
}

@inlinable
func leastSquaresRowCallback(
    _ p: UnsafeMutableRawPointer?,
    _ m: CInt,
    _ n: CInt,
    _ x: UnsafePointer<Double>?,
    _ f: UnsafeMutablePointer<Double>?,
    _ row: UnsafeMutablePointer<Double>?,
    _ flag: CInt
) -> CInt {
    guard let p else { return -1 }
    let context = p.assumingMemoryBound(to: CallbackContext.self)
    guard Int(n) == context.pointee.n, Int(m) == context.pointee.m, flag >= 1, Int(flag) <= context.pointee.m + 1 else {
        return context.pointee.fail(
            "invalid lmstr callback dimensions or mode"
        )
    }
    if flag == 1 {
        return context.pointee.evaluate(x: x, output: f, count: Int(m), mode: 1)
    }
    return context.pointee
        .evaluate(x: x, output: row, count: Int(n), mode: 2, row: Int(flag) - 2)
}
