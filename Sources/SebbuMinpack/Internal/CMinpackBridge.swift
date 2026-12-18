// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import CMinpack

@usableFromInline
struct RunResult {
    @usableFromInline
    let norm: Double
    @usableFromInline
    let termination: Minpack.Termination
    @usableFromInline
    let info: Int
    @usableFromInline
    let nfev: Int
    @usableFromInline
    let njev: Int?
    @inlinable
    var cost: Double { (norm * 0.5) * norm }
    
    @inlinable
    init(norm: Double, termination: Minpack.Termination, info: Int, nfev: Int, njev: Int?) {
        self.norm = norm
        self.termination = termination
        self.info = info
        self.nfev = nfev
        self.njev = njev
    }
}

extension Workspace {
    @inlinable
    mutating func run(
        x: inout [Double],
        options: ValidatedOptions,
        algorithm: Algorithm,
        residuals: Minpack.ResidualFunction,
        jacobian: Minpack.JacobianFunction? = nil,
        jacobianRow: Minpack.JacobianRowFunction? = nil
    ) throws -> RunResult {
        try withoutActuallyEscaping(residuals) { residuals in
            let layout = self.layout
            try layout.validateInitialGuess(x.span)
            let config = try options.forAlgorithm(algorithm, bounded: layout.box != nil)
            
            for i in 0..<layout.n {
                if case .diagonal(let values) = options.scaling {
                    storage[layout.diag + i] = values[i]
                } else {
                    storage[layout.diag + i] = 1
                }
            }
            var context = CallbackContext(
                n: layout.n,
                m: layout.m,
                matrixCount: layout.matrixCount,
                residuals: residuals,
                jacobian: jacobian,
                jacobianRow: jacobianRow
            )
            var nfev: CInt = 0
            var njev: CInt = 0
            let n = CInt(layout.n)
            let m = CInt(layout.m)
            let ld = CInt(layout.leadingDimension)
            
            let info = withUnsafeMutablePointer(to: &context) { contextPointer in
                x.withUnsafeMutableBufferPointer { xBuffer in
                    storage.withUnsafeMutableBufferPointer { buffer in
                        pivots.withUnsafeMutableBufferPointer { pivotBuffer in
                            let p = buffer.baseAddress!
                            let lb = layout.box.map { UnsafePointer(p + $0.lb) }
                            let ub = layout.box.map { UnsafePointer(p + $0.ub) }
                            let wab = layout.box.map { p + $0.wab }
                            switch algorithm {
                                case .hybrd:
                                    return hybrd(
                                        rootNumericalCallback,
                                        contextPointer,
                                        n,
                                        xBuffer.baseAddress!,
                                        p + layout.f,
                                        options.xtol,
                                        config.maxfev,
                                        n - 1,
                                        n - 1,
                                        config.epsfcn,
                                        p + layout.diag,
                                        config.mode,
                                        options.factor,
                                        0,
                                        &nfev,
                                        p + layout.jac,
                                        ld,
                                        p + layout.r,
                                        CInt(
                                            layout.triangleCount
                                        ),
                                        p + layout.qtf,
                                        p + layout.wa1,
                                        p + layout.wa2,
                                        p + layout.wa3,
                                        p + layout.wa4
                                    )
                                case .hybrj:
                                    return hybrj(
                                        rootAnalyticCallback,
                                        contextPointer,
                                        n,
                                        xBuffer.baseAddress!,
                                        p + layout.f,
                                        p + layout.jac,
                                        ld,
                                        options.xtol,
                                        config.maxfev,
                                        p + layout.diag,
                                        config.mode,
                                        options.factor,
                                        0,
                                        &nfev,
                                        &njev,
                                        p + layout.r,
                                        CInt(
                                            layout.triangleCount
                                        ),
                                        p + layout.qtf,
                                        p + layout.wa1,
                                        p + layout.wa2,
                                        p + layout.wa3,
                                        p + layout.wa4
                                    )
                                case .lmdif:
                                    return lmdif_bc(
                                        leastSquaresNumericalCallback,
                                        contextPointer,
                                        m,
                                        n,
                                        xBuffer.baseAddress!,
                                        lb,
                                        ub,
                                        p + layout.f,
                                        options.ftol,
                                        options.xtol,
                                        options.gtol,
                                        config.maxfev,
                                        config.epsfcn,
                                        p + layout.diag,
                                        config.mode,
                                        options.factor,
                                        0,
                                        &nfev,
                                        p + layout.jac,
                                        ld,
                                        pivotBuffer.baseAddress!,
                                        p + layout.qtf,
                                        p + layout.wa1,
                                        p + layout.wa2,
                                        p + layout.wa3,
                                        p + layout.wa4,
                                        wab
                                    )
                                case .lmder:
                                    return lmder_bc(
                                        leastSquaresAnalyticCallback,
                                        contextPointer,
                                        m,
                                        n,
                                        xBuffer.baseAddress!,
                                        lb,
                                        ub,
                                        p + layout.f,
                                        p + layout.jac,
                                        ld,
                                        options.ftol,
                                        options.xtol,
                                        options.gtol,
                                        config.maxfev,
                                        p + layout.diag,
                                        config.mode,
                                        options.factor,
                                        0,
                                        &nfev,
                                        &njev,
                                        pivotBuffer.baseAddress!,
                                        p + layout.qtf,
                                        p + layout.wa1,
                                        p + layout.wa2,
                                        p + layout.wa3,
                                        p + layout.wa4,
                                        wab
                                    )
                                case .lmstr:
                                    return lmstr_bc(
                                        leastSquaresRowCallback,
                                        contextPointer,
                                        m,
                                        n,
                                        xBuffer.baseAddress!,
                                        lb,
                                        ub,
                                        p + layout.f,
                                        p + layout.jac,
                                        ld,
                                        options.ftol,
                                        options.xtol,
                                        options.gtol,
                                        config.maxfev,
                                        p + layout.diag,
                                        config.mode,
                                        options.factor,
                                        0,
                                        &nfev,
                                        &njev,
                                        pivotBuffer.baseAddress!,
                                        p + layout.qtf,
                                        p + layout.wa1,
                                        p + layout.wa2,
                                        p + layout.wa3,
                                        p + layout.wa4,
                                        wab
                                    )
                            }
                        }
                    }
                }
            }
            if let error = context.error {
                throw error
            }
            let status = try termination(info: info, algorithm: algorithm)
            let norm = storage.withUnsafeBufferPointer { buffer in
                enorm(CInt(layout.m), buffer.baseAddress! + layout.f)
            }
            return RunResult(norm: norm, termination: status, info: Int(info), nfev: Int(nfev), njev: algorithm.isAnalytic ? Int(njev) : nil)
        }
    }
}
