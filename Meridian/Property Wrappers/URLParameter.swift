//
//  URLParameter.swift
//  Meridian
//
//  Created by Soroush Khanlou on 8/28/20.
//

import Foundation

public typealias URLParameter<Lookup: URLParameterLookup> = CustomWithParameters<URLParameterExtractor<Lookup>>

extension CustomWithParameters {
    public init<Key: URLParameterKey>(_ keyPath: KeyPath<ParameterKeys, Key>)
        where Extractor == URLParameterExtractor<Key> {
        self.parameters = keyPath
    }

    public init<Value>(_ keyPath: KeyPath<ParameterKeys, Value>)
        where Extractor == URLParameterExtractor<ParameterKeys.Typed<Value>> {
        self.parameters = keyPath
    }
}

public struct URLParameterExtractor<Lookup: URLParameterLookup>: ParameterizedExtractor {
    public static func extract(from context: RequestContext, parameters: KeyPath<ParameterKeys, Lookup.PathValue>) throws -> Lookup.DecodeType {
        guard let matchedRoute = context.matchedRoute else {
            throw NoRouteFound()
        }
        return try Lookup.extract(parameters, from: matchedRoute)
    }
}
