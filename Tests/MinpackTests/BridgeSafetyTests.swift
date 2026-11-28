// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

import Testing

@testable import SebbuMinpack

@Suite("Bridge safety tests")
struct BridgeSafetyTests {
    @Test
    func unexpectedCallbackInputsFailCleanly() {
        #expect(rootNumericalCallback(nil, 1, nil, nil, 1) == -1)
        var context = CallbackContext(n: 1, m: 1, matrixCount: 1, residuals: { _, f in f[0] = 0 }, jacobian: nil, jacobianRow: nil)
        withUnsafeMutablePointer(to: &context) { contextPointer in
            #expect(rootNumericalCallback(contextPointer, 2, nil, nil, 1) == -1)
            let first = contextPointer.pointee.error as? Minpack.Error
            #expect(first != nil)
            #expect(rootNumericalCallback(contextPointer, 1, nil, nil, 0) == -1)
            #expect((contextPointer.pointee.error as? Minpack.Error) == first)
        }
        context.error = nil
        withUnsafeMutablePointer(to: &context) { contextPointer in
            #expect(rootNumericalCallback(contextPointer, 1, nil, nil, 1) == -1)
            #expect(contextPointer.pointee.error as? Minpack.Error == .internalSolverFailure(reason: "null callback buffer"))
        }
        context.error = nil
        withUnsafeMutablePointer(to: &context) { contextPointer in
            #expect(leastSquaresRowCallback(contextPointer, 1, 1, nil, nil, nil, 3) == -1)
            #expect(contextPointer.pointee.error != nil)
        }
    }
    
    @Test
    func reassigningOutputSpanCannotCauseBridgeOutOfBounds() {
        #expect(throws: Minpack.Error.internalSolverFailure(reason: "callback changed output span length")) {
            try Minpack.solve(initialGuess: [1]) { _, f in f = MutableSpan() }
        }
    }
    
    @Test
    func numericalCallbackFlagTwoActuallyEvaluatesResiduals() {
        var calls = 0
        var context = CallbackContext(
            n: 1,
            m: 1,
            matrixCount: 1,
            residuals: { x, f in
                calls += 1
                f[0] = x[0] * 2
            },
            jacobian: nil,
            jacobianRow: nil
        )
        let x = [3.0]
        var f = [0.0]
        withUnsafeMutablePointer(to: &context) { contextPointer in
            x.withUnsafeBufferPointer { xPointer in
                f.withUnsafeMutableBufferPointer { fPointer in
                    #expect(rootNumericalCallback(contextPointer, 1, xPointer.baseAddress, fPointer.baseAddress, 2) == 0)
                    #expect(leastSquaresNumericalCallback(contextPointer, 1, 1, xPointer.baseAddress, fPointer.baseAddress, 2) == 0)
                }
            }
        }
        #expect(calls == 2 && f[0] == 6)
    }
}
