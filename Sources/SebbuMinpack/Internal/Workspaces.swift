// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

@usableFromInline
struct WorkspaceLayout {
    @usableFromInline
    let n: Int
    @usableFromInline
    let m: Int
    @usableFromInline
    let leadingDimension: Int
    @usableFromInline
    let matrixCount: Int
    @usableFromInline
    let triangleCount: Int
    @usableFromInline
    let f: Int
    @usableFromInline
    let diag: Int
    @usableFromInline
    let jac: Int
    @usableFromInline
    let r: Int
    @usableFromInline
    let qtf: Int
    @usableFromInline
    let wa1: Int
    @usableFromInline
    let wa2: Int
    @usableFromInline
    let wa3: Int
    @usableFromInline
    let wa4: Int
    @usableFromInline
    let box: (bounds: [Minpack.Bound], lb: Int, ub: Int, wab: Int)?
    @usableFromInline
    let count: Int
    
    @inlinable
    init(n: Int, m: Int, root: Bool, rowWise: Bool = false, bounds: [Minpack.Bound]? = nil) throws {
        try validateDimension(n, name: "parameterCount")
        try validateDimension(m, name: "residualCount")
        guard m >= n, !root || m == n else {
            throw Minpack.Error.invalidDimension(
                name: "residualCount",
                value: m,
                requirement: root ? "must equal parameterCount" : "must be at least parameterCount"
            )
        }
        self.n = n
        self.m = m
        leadingDimension = rowWise ? n : m
        matrixCount = try checkedMultiply(leadingDimension, n, "Jacobian workspace")
        let nPlusOne = try checkedAdd(n, 1, "packed triangle")
        triangleCount = root ? try checkedMultiply(n, nPlusOne, "packed triangle") / 2 : 0
        
        let largestIndex = try checkedAdd(checkedAdd(matrixCount, leadingDimension, "C matrix offset"), 1, "C matrix offset")
        guard largestIndex <= Int(CInt.max), triangleCount <= Int(CInt.max), m <= Int(CInt.max) - 2 else {
            throw Minpack.Error.sizeOverflow(
                context: "CMinpack signed CInt indexing"
            )
        }
        f = 0
        diag = m
        jac = try checkedAdd(diag, n, "workspace offsets")
        r = try checkedAdd(jac, matrixCount, "workspace offsets")
        qtf = try checkedAdd(r, triangleCount, "workspace offsets")
        wa1 = try checkedAdd(qtf, n, "workspace offsets")
        wa2 = try checkedAdd(wa1, n, "workspace offsets")
        wa3 = try checkedAdd(wa2, n, "workspace offsets")
        wa4 = try checkedAdd(wa3, n, "workspace offsets")
        let end = try checkedAdd(wa4, m, "workspace offsets")
        if let bounds = try validatedBounds(bounds, n: n) {
            let ub = try checkedAdd(end, n, "upper bounds")
            let wab = try checkedAdd(ub, n, "bounded workspace")
            box = (bounds, end, ub, wab)
            count = try checkedAdd(wab, checkedMultiply(3, n, "bounded workspace"), "bounded workspace")
        } else {
            box = nil
            count = end
        }
        _ = try checkedMultiply(count, MemoryLayout<Double>.stride, "workspace byte size")
        _ = try checkedMultiply(n, MemoryLayout<CInt>.stride, "pivot byte size")
    }

    @inlinable
    func validateInitialGuess(_ x: Span<Double>) throws(Minpack.Error) {
        guard x.count == n else {
            throw .invalidDimension(name: "initialGuess.count", value: x.count, requirement: "must equal \(n)")
        }
        try validateFinite(x, context: "initialGuess")
        guard let box else { return }
        for (i, bound) in box.bounds.enumerated() {
            guard bound.lower <= x[i], x[i] <= bound.upper else {
                throw .invalidOption(
                    name: "initialGuess[\(i)]",
                    requirement: "must be in [\(bound.lower), \(bound.upper)], got \(x[i])"
                )
            }
        }
    }
}

@usableFromInline
package struct Workspace {
    @usableFromInline
    let layout: WorkspaceLayout
    @usableFromInline
    var storage: [Double]
    @usableFromInline
    var pivots: [CInt]
    
    @inlinable
    var residualSnapshot: [Double] {
        Array(storage[..<layout.m])
    }
    
    @inlinable
    init(layout: WorkspaceLayout, root: Bool) {
        self.layout = layout
        storage = Array(repeating: 0, count: layout.count)
        pivots = root ? [] : Array(repeating: 0, count: layout.n)
        if let box = layout.box {
            for (i, bound) in box.bounds.enumerated() {
                storage[box.lb + i] = bound.lower
                storage[box.ub + i] = bound.upper
            }
        }
    }
}
