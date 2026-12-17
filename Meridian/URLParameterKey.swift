//
//  URLParameterKey.swift
//  
//
//  Created by Soroush Khanlou on 9/6/20.
//

import Foundation

public enum ParameterKeys {
    public func parameterValue<Value: URLParameterValue>() -> Value {
        switch self {}
    }
}

// The matcher shares the decoding type across tasks, not the decoded instance.
#if compiler(>=6.2)
public typealias URLParameterValue = LosslessStringConvertible & SendableMetatype
#else
public typealias URLParameterValue = LosslessStringConvertible
#endif

public protocol URLParameterLookup {
    associatedtype DecodeType: URLParameterValue
    associatedtype PathValue

    static func extract(_ keyPath: KeyPath<ParameterKeys, PathValue>, from route: MatchedRoute) throws -> DecodeType
}

/// A handwritten key is identified by its type.
public protocol URLParameterKey: URLParameterLookup where PathValue == Self {}

extension URLParameterKey {
    static var stringKey: String {
        String(reflecting: Self.self)
    }

    public static func extract(_ keyPath: KeyPath<ParameterKeys, Self>, from route: MatchedRoute) throws -> DecodeType {
        try route.parameter(for: Self.self)
    }
}

extension ParameterKeys {
    /// An @Entry parameter is identified by its key path, even when two entries have the same type.
    public enum Typed<Value: URLParameterValue>: URLParameterLookup {
        public typealias DecodeType = Value
        public typealias PathValue = Value

        public static func extract(_ keyPath: KeyPath<ParameterKeys, Value>, from route: MatchedRoute) throws -> Value {
            try route.parameter(for: keyPath)
        }
    }
}

enum URLParameterID: Hashable, Sendable {
    case key(String)
    case path(PartialKeyPath<ParameterKeys> & Sendable)
}
