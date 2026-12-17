//
//  EnvironmentStorage.swift
//  Meridian
//
//  Created by Soroush Khanlou on 8/29/20.
//

import Foundation
import NIO
import NIOConcurrencyHelpers

public protocol EnvironmentKey {

    associatedtype Value: Sendable

    static var defaultValue: Value { get }

}

public final class EnvironmentValues: @unchecked Sendable {

    static let shared = EnvironmentValues()

    private let lock = NIOLock()
    private var storage: [ObjectIdentifier: Sendable] = [:]

    public subscript<Key: EnvironmentKey>(key: Key.Type) -> Key.Value {
        get {
            if let stored = lock.withLock({ storage[ObjectIdentifier(key)] }),
               let value = stored as? Key.Value {
                return value
            }
            return Key.defaultValue
        }
        set {
            lock.withLock {
                storage[ObjectIdentifier(key)] = newValue
            }
        }
    }

    public func object<MyType: Sendable>(ofType: MyType.Type) -> MyType? {
        lock.withLock {
            storage[ObjectIdentifier(MyType.self)] as? MyType
        }
    }

    public func setObject<MyType: Sendable>(_ object: MyType, for type: MyType.Type) {
        lock.withLock {
            storage[ObjectIdentifier(type)] = object
        }
    }

    public func set<Value>(_ keyPath: ReferenceWritableKeyPath<EnvironmentValues, Value>, _ value: Value) {
        // The key path setter acquires the storage lock through the subscript.
        self[keyPath: keyPath] = value
    }
}
