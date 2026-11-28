//
//  MutableJacobianMatrix.swift
//  sebbu-minpack
//
//  Created by Sebastian Toivonen on 15.11.2026.
//

public struct MutableJacobianMatrix<T: ~Copyable>: ~Copyable, ~Escapable {
    @usableFromInline
    var span: MutableSpan<T>
    
    public let rows: Int
    public let columns: Int
    
    @inlinable
    public var count: Int { span.count}
    
    @inlinable
    @_lifetime(copy span)
    public init(consuming span: consuming MutableSpan<T>, rows: Int, columns: Int) {
        let totalCount = span.count
        precondition(totalCount == rows * columns, "The number of total elements do not match")
        self.span = span
        self.rows = rows
        self.columns = columns
    }
    
    @inlinable
    @inline(always)
    public subscript(_ row: Int, _ column: Int) -> T {
        @_transparent
        _read {
            precondition(row >= 0 && row < rows, "Row index is not within bounds")
            precondition(column >= 0 && column < columns, "Column index is not within bounds")
            yield span[row &+ column &* rows]
        }
        
        @_transparent
        _modify {
            precondition(row >= 0 && row < rows, "Row index is not within bounds")
            precondition(column >= 0 && column < columns, "Column index is not within bounds")
            yield &span[row &+ column &* rows]
        }
    }
    
    @inlinable
    @inline(always)
    public subscript(unchecked row: Int,unchecked column: Int) -> T {
        @_transparent
        _read {
            yield span[unchecked: row &+ column &* rows]
        }
        @_transparent
        _modify {
            yield &span[unchecked: row &+ column &* rows]
        }
    }
}
